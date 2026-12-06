import 'package:flutter/foundation.dart';

import '../data/backup_service.dart';
import '../data/notification_service.dart';
import '../data/finance_database.dart';

class FinanceController extends ChangeNotifier {
  FinanceController._();
  static final FinanceController instance = FinanceController._();

  final FinanceDatabase _db = FinanceDatabase.instance;
  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> wallets = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> transactions = [];
  List<Map<String, dynamic>> budgets = [];
  List<Map<String, dynamic>> goals = [];
  bool isReady = false;
  bool isRefreshing = false;

  bool get onboardingComplete => profile != null;
  String get userName => profile?['name']?.toString() ?? 'Teman';
  int get totalBalance => wallets.fold<int>(
    0,
    (sum, item) => sum + (item['balance'] as num).toInt(),
  );
  int get cashBalance => wallets
      .where((w) => w['kind'] == 'cash')
      .fold<int>(0, (s, w) => s + (w['balance'] as num).toInt());
  int get digitalBalance => wallets
      .where((w) => w['kind'] == 'digital')
      .fold<int>(0, (s, w) => s + (w['balance'] as num).toInt());
  int get totalGoalTarget => goals.fold<int>(
    0,
    (sum, goal) => sum + (goal['target_amount'] as num).toInt(),
  );
  int get totalGoalSaved => goals.fold<int>(
    0,
    (sum, goal) => sum + (goal['saved_amount'] as num).toInt(),
  );

  Future<void> initialize() async {
    await _db.database;
    await refresh();
    isReady = true;
    notifyListeners();
  }

  Future<void> refresh() async {
    if (isRefreshing) return;
    isRefreshing = true;
    try {
      profile = await _db.profile();
      wallets = await _db.all(
        'wallets',
        orderBy: 'kind ASC, name COLLATE NOCASE ASC',
      );
      categories = await _db.all(
        'categories',
        orderBy: 'type ASC, name COLLATE NOCASE ASC',
      );
      transactions = await _db.all(
        'transactions',
        orderBy: 'date DESC, created_at DESC',
      );
      budgets = await _db.all('budgets', orderBy: 'month_key DESC');
      goals = await _db.all('goals', orderBy: 'created_at DESC');
    } finally {
      isRefreshing = false;
    }
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String name,
    required int age,
    required int cashBalance,
    String? digitalWalletName,
    int digitalBalance = 0,
  }) async {
    await _db.completeOnboarding(
      name: name,
      age: age,
      cashBalance: cashBalance,
      digitalWalletName: digitalWalletName,
      digitalBalance: digitalBalance,
    );
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> updateProfile(String name, int age) async {
    await _db.updateProfile(name, age);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> addWallet(String name, String kind, int balance) async {
    await _db.addWallet(name, kind, balance);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> updateWallet(int id, String name, String kind) async {
    await _db.updateWallet(id, name, kind);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> deleteWallet(int id) async {
    await _db.deleteWallet(id);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> addCategory(String name, String type) async {
    await _db.addCategory(name, type);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> saveTransaction(Map<String, dynamic> item) async {
    await _db.saveTransaction(item);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> deleteTransaction(String id) async {
    await _db.deleteTransaction(id);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> saveBudget(int categoryId, String monthKey, int amount) async {
    await _db.saveBudget(categoryId, monthKey, amount);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> deleteBudget(int id) async {
    await _db.deleteBudget(id);
    await refresh();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> addGoal({
    required String name,
    required int target,
    required int initialSaved,
    required int planAmount,
    required String planPeriod,
    String? imageData,
    DateTime? dueDate,
  }) async {
    await _db.addGoal(
      name: name,
      target: target,
      initialSaved: initialSaved,
      planAmount: planAmount,
      planPeriod: planPeriod,
      imageData: imageData,
      dueDate: dueDate,
    );
    await refresh();
    await _syncSavingsReminder();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> updateGoal({
    required int id,
    required String name,
    required int target,
    required int planAmount,
    required String planPeriod,
    String? imageData,
    DateTime? dueDate,
  }) async {
    await _db.updateGoal(
      id: id,
      name: name,
      target: target,
      planAmount: planAmount,
      planPeriod: planPeriod,
      imageData: imageData,
      dueDate: dueDate,
    );
    await refresh();
    await _syncSavingsReminder();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> contributeToGoal(int id, int amount, {String note = ''}) async {
    await _db.addGoalContribution(id, amount, note: note);
    await refresh();
    await _syncSavingsReminder();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<List<Map<String, dynamic>>> goalContributions(int id) =>
      _db.goalContributions(id);

  Future<void> deleteGoal(int id) async {
    await _db.deleteGoal(id);
    await refresh();
    await _syncSavingsReminder();
    BackupService.instance.scheduleAutomaticBackup();
  }

  Future<void> _syncSavingsReminder() async {
    try {
      await NotificationService.instance.syncSchedules(goals: goals);
    } catch (_) {
      // Notification scheduling must never block a financial data operation.
    }
  }

  List<Map<String, dynamic>> monthTransactions(DateTime month) {
    return transactions.where((t) {
      final date = DateTime.tryParse(t['date'].toString());
      return date != null &&
          date.year == month.year &&
          date.month == month.month;
    }).toList();
  }

  int incomeForMonth(DateTime month) => monthTransactions(month)
      .where((t) => t['type'] == 'income')
      .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());

  int expenseForMonth(DateTime month) => monthTransactions(month)
      .where((t) => t['type'] == 'expense')
      .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());

  List<Map<String, dynamic>> transactionsForDate(DateTime date) =>
      transactions.where((t) {
        final itemDate = DateTime.tryParse(t['date'].toString());
        return itemDate != null &&
            itemDate.year == date.year &&
            itemDate.month == date.month &&
            itemDate.day == date.day;
      }).toList();

  String walletName(int? id) {
    if (id == null) return '-';
    for (final wallet in wallets) {
      if (wallet['id'] == id) return wallet['name'].toString();
    }
    return '-';
  }

  String categoryName(int? id) {
    if (id == null) return 'Transfer';
    for (final category in categories) {
      if (category['id'] == id) return category['name'].toString();
    }
    return 'Lainnya';
  }
}
