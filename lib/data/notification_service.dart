import 'dart:convert';
import 'dart:math';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Local, offline notification scheduler for the three KosKu reminders.
/// Random savings reminders are planned ahead and persisted so opening the
/// app does not reshuffle already-planned notification times.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _morningId = 1101;
  static const int _expenseId = 1102;
  static const int _savingsIdBase = 1200;
  static const int _savingsScheduleCount = 30;
  static const String _savingsMomentsKey = 'savingsReminderMomentsV1';
  static const String _channelId = 'kosku_reminders';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final Random _random = Random.secure();
  bool _initialized = false;
  bool _initializing = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> initialize() async {
    if (_initialized) return;
    if (_initializing) {
      // A second caller can safely retry after the first initialization.
      while (_initializing) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      if (_initialized) return;
    }
    _initializing = true;
    try {
      tz_data.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));

      const androidSettings = AndroidInitializationSettings('ic_stat_kosku');
      const initializationSettings = InitializationSettings(
        android: androidSettings,
      );
      await _plugin.initialize(settings: initializationSettings);
      _initialized = true;
    } finally {
      _initializing = false;
    }
  }

  Future<bool> notificationsAllowed() async {
    await initialize();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  Future<bool> requestNotificationPermission() async {
    await initialize();
    final android = _android;
    if (android == null) return false;
    if (await android.areNotificationsEnabled() == true) return true;
    return await android.requestNotificationsPermission() ?? false;
  }

  Future<bool> canScheduleExactNotifications() async {
    await initialize();
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  Future<bool> requestExactAlarmPermission() async {
    await initialize();
    final android = _android;
    if (android == null) return false;
    if (await android.canScheduleExactNotifications() == true) return true;
    return await android.requestExactAlarmsPermission() ?? false;
  }

  Future<void> openNotificationSettings() async {
    await initialize();
    await _android?.openAppNotificationSettings();
  }

  Future<void> syncSchedules({
    required List<Map<String, dynamic>> goals,
  }) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    final morningEnabled = prefs.getBool('morningReminderEnabled') ?? false;
    final expenseEnabled = prefs.getBool('expenseReminderEnabled') ?? false;
    final savingsEnabled = prefs.getBool('savingsReminderEnabled') ?? false;

    // Cancel disabled reminders even when the user has revoked notification
    // permission in Android settings. Enabled reminders are kept so they can
    // resume after permission is granted again.
    if (!morningEnabled) await _plugin.cancel(id: _morningId);
    if (!expenseEnabled) await _plugin.cancel(id: _expenseId);
    if (!savingsEnabled) {
      await _cancelSavingsSchedules();
      await prefs.remove(_savingsMomentsKey);
    }

    final allowed = await notificationsAllowed();
    if (!allowed) return;

    final useExact = await canScheduleExactNotifications();
    final scheduleMode = useExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    if (morningEnabled) {
      await _scheduleDaily(
        id: _morningId,
        title: 'Selamat pagi ☀️',
        body: 'Selamat pagi dan selamat beraktivitas',
        hour: 6,
        minute: 0,
        scheduleMode: scheduleMode,
      );
    }

    if (expenseEnabled) {
      await _scheduleDaily(
        id: _expenseId,
        title: 'Pengingat pengeluaran',
        body:
            'Bagaimana pengeluaran hari ini? ayok catat pengeluaran mu hari ini! 😉',
        hour: 16,
        minute: 0,
        scheduleMode: scheduleMode,
      );
    }

    if (!savingsEnabled) return;

    final selectedGoalId = prefs.getInt('savingsReminderGoalId');
    final activeGoals = goals.where((goal) {
      final target = (goal['target_amount'] as num?)?.toInt() ?? 0;
      final saved = (goal['saved_amount'] as num?)?.toInt() ?? 0;
      return target > 0 && saved < target;
    }).toList();

    Map<String, dynamic>? selectedGoal;
    if (selectedGoalId != null) {
      for (final goal in activeGoals) {
        if ((goal['id'] as num?)?.toInt() == selectedGoalId) {
          selectedGoal = goal;
          break;
        }
      }
    }
    selectedGoal ??= activeGoals.isEmpty ? null : activeGoals.first;

    // There is no useful savings reminder to send without an active goal.
    if (selectedGoal == null) {
      await _cancelSavingsSchedules();
      await prefs.remove(_savingsMomentsKey);
      return;
    }

    final goalName = (selectedGoal['name'] ?? '').toString().trim();
    if (goalName.isEmpty) {
      await _cancelSavingsSchedules();
      await prefs.remove(_savingsMomentsKey);
      return;
    }

    final moments = await _getOrCreateSavingsMoments(prefs);
    await _cancelSavingsSchedules();
    for (var index = 0; index < moments.length; index++) {
      final localMoment = moments[index];
      await _plugin.zonedSchedule(
        id: _savingsIdBase + index,
        title: 'Pengingat menabung 💰',
        body:
            'Jangan lupa menabung, biar $goalName yang kamu mau bisa kebeli! 😌',
        scheduledDate: tz.TZDateTime(
          tz.local,
          localMoment.year,
          localMoment.month,
          localMoment.day,
          localMoment.hour,
          localMoment.minute,
        ),
        notificationDetails: _notificationDetails(),
        androidScheduleMode: scheduleMode,
        payload: 'savings_goal',
      );
    }
  }

  Future<void> _scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    required AndroidScheduleMode scheduleMode,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!first.isAfter(now)) {
      // Rebuild from calendar components instead of adding 24 hours, so the
      // wall-clock time remains stable across daylight-saving transitions.
      first = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: first,
      notificationDetails: _notificationDetails(),
      androidScheduleMode: scheduleMode,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<List<DateTime>> _getOrCreateSavingsMoments(
    SharedPreferences prefs,
  ) async {
    final now = DateTime.now();
    final stored = prefs.getString(_savingsMomentsKey);
    final moments = <DateTime>[];

    if (stored != null) {
      try {
        final decoded = jsonDecode(stored);
        if (decoded is List) {
          for (final value in decoded) {
            if (value is String) {
              final date = DateTime.tryParse(value);
              if (date != null &&
                  date.isAfter(now) &&
                  date.hour >= 6 &&
                  (date.hour < 18 || (date.hour == 18 && date.minute == 0))) {
                moments.add(date);
              }
            }
          }
        }
      } catch (_) {
        moments.clear();
      }
    }

    moments.sort();
    // Validate the saved sequence. If a previous version left malformed or
    // non-two-day dates, start a clean sequence instead of sending duplicates.
    var validSequence = true;
    for (var i = 1; i < moments.length; i++) {
      final previousDay = DateTime(
        moments[i - 1].year,
        moments[i - 1].month,
        moments[i - 1].day,
      );
      final currentDay = DateTime(
        moments[i].year,
        moments[i].month,
        moments[i].day,
      );
      if (DateTime.utc(currentDay.year, currentDay.month, currentDay.day)
              .difference(
                DateTime.utc(
                  previousDay.year,
                  previousDay.month,
                  previousDay.day,
                ),
              )
              .inDays !=
          2) {
        validSequence = false;
        break;
      }
    }
    if (!validSequence) moments.clear();

    if (moments.isEmpty) {
      final firstDay = DateTime(now.year, now.month, now.day + 2);
      moments.add(_randomMomentOn(firstDay));
    }

    while (moments.length < _savingsScheduleCount) {
      final last = moments.last;
      final nextDay = DateTime(last.year, last.month, last.day + 2);
      moments.add(_randomMomentOn(nextDay));
    }

    final result = moments.take(_savingsScheduleCount).toList();
    await prefs.setString(
      _savingsMomentsKey,
      jsonEncode(result.map((moment) => moment.toIso8601String()).toList()),
    );
    return result;
  }

  DateTime _randomMomentOn(DateTime date) {
    // Inclusive range: 06:00 through 18:00, exactly one random time per date.
    final minuteOfDay = 6 * 60 + _random.nextInt(12 * 60 + 1);
    return DateTime(
      date.year,
      date.month,
      date.day,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    );
  }

  Future<void> _cancelSavingsSchedules() async {
    for (var index = 0; index < _savingsScheduleCount; index++) {
      await _plugin.cancel(id: _savingsIdBase + index);
    }
  }

  NotificationDetails _notificationDetails() => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Pengingat KosKu',
      channelDescription:
          'Pengingat harian dan target tabungan dari KosKu Finance.',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: 'ic_stat_kosku',
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.private,
    ),
  );
}
