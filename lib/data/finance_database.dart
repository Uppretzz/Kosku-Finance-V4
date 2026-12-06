import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class FinanceDatabase {
  FinanceDatabase._();
  static final FinanceDatabase instance = FinanceDatabase._();
  Database? _database;
  final Uuid _uuid = const Uuid();

  Future<Database> get database async {
    if (_database != null) return _database!;
    final root = await getDatabasesPath();
    _database = await openDatabase(
      p.join(root, 'kosku_finance.db'),
      version: 2,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE profile (
          id INTEGER PRIMARY KEY CHECK(id = 1), name TEXT NOT NULL, age INTEGER NOT NULL,
          created_at TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE wallets (
          id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, kind TEXT NOT NULL,
          balance INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, type TEXT NOT NULL,
          is_default INTEGER NOT NULL DEFAULT 0)''');
        await db.execute('''CREATE TABLE transactions (
          id TEXT PRIMARY KEY, type TEXT NOT NULL, amount INTEGER NOT NULL,
          description TEXT NOT NULL, category_id INTEGER, wallet_id INTEGER,
          from_wallet_id INTEGER, to_wallet_id INTEGER, date TEXT NOT NULL,
          notes TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL)''');
        await db.execute('''CREATE TABLE budgets (
          id INTEGER PRIMARY KEY AUTOINCREMENT, category_id INTEGER NOT NULL,
          month_key TEXT NOT NULL, limit_amount INTEGER NOT NULL,
          UNIQUE(category_id, month_key))''');
        await db.execute('''CREATE TABLE goals (
          id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
          target_amount INTEGER NOT NULL, saved_amount INTEGER NOT NULL DEFAULT 0,
          due_date TEXT, created_at TEXT NOT NULL,
          image_data TEXT,
          plan_amount INTEGER NOT NULL DEFAULT 0,
          plan_period TEXT NOT NULL DEFAULT 'monthly')''');
        await db.execute('''CREATE TABLE goal_contributions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          goal_id INTEGER NOT NULL,
          amount INTEGER NOT NULL,
          occurred_at TEXT NOT NULL,
          note TEXT NOT NULL DEFAULT '',
          FOREIGN KEY(goal_id) REFERENCES goals(id) ON DELETE CASCADE)''');
        final batch = db.batch();
        const incomes = [
          'Uang saku',
          'Gaji',
          'Freelance',
          'Hadiah',
          'Pemasukan lain',
        ];
        const expenses = [
          'Makanan',
          'Transportasi',
          'Kos',
          'Tagihan',
          'Sekolah',
          'Belanja',
          'Kesehatan',
          'Hiburan',
          'Kebutuhan lain',
        ];
        for (final item in incomes) {
          batch.insert('categories', {
            'name': item,
            'type': 'income',
            'is_default': 1,
          });
        }
        for (final item in expenses) {
          batch.insert('categories', {
            'name': item,
            'type': 'expense',
            'is_default': 1,
          });
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE goals ADD COLUMN image_data TEXT');
          await db.execute(
            'ALTER TABLE goals ADD COLUMN plan_amount INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            "ALTER TABLE goals ADD COLUMN plan_period TEXT NOT NULL DEFAULT 'monthly'",
          );
          await db.execute('''CREATE TABLE goal_contributions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            goal_id INTEGER NOT NULL,
            amount INTEGER NOT NULL,
            occurred_at TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            FOREIGN KEY(goal_id) REFERENCES goals(id) ON DELETE CASCADE)''');
          await db.execute(
            """INSERT INTO goal_contributions (goal_id, amount, occurred_at, note)
            SELECT id, saved_amount, COALESCE(created_at, CURRENT_TIMESTAMP), 'Saldo awal dari versi sebelumnya'
            FROM goals WHERE saved_amount > 0""",
          );
        }
      },
    );
    return _database!;
  }

  String _now() => DateTime.now().toIso8601String();

  Future<List<Map<String, dynamic>>> all(
    String table, {
    String? orderBy,
  }) async {
    final db = await database;
    return db.query(table, orderBy: orderBy);
  }

  Future<Map<String, dynamic>?> profile() async {
    final db = await database;
    final rows = await db.query('profile', where: 'id = 1', limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> completeOnboarding({
    required String name,
    required int age,
    required int cashBalance,
    String? digitalWalletName,
    int digitalBalance = 0,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('profile', {
        'id': 1,
        'name': name.trim(),
        'age': age,
        'created_at': _now(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('wallets', {
        'name': 'Tunai',
        'kind': 'cash',
        'balance': cashBalance,
        'created_at': _now(),
      });
      if ((digitalWalletName ?? '').trim().isNotEmpty || digitalBalance > 0) {
        await txn.insert('wallets', {
          'name': (digitalWalletName ?? '').trim().isEmpty
              ? 'Dompet Digital'
              : digitalWalletName!.trim(),
          'kind': 'digital',
          'balance': digitalBalance,
          'created_at': _now(),
        });
      }
    });
  }

  Future<void> updateProfile(String name, int age) async {
    final db = await database;
    await db.update('profile', {
      'name': name.trim(),
      'age': age,
    }, where: 'id = 1');
  }

  Future<int> addWallet(String name, String kind, int balance) async {
    final db = await database;
    return db.insert('wallets', {
      'name': name.trim(),
      'kind': kind,
      'balance': balance,
      'created_at': _now(),
    });
  }

  Future<void> updateWallet(int id, String name, String kind) async {
    final db = await database;
    await db.update(
      'wallets',
      {'name': name.trim(), 'kind': kind},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteWallet(int id) async {
    final db = await database;
    final uses = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM transactions WHERE wallet_id = ? OR from_wallet_id = ? OR to_wallet_id = ?',
      [id, id, id],
    );
    if ((uses.first['total'] as int) > 0) {
      throw StateError(
        'Dompet ini sudah dipakai transaksi dan tidak bisa dihapus.',
      );
    }
    await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> addCategory(String name, String type) async {
    final db = await database;
    return db.insert('categories', {
      'name': name.trim(),
      'type': type,
      'is_default': 0,
    });
  }

  Future<void> saveTransaction(Map<String, dynamic> item) async {
    final db = await database;
    final id = item['id']?.toString().isNotEmpty == true
        ? item['id'].toString()
        : _uuid.v4();
    final record = <String, dynamic>{
      ...item,
      'id': id,
      'amount': (item['amount'] as num).toInt(),
      'date': item['date'] is DateTime
          ? (item['date'] as DateTime).toIso8601String()
          : item['date'].toString(),
      'created_at': item['created_at'] ?? _now(),
    };
    await db.transaction((txn) async {
      final oldRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (oldRows.isNotEmpty) {
        await _applyWalletEffect(txn, oldRows.first, -1);
        await txn.update(
          'transactions',
          record,
          where: 'id = ?',
          whereArgs: [id],
        );
      } else {
        await txn.insert('transactions', record);
      }
      await _applyWalletEffect(txn, record, 1);
    });
  }

  Future<void> _applyWalletEffect(
    Transaction txn,
    Map<String, dynamic> item,
    int sign,
  ) async {
    final amount = (item['amount'] as num).toInt() * sign;
    final type = item['type'];
    if (type == 'income') {
      await txn.rawUpdate(
        'UPDATE wallets SET balance = balance + ? WHERE id = ?',
        [amount, item['wallet_id']],
      );
    } else if (type == 'expense') {
      await txn.rawUpdate(
        'UPDATE wallets SET balance = balance - ? WHERE id = ?',
        [amount, item['wallet_id']],
      );
    } else if (type == 'transfer') {
      await txn.rawUpdate(
        'UPDATE wallets SET balance = balance - ? WHERE id = ?',
        [amount, item['from_wallet_id']],
      );
      await txn.rawUpdate(
        'UPDATE wallets SET balance = balance + ? WHERE id = ?',
        [amount, item['to_wallet_id']],
      );
    }
  }

  Future<void> deleteTransaction(String id) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) return;
      await _applyWalletEffect(txn, rows.first, -1);
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> saveBudget(
    int categoryId,
    String monthKey,
    int limitAmount,
  ) async {
    final db = await database;
    await db.insert('budgets', {
      'category_id': categoryId,
      'month_key': monthKey,
      'limit_amount': limitAmount,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteBudget(int id) async {
    final db = await database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> addGoal({
    required String name,
    required int target,
    required int initialSaved,
    required int planAmount,
    required String planPeriod,
    String? imageData,
    DateTime? dueDate,
  }) async {
    if (name.trim().isEmpty ||
        target <= 0 ||
        initialSaved < 0 ||
        planAmount <= 0 ||
        !['daily', 'weekly', 'monthly'].contains(planPeriod)) {
      throw ArgumentError('Data target tabungan tidak valid.');
    }
    final db = await database;
    return db.transaction((txn) async {
      final saved = initialSaved.clamp(0, target).toInt();
      final id = await txn.insert('goals', {
        'name': name.trim(),
        'target_amount': target,
        'saved_amount': saved,
        'due_date': dueDate?.toIso8601String(),
        'created_at': _now(),
        'image_data': imageData,
        'plan_amount': planAmount,
        'plan_period': planPeriod,
      });
      if (saved > 0) {
        await txn.insert('goal_contributions', {
          'goal_id': id,
          'amount': saved,
          'occurred_at': _now(),
          'note': 'Saldo awal target',
        });
      }
      return id;
    });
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
    if (name.trim().isEmpty ||
        target <= 0 ||
        planAmount <= 0 ||
        !['daily', 'weekly', 'monthly'].contains(planPeriod)) {
      throw ArgumentError('Data target tabungan tidak valid.');
    }
    final db = await database;
    await db.update(
      'goals',
      {
        'name': name.trim(),
        'target_amount': target,
        'plan_amount': planAmount,
        'plan_period': planPeriod,
        'image_data': imageData,
        'due_date': dueDate?.toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> addGoalContribution(
    int id,
    int amount, {
    String note = '',
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Nominal kontribusi harus lebih dari nol.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'goals',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Target tabungan tidak ditemukan.');
      final goal = rows.first;
      final target = (goal['target_amount'] as num).toInt();
      final saved = (goal['saved_amount'] as num).toInt();
      final remaining = target - saved;
      if (remaining <= 0) throw StateError('Target ini sudah tercapai.');
      if (amount > remaining) {
        throw StateError('Kontribusi melebihi sisa target.');
      }
      await txn.update(
        'goals',
        {'saved_amount': saved + amount},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.insert('goal_contributions', {
        'goal_id': id,
        'amount': amount,
        'occurred_at': _now(),
        'note': note.trim(),
      });
    });
  }

  Future<List<Map<String, dynamic>>> goalContributions(int goalId) async {
    final db = await database;
    return db.query(
      'goal_contributions',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'occurred_at DESC, id DESC',
    );
  }

  Future<void> deleteGoal(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'goal_contributions',
        where: 'goal_id = ?',
        whereArgs: [id],
      );
      await txn.delete('goals', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<Map<String, dynamic>> exportSnapshot() async {
    final db = await database;
    final result = <String, dynamic>{};
    for (final table in [
      'profile',
      'wallets',
      'categories',
      'transactions',
      'budgets',
      'goals',
      'goal_contributions',
    ]) {
      result[table] = await db.query(table);
    }
    return result;
  }

  Future<void> restoreSnapshot(Map<String, dynamic> snapshot) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final table in [
        'goal_contributions',
        'transactions',
        'budgets',
        'goals',
        'wallets',
        'categories',
        'profile',
      ]) {
        await txn.delete(table);
      }
      for (final table in [
        'profile',
        'wallets',
        'categories',
        'transactions',
        'budgets',
        'goals',
        'goal_contributions',
      ]) {
        final rows = snapshot[table];
        if (rows is List) {
          for (final row in rows) {
            if (row is Map) {
              await txn.insert(
                table,
                Map<String, Object?>.from(row),
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          }
        }
      }
      // Version 1 backups did not contain contribution history. Preserve their
      // existing saved amount as a single opening contribution after restore.
      if (snapshot['goal_contributions'] is! List) {
        await txn.execute(
          """INSERT INTO goal_contributions (goal_id, amount, occurred_at, note)
          SELECT id, saved_amount, COALESCE(created_at, CURRENT_TIMESTAMP), 'Saldo awal dari backup versi lama'
          FROM goals WHERE saved_amount > 0""",
        );
      }
    });
  }
}
