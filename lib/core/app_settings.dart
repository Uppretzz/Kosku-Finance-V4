import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  late SharedPreferences _prefs;
  bool _loaded = false;

  ThemeMode themeMode = ThemeMode.system;
  bool animationsEnabled = true;
  bool reduceMotion = false;
  int pageTransitionMs = 360;
  int indicatorTapMs = 240;

  bool buttonGlassEnabled = true;
  double buttonBlur = 18;
  double buttonTransparency = 0.20;
  double buttonReflection = 0.55;
  double buttonBorder = 0.65;
  double buttonDistortion = 0.30;

  bool surfaceGlassEnabled = true;
  double surfaceBlur = 3;
  double surfaceTransparency = 0.08;
  double surfaceReflection = 0.22;
  double surfaceBorder = 0.35;
  double surfaceDistortion = 0.25;

  bool appLockEnabled = false;
  bool biometricEnabled = false;
  String? backupTreeUri;

  // Local reminder preferences. All are opt-in by default.
  bool morningReminderEnabled = false;
  bool expenseReminderEnabled = false;
  bool savingsReminderEnabled = false;
  int? savingsReminderGoalId;

  Future<void> load() async {
    if (_loaded) return;
    _prefs = await SharedPreferences.getInstance();
    final theme = _prefs.getString('themeMode') ?? 'system';
    themeMode = switch (theme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    animationsEnabled = _prefs.getBool('animationsEnabled') ?? true;
    reduceMotion = _prefs.getBool('reduceMotion') ?? false;
    pageTransitionMs = _prefs.getInt('pageTransitionMs') ?? 360;
    indicatorTapMs = _prefs.getInt('indicatorTapMs') ?? 240;
    buttonGlassEnabled = _prefs.getBool('buttonGlassEnabled') ?? true;
    buttonBlur = _prefs.getDouble('buttonBlur') ?? 18;
    buttonTransparency = _prefs.getDouble('buttonTransparency') ?? 0.20;
    buttonReflection = _prefs.getDouble('buttonReflection') ?? 0.55;
    buttonBorder = _prefs.getDouble('buttonBorder') ?? 0.65;
    buttonDistortion = _prefs.getDouble('buttonDistortion') ?? 0.30;
    surfaceGlassEnabled = _prefs.getBool('surfaceGlassEnabled') ?? true;
    surfaceBlur = _prefs.getDouble('surfaceBlur') ?? 3;
    surfaceTransparency = _prefs.getDouble('surfaceTransparency') ?? 0.08;
    surfaceReflection = _prefs.getDouble('surfaceReflection') ?? 0.22;
    surfaceBorder = _prefs.getDouble('surfaceBorder') ?? 0.35;
    surfaceDistortion = _prefs.getDouble('surfaceDistortion') ?? 0.25;
    appLockEnabled = _prefs.getBool('appLockEnabled') ?? false;
    biometricEnabled = _prefs.getBool('biometricEnabled') ?? false;
    backupTreeUri = _prefs.getString('backupTreeUri');
    morningReminderEnabled = _prefs.getBool('morningReminderEnabled') ?? false;
    expenseReminderEnabled = _prefs.getBool('expenseReminderEnabled') ?? false;
    savingsReminderEnabled = _prefs.getBool('savingsReminderEnabled') ?? false;
    savingsReminderGoalId = _prefs.getInt('savingsReminderGoalId');
    _loaded = true;
  }

  Future<void> _save<T>(String key, T value) async {
    if (value is bool) await _prefs.setBool(key, value);
    if (value is int) await _prefs.setInt(key, value);
    if (value is double) await _prefs.setDouble(key, value);
    if (value is String) await _prefs.setString(key, value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode value) async {
    themeMode = value;
    await _save('themeMode', switch (value) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    });
  }

  Future<void> setAnimationsEnabled(bool v) async {
    animationsEnabled = v;
    await _save('animationsEnabled', v);
  }

  Future<void> setReduceMotion(bool v) async {
    reduceMotion = v;
    await _save('reduceMotion', v);
  }

  Future<void> setPageTransitionMs(int v) async {
    pageTransitionMs = v.clamp(100, 900).toInt();
    await _save('pageTransitionMs', pageTransitionMs);
  }

  Future<void> setIndicatorTapMs(int v) async {
    indicatorTapMs = v.clamp(100, 900).toInt();
    await _save('indicatorTapMs', indicatorTapMs);
  }

  Future<void> updateGlass(String group, String property, num value) async {
    final v = value.toDouble();
    if (group == 'button') {
      switch (property) {
        case 'blur':
          buttonBlur = v;
          break;
        case 'transparency':
          buttonTransparency = v;
          break;
        case 'reflection':
          buttonReflection = v;
          break;
        case 'border':
          buttonBorder = v;
          break;
        case 'distortion':
          buttonDistortion = v;
          break;
      }
      await _prefs.setDouble('button${_cap(property)}', v);
    } else {
      switch (property) {
        case 'blur':
          surfaceBlur = v;
          break;
        case 'transparency':
          surfaceTransparency = v;
          break;
        case 'reflection':
          surfaceReflection = v;
          break;
        case 'border':
          surfaceBorder = v;
          break;
        case 'distortion':
          surfaceDistortion = v;
          break;
      }
      await _prefs.setDouble('surface${_cap(property)}', v);
    }
    notifyListeners();
  }

  String _cap(String value) => value[0].toUpperCase() + value.substring(1);

  Future<void> setGlassEnabled(String group, bool value) async {
    if (group == 'button') {
      buttonGlassEnabled = value;
      await _save('buttonGlassEnabled', value);
    } else {
      surfaceGlassEnabled = value;
      await _save('surfaceGlassEnabled', value);
    }
  }

  Future<void> resetGlass(String group) async {
    if (group == 'button') {
      buttonBlur = 18;
      buttonTransparency = 0.20;
      buttonReflection = 0.55;
      buttonBorder = 0.65;
      buttonDistortion = 0.30;
      await _prefs.setDouble('buttonBlur', buttonBlur);
      await _prefs.setDouble('buttonTransparency', buttonTransparency);
      await _prefs.setDouble('buttonReflection', buttonReflection);
      await _prefs.setDouble('buttonBorder', buttonBorder);
      await _prefs.setDouble('buttonDistortion', buttonDistortion);
    } else {
      surfaceBlur = 3;
      surfaceTransparency = 0.08;
      surfaceReflection = 0.22;
      surfaceBorder = 0.35;
      surfaceDistortion = 0.25;
      await _prefs.setDouble('surfaceBlur', surfaceBlur);
      await _prefs.setDouble('surfaceTransparency', surfaceTransparency);
      await _prefs.setDouble('surfaceReflection', surfaceReflection);
      await _prefs.setDouble('surfaceBorder', surfaceBorder);
      await _prefs.setDouble('surfaceDistortion', surfaceDistortion);
    }
    notifyListeners();
  }

  Future<void> resetAllGlass() async {
    await resetGlass('button');
    await resetGlass('surface');
  }

  Future<void> setAppLockEnabled(bool v) async {
    appLockEnabled = v;
    await _save('appLockEnabled', v);
  }

  Future<void> setBiometricEnabled(bool v) async {
    biometricEnabled = v;
    await _save('biometricEnabled', v);
  }

  Future<void> setReminderEnabled(String reminder, bool value) async {
    switch (reminder) {
      case 'morning':
        morningReminderEnabled = value;
        await _save('morningReminderEnabled', value);
        break;
      case 'expense':
        expenseReminderEnabled = value;
        await _save('expenseReminderEnabled', value);
        break;
      case 'savings':
        savingsReminderEnabled = value;
        await _save('savingsReminderEnabled', value);
        break;
    }
  }

  Future<void> setSavingsReminderGoalId(int? id) async {
    savingsReminderGoalId = id;
    if (id == null) {
      await _prefs.remove('savingsReminderGoalId');
      notifyListeners();
    } else {
      await _save('savingsReminderGoalId', id);
    }
  }

  Future<void> setBackupTreeUri(String? uri) async {
    backupTreeUri = uri;
    if (uri == null) {
      await _prefs.remove('backupTreeUri');
      notifyListeners();
    } else {
      await _save('backupTreeUri', uri);
    }
  }

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'animationsEnabled': animationsEnabled,
    'reduceMotion': reduceMotion,
    'pageTransitionMs': pageTransitionMs,
    'indicatorTapMs': indicatorTapMs,
    'buttonGlassEnabled': buttonGlassEnabled,
    'buttonBlur': buttonBlur,
    'buttonTransparency': buttonTransparency,
    'buttonReflection': buttonReflection,
    'buttonBorder': buttonBorder,
    'buttonDistortion': buttonDistortion,
    'surfaceGlassEnabled': surfaceGlassEnabled,
    'surfaceBlur': surfaceBlur,
    'surfaceTransparency': surfaceTransparency,
    'surfaceReflection': surfaceReflection,
    'surfaceBorder': surfaceBorder,
    'surfaceDistortion': surfaceDistortion,
    'morningReminderEnabled': morningReminderEnabled,
    'expenseReminderEnabled': expenseReminderEnabled,
    'savingsReminderEnabled': savingsReminderEnabled,
    'savingsReminderGoalId': savingsReminderGoalId,
  };

  Future<void> restoreFromJson(Map<String, dynamic>? json) async {
    if (json == null) return;
    await setBiometricEnabled(false);
    await setAppLockEnabled(false);
    final theme = json['themeMode']?.toString() ?? 'system';
    await setThemeMode(
      theme == 'dark'
          ? ThemeMode.dark
          : theme == 'light'
          ? ThemeMode.light
          : ThemeMode.system,
    );
    for (final entry in json.entries) {
      switch (entry.key) {
        case 'animationsEnabled':
          await setAnimationsEnabled(entry.value == true);
          break;
        case 'reduceMotion':
          await setReduceMotion(entry.value == true);
          break;
        case 'pageTransitionMs':
          await setPageTransitionMs((entry.value as num).toInt());
          break;
        case 'indicatorTapMs':
          await setIndicatorTapMs((entry.value as num).toInt());
          break;
        case 'buttonGlassEnabled':
          await setGlassEnabled('button', entry.value == true);
          break;
        case 'surfaceGlassEnabled':
          await setGlassEnabled('surface', entry.value == true);
          break;
        case 'buttonBlur':
          await updateGlass('button', 'blur', entry.value as num);
          break;
        case 'buttonTransparency':
          await updateGlass('button', 'transparency', entry.value as num);
          break;
        case 'buttonReflection':
          await updateGlass('button', 'reflection', entry.value as num);
          break;
        case 'buttonBorder':
          await updateGlass('button', 'border', entry.value as num);
          break;
        case 'buttonDistortion':
          await updateGlass('button', 'distortion', entry.value as num);
          break;
        case 'surfaceBlur':
          await updateGlass('surface', 'blur', entry.value as num);
          break;
        case 'surfaceTransparency':
          await updateGlass('surface', 'transparency', entry.value as num);
          break;
        case 'surfaceReflection':
          await updateGlass('surface', 'reflection', entry.value as num);
          break;
        case 'surfaceBorder':
          await updateGlass('surface', 'border', entry.value as num);
          break;
        case 'surfaceDistortion':
          await updateGlass('surface', 'distortion', entry.value as num);
          break;
        case 'appLockEnabled':
          await setAppLockEnabled(entry.value == true);
          break;
        case 'biometricEnabled':
          await setBiometricEnabled(entry.value == true);
          break;
        case 'morningReminderEnabled':
          await setReminderEnabled('morning', entry.value == true);
          break;
        case 'expenseReminderEnabled':
          await setReminderEnabled('expense', entry.value == true);
          break;
        case 'savingsReminderEnabled':
          await setReminderEnabled('savings', entry.value == true);
          break;
        case 'savingsReminderGoalId':
          await setSavingsReminderGoalId((entry.value as num?)?.toInt());
          break;
      }
    }
  }
}
