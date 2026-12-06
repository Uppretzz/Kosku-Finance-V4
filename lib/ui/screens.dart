import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/finance_controller.dart';
import '../core/app_settings.dart';
import '../core/money.dart';
import '../core/savings_estimator.dart';
import '../data/backup_service.dart';
import '../data/notification_service.dart';
import 'components.dart';

final _finance = FinanceController.instance;

void _snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> showTransactionSheet(
  BuildContext context, {
  String type = 'expense',
  Map<String, dynamic>? existing,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => TransactionFormSheet(initialType: type, existing: existing),
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) {
      final now = DateTime.now();
      final incomes = _finance.incomeForMonth(now);
      final expenses = _finance.expenseForMonth(now);
      final recent = _finance.transactions.take(5).toList();
      return PagePadding(
        child: RefreshIndicator(
          onRefresh: _finance.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${_finance.userName} 👋',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  CircleAvatar(
                    radius: 21,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    child: Text(
                      _finance.userName.isEmpty
                          ? 'K'
                          : _finance.userName.substring(0, 1).toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Builder(
                builder: (context) {
                  final isDark = Theme.of(context).brightness == Brightness.dark;
                  final balanceForeground = isDark ? Colors.white : Colors.black;
                  return GlassSurface(
                    color: isDark
                        ? const Color(0xFF202020)
                        : const Color(0xFFFDFDFD),
                    padding: const EdgeInsets.all(21),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TOTAL SALDO',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.5,
                            color: balanceForeground.withValues(alpha: 0.66),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          Money.format(_finance.totalBalance),
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: balanceForeground,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _BalanceColumn(
                                label: 'Tunai',
                                amount: _finance.cashBalance,
                                icon: Icons.payments_outlined,
                                foreground: balanceForeground,
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 34,
                              color: balanceForeground.withValues(alpha: 0.18),
                            ),
                            const SizedBox(width: 18),
                            Expanded(
                              child: _BalanceColumn(
                                label: 'Digital',
                                amount: _finance.digitalBalance,
                                icon: Icons.account_balance_wallet_outlined,
                                foreground: balanceForeground,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Pemasukan bulan ini',
                      amount: incomes,
                      icon: Icons.trending_up_rounded,
                      color: incomeGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Pengeluaran bulan ini',
                      amount: expenses,
                      icon: Icons.trending_down_rounded,
                      color: expenseRed,
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const Scaffold(
                        body: SafeArea(child: ReportsScreen()),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: const Text('Lihat selengkapnya'),
                ),
              ),
              const SizedBox(height: 12),
              const SectionHeading('Aksi cepat'),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(
                    child: GlassAction(
                      icon: Icons.add_rounded,
                      label: 'Pemasukan',
                      onTap: () =>
                          showTransactionSheet(context, type: 'income'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GlassAction(
                      icon: Icons.remove_rounded,
                      label: 'Pengeluaran',
                      onTap: () =>
                          showTransactionSheet(context, type: 'expense'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GlassAction(
                      icon: Icons.swap_horiz_rounded,
                      label: 'Transfer',
                      onTap: () =>
                          showTransactionSheet(context, type: 'transfer'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 23),
              SectionHeading(
                'Dompet',
                trailing: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WalletsScreen()),
                  ),
                  child: const Text('Kelola'),
                ),
              ),
              const SizedBox(height: 10),
              if (_finance.wallets.isEmpty)
                const EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Belum ada dompet',
                  subtitle: 'Tambahkan dompet untuk mulai mengelola saldo.',
                )
              else
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _finance.wallets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final wallet = _finance.wallets[index];
                      return SizedBox(
                        width: 190,
                        child: GlassSurface(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    wallet['kind'] == 'cash'
                                        ? Icons.payments_outlined
                                        : Icons.account_balance_wallet_outlined,
                                    size: 17,
                                  ),
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      wallet['name'].toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                Money.format(wallet['balance'] as num),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 23),
              const SectionHeading('Transaksi terbaru'),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                const EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada transaksi',
                  subtitle:
                      'Transaksi yang kamu tambahkan akan muncul di sini.',
                )
              else
                GlassSurface(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < recent.length; i++) ...[
                        TransactionTile(
                          item: recent[i],
                          onTap: () => showTransactionSheet(
                            context,
                            existing: recent[i],
                            type: recent[i]['type'].toString(),
                          ),
                        ),
                        if (i != recent.length - 1) const Divider(height: 1),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              SectionHeading(
                'Ringkasan anggaran',
                trailing: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BudgetsScreen()),
                  ),
                  child: const Text('Lihat semua'),
                ),
              ),
              const SizedBox(height: 8),
              _BudgetPreview(),
              const SizedBox(height: 18),
              SectionHeading(
                'Target tabungan',
                trailing: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GoalsScreen()),
                  ),
                  child: const Text('Lihat semua'),
                ),
              ),
              const SizedBox(height: 8),
              _GoalPreview(),
              const SizedBox(height: 26),
            ],
          ),
        ),
      );
    },
  );
}

class _BalanceColumn extends StatelessWidget {
  const _BalanceColumn({
    required this.label,
    required this.amount,
    required this.icon,
    required this.foreground,
  });
  final String label;
  final int amount;
  final IconData icon;
  final Color foreground;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: foreground.withValues(alpha: 0.8)),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: foreground.withValues(alpha: 0.64),
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              Money.compact(amount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });
  final String label;
  final int amount;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 10),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          Money.compact(amount),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class _BudgetPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final current = _finance.budgets
        .where((b) => b['month_key'] == monthKey(now))
        .toList();
    if (current.isEmpty) {
      return GlassSurface(
        child: Row(
          children: [
            const Icon(Icons.savings_outlined),
            const SizedBox(width: 12),
            const Expanded(child: Text('Belum ada anggaran bulan ini')),
            TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const BudgetsScreen())),
              child: const Text('Buat'),
            ),
          ],
        ),
      );
    }
    return Column(
      children: current.take(2).map((budget) {
        final categoryId = budget['category_id'] as int;
        final categoryName = _finance.categoryName(categoryId);
        final used = _finance
            .monthTransactions(now)
            .where(
              (t) => t['type'] == 'expense' && t['category_id'] == categoryId,
            )
            .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
        final limit = (budget['limit_amount'] as num).toInt();
        final ratio = limit == 0
            ? 0.0
            : (used / limit).clamp(0.0, 1.0).toDouble();
        final color = ratio >= 1
            ? expenseRed
            : ratio >= 0.8
            ? Colors.orange
            : incomeGreen;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GlassSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        categoryName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${(ratio * 100).round()}%',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    color: color,
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '${Money.format(used)} dari ${Money.format(limit)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _GoalPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (_finance.goals.isEmpty) {
      return GlassSurface(
        child: Row(
          children: [
            const Icon(Icons.flag_outlined),
            const SizedBox(width: 12),
            const Expanded(child: Text('Belum ada target tabungan')),
            TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const GoalsScreen())),
              child: const Text('Buat'),
            ),
          ],
        ),
      );
    }
    return Column(
      children: _finance.goals.take(2).map((goal) {
        final target = (goal['target_amount'] as num).toInt();
        final saved = (goal['saved_amount'] as num).toInt();
        final ratio = target <= 0
            ? 0.0
            : (saved / target).clamp(0.0, 1.0).toDouble();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: GlassSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        goal['name'].toString(),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text('${(ratio * 100).round()}%'),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(value: ratio, minHeight: 7),
                ),
                const SizedBox(height: 7),
                Text(
                  '${Money.format(saved)} / ${Money.format(target)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});
  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  String _filter = 'all';
  String _query = '';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) {
      final items = _finance.transactions.where((t) {
        final matchesType = _filter == 'all' || t['type'] == _filter;
        final q = _query.toLowerCase();
        final matchesQuery =
            t['description'].toString().toLowerCase().contains(q) ||
            _finance
                .categoryName(t['category_id'] as int?)
                .toLowerCase()
                .contains(q);
        return matchesType && matchesQuery;
      }).toList();
      return PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Transaksi',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 15),
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Cari transaksi atau kategori',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in [
                    ('all', 'Semua'),
                    ('income', 'Pemasukan'),
                    ('expense', 'Pengeluaran'),
                    ('transfer', 'Transfer'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: Text(item.$2),
                        selected: _filter == item.$1,
                        onSelected: (_) => setState(() => _filter = item.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Transaksi tidak ditemukan',
                        subtitle:
                            'Coba ubah pencarian atau tambahkan transaksi baru.',
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _finance.refresh,
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return GlassSurface(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            child: TransactionTile(
                              item: item,
                              onTap: () => showTransactionSheet(
                                context,
                                existing: item,
                                type: item['type'].toString(),
                              ),
                              onDelete: () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Hapus transaksi?'),
                                    content: const Text(
                                      'Saldo dompet akan disesuaikan kembali.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(context, false),
                                        child: const Text('Batal'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(context, true),
                                        child: const Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true) {
                                  await _finance.deleteTransaction(
                                    item['id'].toString(),
                                  );
                                  if (context.mounted) {
                                    _snack(context, 'Transaksi dihapus.');
                                  }
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => showTransactionSheet(context),
                icon: const Icon(Icons.add),
                label: const Text('Tambah transaksi'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.item,
    this.onTap,
    this.onDelete,
  });
  final Map<String, dynamic> item;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  @override
  Widget build(BuildContext context) {
    final type = item['type'].toString();
    final amount = (item['amount'] as num).toInt();
    final date = DateTime.tryParse(item['date'].toString());
    final color = type == 'income'
        ? incomeGreen
        : type == 'expense'
        ? expenseRed
        : Theme.of(context).colorScheme.primary;
    final icon = type == 'income'
        ? Icons.south_west_rounded
        : type == 'expense'
        ? Icons.north_east_rounded
        : Icons.swap_horiz_rounded;
    final wallet = type == 'transfer'
        ? '${_finance.walletName(item['from_wallet_id'] as int?)} → ${_finance.walletName(item['to_wallet_id'] as int?)}'
        : _finance.walletName(item['wallet_id'] as int?);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(icon, color: color, size: 19),
      ),
      title: Text(
        item['description'].toString(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
      subtitle: Text(
        '${type == 'transfer' ? 'Transfer' : _finance.categoryName(item['category_id'] as int?)} • $wallet • ${date == null ? '-' : DateFormat('d MMM yyyy', 'id_ID').format(date)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${type == 'income'
                ? '+'
                : type == 'expense'
                ? '-'
                : ''}${Money.format(amount)}',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          if (onDelete != null)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') onTap?.call();
                if (v == 'delete') onDelete?.call();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Hapus')),
              ],
            ),
        ],
      ),
    );
  }
}

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({
    super.key,
    required this.initialType,
    this.existing,
  });
  final String initialType;
  final Map<String, dynamic>? existing;
  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late final TextEditingController _notes;
  late String _type;
  DateTime _date = DateTime.now();
  int? _categoryId;
  int? _walletId;
  int? _fromWalletId;
  int? _toWalletId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.existing;
    _type = item?['type']?.toString() ?? widget.initialType;
    _amount = TextEditingController(
      text: item == null ? '' : (item['amount'] as num).toInt().toString(),
    );
    _description = TextEditingController(
      text: item?['description']?.toString() ?? '',
    );
    _notes = TextEditingController(text: item?['notes']?.toString() ?? '');
    _date =
        DateTime.tryParse(item?['date']?.toString() ?? '') ?? DateTime.now();
    _categoryId = item?['category_id'] as int?;
    _walletId = item?['wallet_id'] as int?;
    _fromWalletId = item?['from_wallet_id'] as int?;
    _toWalletId = item?['to_wallet_id'] as int?;
    if (_walletId == null && _finance.wallets.isNotEmpty) {
      _walletId = _finance.wallets.first['id'] as int;
    }
    if (_fromWalletId == null && _finance.wallets.isNotEmpty) {
      _fromWalletId = _finance.wallets.first['id'] as int;
    }
    if (_toWalletId == null && _finance.wallets.length > 1) {
      _toWalletId = _finance.wallets[1]['id'] as int;
    }
    _selectDefaultCategory();
  }

  void _selectDefaultCategory() {
    if (_categoryId != null) return;
    final candidates = _finance.categories
        .where((c) => c['type'] == _type)
        .toList();
    if (candidates.isNotEmpty) _categoryId = candidates.first['id'] as int;
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _date = selected);
  }

  Future<void> _addCategory() async {
    final name = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kategori baru'),
        content: TextField(
          controller: name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nama kategori'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.text.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      await _finance.addCategory(result, _type);
      if (!mounted) return;
      final createdItems = _finance.categories
          .where((c) => c['name'] == result && c['type'] == _type)
          .toList();
      setState(
        () => _categoryId = createdItems.isEmpty
            ? null
            : createdItems.first['id'] as int,
      );
    }
    name.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final amount = Money.parse(_amount.text);
    if (amount <= 0) return;
    if (_finance.wallets.isEmpty) {
      _snack(context, 'Tambahkan dompet terlebih dahulu.');
      return;
    }
    if (_type == 'transfer' &&
        (_fromWalletId == null ||
            _toWalletId == null ||
            _fromWalletId == _toWalletId)) {
      _snack(context, 'Pilih dua dompet yang berbeda untuk transfer.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _finance.saveTransaction({
        'id': widget.existing?['id']?.toString() ?? '',
        'type': _type,
        'amount': amount,
        'description': _description.text.trim(),
        'category_id': _type == 'transfer' ? null : _categoryId,
        'wallet_id': _type == 'transfer' ? null : _walletId,
        'from_wallet_id': _type == 'transfer' ? _fromWalletId : null,
        'to_wallet_id': _type == 'transfer' ? _toWalletId : null,
        'date': _date.toIso8601String(),
        'notes': _notes.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) _snack(context, 'Gagal menyimpan transaksi: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableCategories = _finance.categories
        .where((c) => c['type'] == _type)
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? 'Tambah transaksi'
                          : 'Edit transaksi',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'income',
                    label: Text('Masuk'),
                    icon: Icon(Icons.south_west),
                  ),
                  ButtonSegment(
                    value: 'expense',
                    label: Text('Keluar'),
                    icon: Icon(Icons.north_east),
                  ),
                  ButtonSegment(
                    value: 'transfer',
                    label: Text('Transfer'),
                    icon: Icon(Icons.swap_horiz),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) => setState(() {
                  _type = selection.first;
                  _categoryId = null;
                  _selectDefaultCategory();
                }),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) => Money.parse(v ?? '') <= 0
                    ? 'Nominal harus lebih dari nol'
                    : null,
              ),
              const SizedBox(height: 11),
              TextFormField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Keterangan',
                  prefixIcon: Icon(Icons.short_text_rounded),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Keterangan wajib diisi'
                    : null,
              ),
              const SizedBox(height: 11),
              if (_type != 'transfer') ...[
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('category-$_type-$_categoryId'),
                        initialValue:
                            availableCategories.any(
                              (c) => c['id'] == _categoryId,
                            )
                            ? _categoryId
                            : (availableCategories.isNotEmpty
                                  ? availableCategories.first['id'] as int
                                  : null),
                        decoration: const InputDecoration(
                          labelText: 'Kategori',
                        ),
                        items: availableCategories
                            .map(
                              (c) => DropdownMenuItem<int>(
                                value: c['id'] as int,
                                child: Text(
                                  c['name'].toString(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _categoryId = v),
                        validator: (v) => v == null ? 'Pilih kategori' : null,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tambah kategori',
                      onPressed: _addCategory,
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<int>(
                  initialValue: _walletId,
                  decoration: const InputDecoration(labelText: 'Dompet'),
                  items: _finance.wallets
                      .map(
                        (w) => DropdownMenuItem<int>(
                          value: w['id'] as int,
                          child: Text(w['name'].toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _walletId = v),
                  validator: (v) => v == null ? 'Pilih dompet' : null,
                ),
              ] else ...[
                DropdownButtonFormField<int>(
                  initialValue: _fromWalletId,
                  decoration: const InputDecoration(labelText: 'Dari dompet'),
                  items: _finance.wallets
                      .map(
                        (w) => DropdownMenuItem<int>(
                          value: w['id'] as int,
                          child: Text(w['name'].toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _fromWalletId = v),
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<int>(
                  initialValue: _toWalletId,
                  decoration: const InputDecoration(labelText: 'Ke dompet'),
                  items: _finance.wallets
                      .map(
                        (w) => DropdownMenuItem<int>(
                          value: w['id'] as int,
                          child: Text(w['name'].toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _toWalletId = v),
                ),
                const SizedBox(height: 7),
                Text(
                  'Transfer tidak menambah pemasukan/pengeluaran dan tidak mengubah total saldo.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 11),
              InkWell(
                onTap: _chooseDate,
                borderRadius: BorderRadius.circular(15),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(
                    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_date),
                  ),
                ),
              ),
              const SizedBox(height: 11),
              TextFormField(
                controller: _notes,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan tambahan (opsional)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 19),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : 'Simpan transaksi'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) {
      final monthItems = _finance.monthTransactions(_month);
      final dayItems = _finance.transactionsForDate(_selected);
      final dayIncome = dayItems
          .where((t) => t['type'] == 'income')
          .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
      final dayExpense = dayItems
          .where((t) => t['type'] == 'expense')
          .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
      final firstWeekday = DateTime(_month.year, _month.month, 1).weekday % 7;
      final totalDays = DateUtils.getDaysInMonth(_month.year, _month.month);
      return PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kalender',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 14),
            GlassSurface(
              padding: const EdgeInsets.fromLTRB(13, 13, 13, 15),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month - 1),
                        ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          DateFormat('MMMM yyyy', 'id_ID').format(_month),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(
                          () =>
                              _month = DateTime(_month.year, _month.month + 1),
                        ),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab']
                        .map(
                          (d) => Expanded(
                            child: Center(
                              child: Text(
                                d,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final itemWidth = constraints.maxWidth / 7;
                      return Wrap(
                        children: [
                          for (var i = 0; i < firstWeekday; i++)
                            SizedBox(width: itemWidth, height: 49),
                          for (var day = 1; day <= totalDays; day++)
                            Builder(
                              builder: (context) {
                                final date = DateTime(
                                  _month.year,
                                  _month.month,
                                  day,
                                );
                                final items = monthItems.where((t) {
                                  final d = DateTime.tryParse(
                                    t['date'].toString(),
                                  );
                                  return d?.day == day;
                                }).toList();
                                final hasIncome = items.any(
                                  (t) => t['type'] == 'income',
                                );
                                final hasExpense = items.any(
                                  (t) => t['type'] == 'expense',
                                );
                                final active =
                                    dateKey(date) == dateKey(_selected);
                                return SizedBox(
                                  width: itemWidth,
                                  height: 49,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(13),
                                    onTap: () =>
                                        setState(() => _selected = date),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 31,
                                          height: 31,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: active
                                                ? Theme.of(
                                                    context,
                                                  ).colorScheme.primary
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              11,
                                            ),
                                          ),
                                          child: Text(
                                            '$day',
                                            style: TextStyle(
                                              fontWeight: active
                                                  ? FontWeight.w900
                                                  : FontWeight.w500,
                                              color: active
                                                  ? Theme.of(
                                                      context,
                                                    ).colorScheme.onPrimary
                                                  : Theme.of(
                                                      context,
                                                    ).colorScheme.onSurface,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (hasIncome)
                                              Container(
                                                width: 4,
                                                height: 4,
                                                decoration: const BoxDecoration(
                                                  color: incomeGreen,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            if (hasIncome && hasExpense)
                                              const SizedBox(width: 3),
                                            if (hasExpense)
                                              Container(
                                                width: 4,
                                                height: 4,
                                                decoration: const BoxDecoration(
                                                  color: expenseRed,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      _LegendDot(color: incomeGreen, label: 'Pemasukan'),
                      const SizedBox(width: 16),
                      _LegendDot(color: expenseRed, label: 'Pengeluaran'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 17),
            SectionHeading(
              DateFormat('EEEE, d MMMM', 'id_ID').format(_selected),
            ),
            const SizedBox(height: 9),
            GlassSurface(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pemasukan hari ini',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Money.format(dayIncome),
                          style: const TextStyle(
                            color: incomeGreen,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pengeluaran hari ini',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Money.format(dayExpense),
                          style: const TextStyle(
                            color: expenseRed,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            Expanded(
              child: dayItems.isEmpty
                  ? const Center(
                      child: EmptyState(
                        icon: Icons.event_note_outlined,
                        title: 'Tidak ada transaksi',
                        subtitle: 'Belum ada transaksi pada tanggal ini.',
                      ),
                    )
                  : ListView.separated(
                      itemCount: dayItems.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 7),
                      itemBuilder: (context, index) => GlassSurface(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 4,
                        ),
                        child: TransactionTile(
                          item: dayItems[index],
                          onTap: () => showTransactionSheet(
                            context,
                            existing: dayItems[index],
                            type: dayItems[index]['type'].toString(),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      );
    },
  );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});
  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _period = 'month';
  DateTime _anchor = DateTime.now();

  List<Map<String, dynamic>> get _periodItems {
    if (_period == 'day') return _finance.transactionsForDate(_anchor);
    if (_period == 'week') {
      final start = DateTime(
        _anchor.year,
        _anchor.month,
        _anchor.day,
      ).subtract(Duration(days: _anchor.weekday - 1));
      final end = start.add(const Duration(days: 7));
      return _finance.transactions.where((t) {
        final date = DateTime.tryParse(t['date'].toString());
        return date != null && !date.isBefore(start) && date.isBefore(end);
      }).toList();
    }
    return _finance.monthTransactions(_anchor);
  }

  String get _periodLabel {
    if (_period == 'day') {
      return DateFormat('d MMMM yyyy', 'id_ID').format(_anchor);
    }
    if (_period == 'week') {
      final start = DateTime(
        _anchor.year,
        _anchor.month,
        _anchor.day,
      ).subtract(Duration(days: _anchor.weekday - 1));
      final end = start.add(const Duration(days: 6));
      return '${DateFormat('d MMM', 'id_ID').format(start)} – ${DateFormat('d MMM yyyy', 'id_ID').format(end)}';
    }
    return DateFormat('MMMM yyyy', 'id_ID').format(_anchor);
  }

  void _shift(int amount) {
    setState(() {
      if (_period == 'day') {
        _anchor = _anchor.add(Duration(days: amount));
      } else if (_period == 'week') {
        _anchor = _anchor.add(Duration(days: amount * 7));
      } else {
        _anchor = DateTime(_anchor.year, _anchor.month + amount, 1);
      }
    });
  }

  Future<void> _exportCsv() async {
    final items = _periodItems;
    final rows = <List<String>>[
      [
        'Tanggal',
        'Jenis',
        'Keterangan',
        'Kategori',
        'Dompet',
        'Nominal',
        'Catatan',
      ],
      ...items.map((t) {
        final date = DateTime.tryParse(t['date'].toString());
        final type = t['type'].toString();
        final wallet = type == 'transfer'
            ? '${_finance.walletName(t['from_wallet_id'] as int?)} -> ${_finance.walletName(t['to_wallet_id'] as int?)}'
            : _finance.walletName(t['wallet_id'] as int?);
        return [
          date == null ? '' : DateFormat('yyyy-MM-dd').format(date),
          type,
          t['description'].toString(),
          _finance.categoryName(t['category_id'] as int?),
          wallet,
          (t['amount'] as num).toInt().toString(),
          t['notes'].toString(),
        ];
      }),
    ];
    String escape(String value) => '"${value.replaceAll('"', '""')}"';
    final csv = rows.map((row) => row.map(escape).join(',')).join('\r\n');
    final temp = await Directory.systemTemp.createTemp('kosku_csv_');
    final file = File(
      '${temp.path}/KosKu-$_period-${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString('\uFEFF$csv', flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        text: 'Laporan transaksi KosKu Finance • $_periodLabel',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) {
      final items = _periodItems;
      final income = items
          .where((t) => t['type'] == 'income')
          .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
      final expense = items
          .where((t) => t['type'] == 'expense')
          .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
      final categories = <int, int>{};
      final wallets = <int, int>{};
      for (final t in items.where((t) => t['type'] == 'expense')) {
        final categoryId = (t['category_id'] as int?) ?? -1;
        final walletId = (t['wallet_id'] as int?) ?? -1;
        categories[categoryId] =
            (categories[categoryId] ?? 0) + (t['amount'] as num).toInt();
        wallets[walletId] =
            (wallets[walletId] ?? 0) + (t['amount'] as num).toInt();
      }
      final categoryEntries = categories.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final walletEntries = wallets.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final previousMonth = DateTime(_anchor.year, _anchor.month - 1, 1);
      final previousItems = _finance.monthTransactions(previousMonth);
      final previousIncome = previousItems
          .where((t) => t['type'] == 'income')
          .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
      final previousExpense = previousItems
          .where((t) => t['type'] == 'expense')
          .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
      return PagePadding(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Laporan',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ekspor CSV',
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.file_download_outlined),
                ),
              ],
            ),
            const SizedBox(height: 9),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'day', label: Text('Harian')),
                ButtonSegment(value: 'week', label: Text('Mingguan')),
                ButtonSegment(value: 'month', label: Text('Bulanan')),
              ],
              selected: {_period},
              onSelectionChanged: (v) => setState(() => _period = v.first),
            ),
            const SizedBox(height: 9),
            GlassSurface(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      _periodLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ReportStat(
                    label: 'Pemasukan',
                    value: income,
                    color: incomeGreen,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _ReportStat(
                    label: 'Pengeluaran',
                    value: expense,
                    color: expenseRed,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            GlassSurface(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Arus bersih',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          Money.format(income - expense),
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 21,
                            color: income - expense >= 0
                                ? incomeGreen
                                : expenseRed,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    income - expense >= 0
                        ? Icons.trending_up
                        : Icons.trending_down,
                    size: 29,
                    color: income - expense >= 0 ? incomeGreen : expenseRed,
                  ),
                ],
              ),
            ),
            if (_period == 'month') ...[
              const SizedBox(height: 9),
              GlassSurface(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Dibanding bulan sebelumnya',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pemasukan lalu',
                                style: TextStyle(fontSize: 10, color: muted),
                              ),
                              Text(
                                Money.compact(previousIncome),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Pengeluaran lalu',
                                style: TextStyle(fontSize: 10, color: muted),
                              ),
                              Text(
                                Money.compact(previousExpense),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Selisih pemasukan: ${Money.format(income - previousIncome)} • Selisih pengeluaran: ${Money.format(expense - previousExpense)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: EmptyState(
                        icon: Icons.pie_chart_outline,
                        title: 'Belum ada data',
                        subtitle:
                            'Transaksi pada periode ini akan diringkas di sini.',
                      ),
                    )
                  : ListView(
                      children: [
                        const SectionHeading('Pengeluaran per kategori'),
                        const SizedBox(height: 8),
                        if (categoryEntries.isEmpty)
                          const Text(
                            'Tidak ada pengeluaran pada periode ini.',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                        for (final entry in categoryEntries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: GlassSurface(
                              padding: const EdgeInsets.all(13),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _finance.categoryName(
                                            entry.key == -1 ? null : entry.key,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        Money.format(entry.value),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: LinearProgressIndicator(
                                      value: expense == 0
                                          ? 0
                                          : (entry.value / expense)
                                                .clamp(0.0, 1.0)
                                                .toDouble(),
                                      minHeight: 7,
                                      color: expenseRed,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${expense == 0 ? 0 : (entry.value * 100 / expense).round()}% dari pengeluaran',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        const SectionHeading('Pengeluaran per dompet'),
                        const SizedBox(height: 8),
                        if (walletEntries.isEmpty)
                          const Text(
                            'Tidak ada pengeluaran pada periode ini.',
                            style: TextStyle(color: muted, fontSize: 12),
                          ),
                        for (final entry in walletEntries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: GlassSurface(
                              padding: const EdgeInsets.all(13),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _finance.walletName(
                                        entry.key == -1 ? null : entry.key,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    Money.format(entry.value),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          'Transfer antar-dompet tidak dihitung sebagai pemasukan atau pengeluaran.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      );
    },
  );
}

class _ReportStat extends StatelessWidget {
  const _ReportStat({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 7),
        Text(
          Money.compact(value),
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
            fontSize: 17,
          ),
        ),
      ],
    ),
  );
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onOpenSettings});
  final VoidCallback onOpenSettings;

  Future<void> _editProfile(BuildContext context) async {
    final name = TextEditingController(
      text: _finance.profile?['name']?.toString() ?? '',
    );
    final age = TextEditingController(
      text: _finance.profile?['age']?.toString() ?? '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit data diri'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: age,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Umur'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final years = int.tryParse(age.text) ?? 0;
      if (name.text.trim().isEmpty || years < 1 || years > 120) {
        _snack(context, 'Nama dan umur harus valid.');
      } else {
        await _finance.updateProfile(name.text, years);
      }
    }
    name.dispose();
    age.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) => PagePadding(
      child: ListView(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Profil',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Settings',
                onPressed: onOpenSettings,
                icon: const Icon(Icons.settings_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GlassSurface(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    _finance.userName.isEmpty
                        ? 'K'
                        : _finance.userName.substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _finance.userName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Umur ${_finance.profile?['age'] ?? '-'} tahun',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _editProfile(context),
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeading('Keuangan'),
          const SizedBox(height: 9),
          _ProfileAction(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Kelola dompet',
            subtitle: '${_finance.wallets.length} dompet',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const WalletsScreen())),
          ),
          _ProfileAction(
            icon: Icons.pie_chart_outline,
            title: 'Anggaran',
            subtitle: 'Atur batas pengeluaran bulanan',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const BudgetsScreen())),
          ),
          _ProfileAction(
            icon: Icons.flag_outlined,
            title: 'Target tabungan',
            subtitle: 'Pantau tujuan menabung',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const GoalsScreen())),
          ),
          _ProfileAction(
            icon: Icons.category_outlined,
            title: 'Kategori transaksi',
            subtitle: 'Tambah kategori pemasukan/pengeluaran',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
          ),
          const SizedBox(height: 18),
          const SectionHeading('Tentang aplikasi'),
          const SizedBox(height: 9),
          GlassSurface(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/kosku_logo.png',
                  width: 46,
                  height: 46,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KosKu Finance',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'Versi 1.1.0 • Offline-first',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GlassSurface(
      padding: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        trailing: const Icon(Icons.chevron_right),
      ),
    ),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  static const _secureStorage = FlutterSecureStorage();
  int _backupCount = 0;
  DateTime? _lastBackup;
  bool _busy = false;
  bool _notificationsAllowed = false;
  bool _exactAlarmsAllowed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBackupInfo();
    _loadNotificationStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadNotificationStatus(refreshSchedules: true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _loadNotificationStatus({bool refreshSchedules = false}) async {
    try {
      await NotificationService.instance.initialize();
      final notifications = await NotificationService.instance
          .notificationsAllowed();
      final exact = await NotificationService.instance
          .canScheduleExactNotifications();
      if (mounted) {
        setState(() {
          _notificationsAllowed = notifications;
          _exactAlarmsAllowed = exact;
        });
      }
      if (notifications && refreshSchedules) {
        // Refresh pending reminders after the user returns from Android's
        // notification or exact-alarm settings screen.
        await NotificationService.instance.syncSchedules(goals: _finance.goals);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _notificationsAllowed = false;
          _exactAlarmsAllowed = false;
        });
      }
    }
  }

  Future<void> _setReminder(String reminder, bool enabled) async {
    if (enabled && !_notificationsAllowed) {
      final allowed = await NotificationService.instance
          .requestNotificationPermission();
      if (!allowed) {
        if (mounted) {
          _snack(
            context,
            'Izin notifikasi belum diberikan. Aktifkan izin KosKu Finance di pengaturan Android.',
          );
        }
        await _loadNotificationStatus();
        return;
      }
    }

    await AppSettings.instance.setReminderEnabled(reminder, enabled);
    try {
      await NotificationService.instance.syncSchedules(goals: _finance.goals);
    } catch (error) {
      if (mounted) {
        _snack(context, 'Jadwal pengingat belum dapat diperbarui: $error');
      }
    }
    await _loadNotificationStatus();
    if (enabled && !_exactAlarmsAllowed && mounted) {
      _snack(
        context,
        'Pengingat aktif. Android mungkin menampilkan notifikasi sedikit terlambat karena izin jadwal tepat waktu belum aktif.',
      );
    }
  }

  Future<void> _openNotificationSettings() async {
    try {
      await NotificationService.instance.openNotificationSettings();
    } catch (error) {
      if (mounted) {
        _snack(context, 'Tidak dapat membuka pengaturan notifikasi: $error');
      }
    }
  }

  Future<void> _requestExactAlarmAccess() async {
    final allowed = await NotificationService.instance
        .requestExactAlarmPermission();
    await _loadNotificationStatus();
    if (mounted) {
      _snack(
        context,
        allowed
            ? 'Izin jadwal tepat waktu berhasil diaktifkan.'
            : 'Izin jadwal tepat waktu belum diberikan. Pengingat tetap memakai jadwal perkiraan.',
      );
    }
    try {
      await NotificationService.instance.syncSchedules(goals: _finance.goals);
    } catch (_) {}
  }

  Future<void> _changeSavingsReminderGoal(int? goalId) async {
    await AppSettings.instance.setSavingsReminderGoalId(goalId);
    try {
      await NotificationService.instance.syncSchedules(goals: _finance.goals);
    } catch (error) {
      if (mounted) {
        _snack(context, 'Gagal memperbarui target pengingat: $error');
      }
    }
  }

  Future<void> _loadBackupInfo() async {
    try {
      final count = await BackupService.instance.localBackupCount();
      final latest = await BackupService.instance.latestLocalBackup();
      if (mounted) {
        setState(() {
          _backupCount = count;
          _lastBackup = latest;
        });
      }
    } catch (_) {}
  }

  Future<void> _setPin() async {
    final first = TextEditingController();
    final second = TextEditingController();
    final valid = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Atur PIN aplikasi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: first,
              obscureText: true,
              maxLength: 6,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'PIN baru (4–6 digit)',
              ),
            ),
            const SizedBox(height: 9),
            TextField(
              controller: second,
              obscureText: true,
              maxLength: 6,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Ulangi PIN'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan PIN'),
          ),
        ],
      ),
    );
    if (valid == true) {
      if (first.text.length < 4 ||
          first.text.length > 6 ||
          first.text != second.text) {
        if (mounted) {
          _snack(context, 'PIN harus 4–6 digit dan kedua input harus sama.');
        }
      } else {
        final hash = sha256.convert(utf8.encode(first.text)).toString();
        await _secureStorage.write(key: 'kosku_pin_hash', value: hash);
        await AppSettings.instance.setAppLockEnabled(true);
        if (mounted) _snack(context, 'PIN aplikasi berhasil diatur.');
      }
    }
    first.dispose();
    second.dispose();
    if (mounted) setState(() {});
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final supported = await LocalAuthentication().isDeviceSupported();
      if (!supported) {
        if (mounted) {
          _snack(context, 'Perangkat tidak mendukung autentikasi biometrik.');
        }
        return;
      }
      final hasPin = await _secureStorage.read(key: 'kosku_pin_hash') != null;
      if (!hasPin) {
        await _setPin();
        if (await _secureStorage.read(key: 'kosku_pin_hash') == null) return;
      }
    }
    await AppSettings.instance.setBiometricEnabled(value);
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    try {
      await BackupService.instance.shareManualBackup();
      await _loadBackupInfo();
      if (mounted) {
        _snack(
          context,
          'Berkas backup siap dibagikan. Simpan ke Files atau Drive agar aman dari uninstall.',
        );
      }
    } catch (error) {
      if (mounted) _snack(context, 'Gagal membuat backup: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetAllGlass() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset pengaturan Liquid Glass?'),
        content: const Text(
          'Semua nilai kustom Button Glass dan Surface Glass akan dikembalikan ke pengaturan awal. Status aktif/nonaktif tidak berubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await AppSettings.instance.resetAllGlass();
      if (mounted) _snack(context, 'Pengaturan Liquid Glass berhasil direset.');
    }
  }

  Future<void> _chooseBackupFolder() async {
    setState(() => _busy = true);
    try {
      final uri = await BackupService.instance.selectBackupFolder();
      if (uri != null && mounted) {
        await BackupService.instance.createAutomaticBackup();
        await _loadBackupInfo();
        _snack(
          context,
          'Folder backup otomatis berhasil dipilih dan salinan pertama dibuat.',
        );
      }
    } catch (error) {
      if (mounted) _snack(context, 'Tidak dapat memilih folder: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pulihkan backup?'),
        content: const Text(
          'Data saat ini akan diganti dengan isi backup. KosKu akan membuat safety backup otomatis sebelum pemulihan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Pilih berkas'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _busy = true);
    try {
      final message = await BackupService.instance.restoreFromPicker();
      await _finance.refresh();
      await NotificationService.instance.syncSchedules(goals: _finance.goals);
      await _loadBackupInfo();
      if (mounted) _snack(context, message);
    } catch (error) {
      if (mounted) _snack(context, 'Pemulihan gagal: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _sliderRow(
    String title,
    String detail,
    double value,
    double min,
    double max,
    ValueChanged<double> onChanged, {
    String suffix = '',
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '${value.round()}$suffix',
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          Text(
            detail,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10.5,
            ),
          ),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: ((max - min) * 10).round().clamp(1, 100).toInt(),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _glassSection(String title, String group) {
    final settings = AppSettings.instance;
    final button = group == 'button';
    final enabled = button
        ? settings.buttonGlassEnabled
        : settings.surfaceGlassEnabled;
    final blur = button ? settings.buttonBlur : settings.surfaceBlur;
    final transparency = button
        ? settings.buttonTransparency
        : settings.surfaceTransparency;
    final reflection = button
        ? settings.buttonReflection
        : settings.surfaceReflection;
    final border = button ? settings.buttonBorder : settings.surfaceBorder;
    final distortion = button
        ? settings.buttonDistortion
        : settings.surfaceDistortion;
    return GlassSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              LiquidGlassSwitch(
                value: enabled,
                onChanged: (v) => settings.setGlassEnabled(group, v),
              ),
            ],
          ),
          Text(
            button
                ? 'Tombol, quick action, dan kontrol interaktif.'
                : 'Kartu saldo, panel, form, dialog, kalender, dan navigasi.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (enabled) ...[
            _sliderRow(
              'Blur',
              'Intensitas pemburaman latar.',
              blur,
              0,
              30,
              (v) => settings.updateGlass(group, 'blur', v),
            ),
            _sliderRow(
              'Transparansi',
              'Pengaruh transparansi material.',
              transparency * 100,
              0,
              60,
              (v) => settings.updateGlass(group, 'transparency', v / 100),
              suffix: '%',
            ),
            _sliderRow(
              'Refleksi',
              'Kekuatan pantulan cahaya.',
              reflection * 100,
              0,
              100,
              (v) => settings.updateGlass(group, 'reflection', v / 100),
              suffix: '%',
            ),
            _sliderRow(
              'Border brightness',
              'Kecerahan garis tepi kaca.',
              border * 100,
              0,
              100,
              (v) => settings.updateGlass(group, 'border', v / 100),
              suffix: '%',
            ),
            _sliderRow(
              'Distorsi / refraksi',
              'Kekuatan garis bias dan efek kaca bergelombang.',
              distortion * 100,
              0,
              100,
              (v) => settings.updateGlass(group, 'distortion', v / 100),
              suffix: '%',
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => settings.resetGlass(group),
              icon: const Icon(Icons.restart_alt, size: 17),
              label: const Text('Reset pengaturan'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppSettings.instance,
    builder: (context, _) {
      final settings = AppSettings.instance;
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Settings',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 5, 18, 28),
          children: [
            const SectionHeading('Tampilan'),
            const SizedBox(height: 9),
            GlassSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tema aplikasi',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('Sistem'),
                        icon: Icon(Icons.brightness_auto_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Terang'),
                        icon: Icon(Icons.light_mode_outlined),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Gelap'),
                        icon: Icon(Icons.dark_mode_outlined),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (v) => settings.setThemeMode(v.first),
                  ),
                  const SizedBox(height: 8),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Animasi aktif'),
                    subtitle: const Text(
                      'Aktifkan animasi transisi halaman dan elemen.',
                    ),
                    value: settings.animationsEnabled,
                    onChanged: settings.setAnimationsEnabled,
                  ),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Kurangi gerakan'),
                    subtitle: const Text(
                      'Mengurangi efek gerak untuk kenyamanan.',
                    ),
                    value: settings.reduceMotion,
                    onChanged: settings.setReduceMotion,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeading('Pengingat otomatis'),
            const SizedBox(height: 9),
            GlassSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Notifikasi KosKu',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                      Icon(
                        _notificationsAllowed
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        color: _notificationsAllowed
                            ? incomeGreen
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _notificationsAllowed
                        ? 'Izin notifikasi Android sudah aktif.'
                        : 'Aktifkan salah satu pengingat untuk meminta izin notifikasi Android.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (!_notificationsAllowed)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _openNotificationSettings,
                        icon: const Icon(Icons.settings_outlined, size: 17),
                        label: const Text('Buka pengaturan notifikasi Android'),
                      ),
                    ),
                  const SizedBox(height: 8),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sapaan pagi'),
                    subtitle: const Text('Setiap hari pukul 06.00'),
                    value: settings.morningReminderEnabled,
                    onChanged: (value) => _setReminder('morning', value),
                  ),
                  const Divider(height: 1),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pengingat pengeluaran'),
                    subtitle: const Text('Setiap hari pukul 16.00'),
                    value: settings.expenseReminderEnabled,
                    onChanged: (value) => _setReminder('expense', value),
                  ),
                  const Divider(height: 1),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pengingat menabung'),
                    subtitle: const Text(
                      'Setiap 2 hari, satu kali secara acak antara 06.00–18.00',
                    ),
                    value: settings.savingsReminderEnabled,
                    onChanged: (value) => _setReminder('savings', value),
                  ),
                  if (settings.savingsReminderEnabled) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Target tabungan untuk pengingat',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Builder(
                      builder: (context) {
                        final activeGoals = _finance.goals.where((goal) {
                          final target =
                              (goal['target_amount'] as num?)?.toInt() ?? 0;
                          final saved =
                              (goal['saved_amount'] as num?)?.toInt() ?? 0;
                          return target > 0 && saved < target;
                        }).toList();
                        final selectedId =
                            activeGoals.any(
                              (goal) =>
                                  (goal['id'] as num).toInt() ==
                                  settings.savingsReminderGoalId,
                            )
                            ? settings.savingsReminderGoalId!
                            : -1;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DropdownButton<int>(
                              isExpanded: true,
                              value: selectedId,
                              items: <DropdownMenuItem<int>>[
                                const DropdownMenuItem<int>(
                                  value: -1,
                                  child: Text('Otomatis pilih target aktif'),
                                ),
                                ...activeGoals.map(
                                  (goal) => DropdownMenuItem<int>(
                                    value: (goal['id'] as num).toInt(),
                                    child: Text(
                                      goal['name'].toString(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: activeGoals.isEmpty
                                  ? null
                                  : (id) => _changeSavingsReminderGoal(
                                      id == -1 ? null : id,
                                    ),
                            ),
                            Text(
                              activeGoals.isEmpty
                                  ? 'Buat target tabungan yang belum tercapai agar pengingat ini bisa digunakan.'
                                  : 'Nama target terpilih akan dimasukkan otomatis ke pesan notifikasi.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.alarm_on_outlined),
                    title: const Text('Jadwal tepat waktu'),
                    subtitle: Text(
                      _exactAlarmsAllowed
                          ? 'Izin alarm tepat waktu aktif.'
                          : 'Belum aktif. Android dapat menunda pengingat saat mode hemat daya.',
                    ),
                    trailing: _exactAlarmsAllowed
                        ? const Icon(Icons.check_circle, color: incomeGreen)
                        : TextButton(
                            onPressed: _requestExactAlarmAccess,
                            child: const Text('Atur'),
                          ),
                  ),
                  Text(
                    'Izin alarm tepat waktu bersifat opsional. Tanpanya, pengingat tetap dijadwalkan dengan waktu perkiraan. Jangan ganggu dan pembatasan baterai perangkat juga dapat memengaruhi waktu tampil.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeading('Kecepatan navigasi'),
            const SizedBox(height: 9),
            GlassSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sliderRow(
                    'Page transition speed',
                    'Durasi perpindahan konten halaman dan snap setelah swipe.',
                    settings.pageTransitionMs.toDouble(),
                    100,
                    900,
                    (v) => settings.setPageTransitionMs(v.round()),
                    suffix: ' ms',
                  ),
                  _sliderRow(
                    'Indicator tap speed',
                    'Durasi kapsul indikator ketika menu navigasi ditekan langsung.',
                    settings.indicatorTapMs.toDouble(),
                    100,
                    900,
                    (v) => settings.setIndicatorTapMs(v.round()),
                    suffix: ' ms',
                  ),
                  const Text(
                    'Saat swipe, kapsul indikator mengikuti gerakan jari. Pengaturan indikator ini khusus animasi saat menu ditekan.',
                    style: TextStyle(fontSize: 10.5, color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeading('Button Glass'),
            const SizedBox(height: 9),
            _glassSection('Kustomisasi Button Glass', 'button'),
            const SizedBox(height: 12),
            const SectionHeading('Surface Glass'),
            const SizedBox(height: 9),
            _glassSection('Kustomisasi Surface Glass', 'surface'),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _resetAllGlass,
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset semua pengaturan Liquid Glass'),
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeading('Privasi dan keamanan'),
            const SizedBox(height: 9),
            GlassSurface(
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kunci aplikasi dengan PIN',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              'PIN disimpan di secure storage perangkat.',
                              style: TextStyle(fontSize: 10.5, color: muted),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _setPin,
                        child: const Text('Atur PIN'),
                      ),
                    ],
                  ),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Aktifkan kunci aplikasi'),
                    subtitle: const Text('Minta PIN saat aplikasi dibuka.'),
                    value: settings.appLockEnabled,
                    onChanged: (v) async {
                      if (v) {
                        final hasPin =
                            await _secureStorage.read(key: 'kosku_pin_hash') !=
                            null;
                        if (!hasPin) {
                          await _setPin();
                          return;
                        }
                      } else {
                        await settings.setBiometricEnabled(false);
                      }
                      await settings.setAppLockEnabled(v);
                    },
                  ),
                  GlassSwitchTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Buka dengan biometrik'),
                    subtitle: const Text(
                      'Gunakan sidik jari/wajah jika didukung perangkat.',
                    ),
                    value: settings.biometricEnabled,
                    onChanged: settings.appLockEnabled
                        ? _toggleBiometric
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const SectionHeading('Backup dan pemulihan'),
            const SizedBox(height: 9),
            GlassSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.backup_outlined),
                      const SizedBox(width: 9),
                      const Expanded(
                        child: Text(
                          'Backup otomatis lokal',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '$_backupCount file',
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _lastBackup == null
                        ? 'Belum ada backup lokal.'
                        : 'Backup terakhir: ${DateFormat('d MMM yyyy, HH:mm').format(_lastBackup!)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Backup lokal berjalan setelah perubahan penting dan saat aplikasi dibuka jika backup terakhir sudah lebih dari 24 jam. Pilih folder eksternal agar salinan otomatis tetap berada di folder pilihanmu.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    settings.backupTreeUri == null
                        ? 'Folder eksternal: belum dipilih'
                        : 'Folder eksternal: sudah terhubung',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (BackupService.instance.lastExternalBackupError != null)
                    Text(
                      'Backup eksternal terakhir gagal: ${BackupService.instance.lastExternalBackupError}',
                      style: const TextStyle(color: expenseRed, fontSize: 10.5),
                    ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _chooseBackupFolder,
                      icon: const Icon(Icons.folder_open_outlined),
                      label: const Text('Pilih folder backup otomatis'),
                    ),
                  ),
                  if (settings.backupTreeUri != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => settings.setBackupTreeUri(null),
                        child: const Text('Lepas folder'),
                      ),
                    ),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _backup,
                      icon: const Icon(Icons.ios_share),
                      label: Text(
                        _busy ? 'Memproses...' : 'Backup manual sekarang',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : _restore,
                      icon: const Icon(Icons.restore),
                      label: const Text('Pulihkan dari file backup'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Center(
              child: Text(
                'KosKu Finance • v1.1.0',
                style: TextStyle(color: muted, fontSize: 11),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});
  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  Future<void> _walletDialog({Map<String, dynamic>? wallet}) async {
    final name = TextEditingController(text: wallet?['name']?.toString() ?? '');
    final balance = TextEditingController(text: '0');
    String kind = wallet?['kind']?.toString() ?? 'digital';
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(wallet == null ? 'Tambah dompet' : 'Edit dompet'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama dompet'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: kind,
                decoration: const InputDecoration(labelText: 'Jenis dompet'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Tunai')),
                  DropdownMenuItem(value: 'digital', child: Text('Digital')),
                ],
                onChanged: (v) => setDialog(() => kind = v ?? 'digital'),
              ),
              if (wallet == null) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: balance,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Saldo awal (Rp)',
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                const Text(
                  'Saldo dompet dikelola melalui transaksi. Saldo yang sudah ada tidak diubah saat mengedit nama/jenis.',
                  style: TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (result == true) {
      if (name.text.trim().isEmpty) {
        if (mounted) _snack(context, 'Nama dompet wajib diisi.');
      } else {
        try {
          if (wallet == null) {
            await _finance.addWallet(
              name.text,
              kind,
              Money.parse(balance.text),
            );
          } else {
            await _finance.updateWallet(wallet['id'] as int, name.text, kind);
          }
        } catch (e) {
          if (mounted) _snack(context, 'Gagal menyimpan dompet: $e');
        }
      }
    }
    name.dispose();
    balance.dispose();
  }

  Future<void> _delete(Map<String, dynamic> wallet) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus dompet?'),
        content: const Text(
          'Dompet yang sudah dipakai transaksi tidak dapat dihapus agar riwayat dan saldo tetap konsisten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _finance.deleteWallet(wallet['id'] as int);
      } catch (e) {
        if (mounted) _snack(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text(
          'Kelola dompet',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _walletDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Dompet baru'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 5, 18, 100),
        children: [
          GlassSurface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total seluruh dompet',
                  style: TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  Money.format(_finance.totalBalance),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          const SectionHeading('Dompet yang dimiliki'),
          const SizedBox(height: 9),
          if (_finance.wallets.isEmpty)
            const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Belum ada dompet',
              subtitle: 'Tambahkan dompet tunai atau digital.',
            ),
          for (final wallet in _finance.wallets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    child: Icon(
                      wallet['kind'] == 'cash'
                          ? Icons.payments_outlined
                          : Icons.account_balance_wallet_outlined,
                    ),
                  ),
                  title: Text(
                    wallet['name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    wallet['kind'] == 'cash' ? 'Tunai' : 'Digital',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        Money.format(wallet['balance'] as num),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'edit') _walletDialog(wallet: wallet);
                          if (v == 'delete') _delete(wallet);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Hapus')),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});
  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  Future<void> _addBudget() async {
    final categories = _finance.categories
        .where((c) => c['type'] == 'expense')
        .toList();
    if (categories.isEmpty) {
      _snack(context, 'Tambahkan kategori pengeluaran terlebih dahulu.');
      return;
    }
    final amount = TextEditingController();
    int categoryId = categories.first['id'] as int;
    final now = DateTime.now();
    DateTime month = DateTime(now.year, now.month);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Buat anggaran'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Kategori'),
                items: categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c['id'] as int,
                        child: Text(c['name'].toString()),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setDialog(() => categoryId = v ?? categoryId),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Batas pengeluaran (Rp)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Text('Bulan'),
                  const Spacer(),
                  IconButton(
                    onPressed: () => setDialog(
                      () => month = DateTime(month.year, month.month - 1),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(DateFormat('MMM yyyy', 'id_ID').format(month)),
                  IconButton(
                    onPressed: () => setDialog(
                      () => month = DateTime(month.year, month.month + 1),
                    ),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      if (Money.parse(amount.text) <= 0) {
        if (mounted) _snack(context, 'Batas anggaran harus lebih dari nol.');
      } else {
        await _finance.saveBudget(
          categoryId,
          monthKey(month),
          Money.parse(amount.text),
        );
      }
    }
    amount.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) {
      final nowKey = monthKey(DateTime.now());
      final active = _finance.budgets
          .where((b) => b['month_key'] == nowKey)
          .toList();
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Anggaran',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addBudget,
          icon: const Icon(Icons.add),
          label: const Text('Buat anggaran'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 5, 18, 100),
          children: [
            Text(
              'Anggaran bulan ${DateFormat('MMMM yyyy', 'id_ID').format(DateTime.now())}',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (active.isEmpty)
              const EmptyState(
                icon: Icons.savings_outlined,
                title: 'Belum ada anggaran',
                subtitle:
                    'Buat batas pengeluaran per kategori untuk membantu mengatur uang.',
              ),
            for (final budget in active) ...[
              Builder(
                builder: (context) {
                  final categoryId = budget['category_id'] as int;
                  final spent = _finance
                      .monthTransactions(DateTime.now())
                      .where(
                        (t) =>
                            t['type'] == 'expense' &&
                            t['category_id'] == categoryId,
                      )
                      .fold<int>(0, (s, t) => s + (t['amount'] as num).toInt());
                  final limit = (budget['limit_amount'] as num).toInt();
                  final ratio = limit == 0 ? 0.0 : spent / limit;
                  final color = ratio >= 1
                      ? expenseRed
                      : ratio >= 0.8
                      ? Colors.orange
                      : incomeGreen;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: GlassSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _finance.categoryName(categoryId),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (v) async {
                                  if (v == 'delete') {
                                    await _finance.deleteBudget(
                                      budget['id'] as int,
                                    );
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Hapus anggaran'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  Money.format(spent),
                                  style: TextStyle(
                                    color: color,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Text(
                                'dari ${Money.format(limit)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: LinearProgressIndicator(
                              value: ratio.clamp(0, 1).toDouble(),
                              minHeight: 9,
                              color: color,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            ratio >= 1
                                ? 'Anggaran terlampaui.'
                                : ratio >= 0.8
                                ? 'Peringatan: sudah mencapai ${(ratio * 100).round()}%.'
                                : 'Terpakai ${(ratio * 100).round()}%.',
                            style: TextStyle(
                              color: color,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 13),
            Text(
              'Anggaran hanya memantau pengeluaran. Nilainya tidak mengubah saldo dompet.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});
  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  Future<void> _openEditor({Map<String, dynamic>? existing}) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _GoalEditorSheet(existing: existing),
    );
    if (result == null || !mounted) return;
    try {
      if (existing == null) {
        await _finance.addGoal(
          name: result['name'] as String,
          target: result['target'] as int,
          initialSaved: result['initialSaved'] as int,
          planAmount: result['planAmount'] as int,
          planPeriod: result['planPeriod'] as String,
          imageData: result['imageData'] as String?,
          dueDate: result['dueDate'] as DateTime?,
        );
      } else {
        await _finance.updateGoal(
          id: existing['id'] as int,
          name: result['name'] as String,
          target: result['target'] as int,
          planAmount: result['planAmount'] as int,
          planPeriod: result['planPeriod'] as String,
          imageData: result['imageData'] as String?,
          dueDate: result['dueDate'] as DateTime?,
        );
      }
      if (mounted) {
        _snack(
          context,
          existing == null
              ? 'Target berhasil dibuat.'
              : 'Target berhasil diperbarui.',
        );
      }
    } catch (error) {
      if (mounted) _snack(context, 'Gagal menyimpan target: $error');
    }
  }

  Future<void> _contribute(Map<String, dynamic> goal) async {
    final amount = TextEditingController();
    final note = TextEditingController();
    final target = (goal['target_amount'] as num).toInt();
    final saved = (goal['saved_amount'] as num).toInt();
    final remaining = (target - saved).clamp(0, target);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Tambah tabungan • ${goal['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Sisa target: ${Money.format(remaining)}',
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amount,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Nominal kontribusi (Rp)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      final value = Money.parse(amount.text);
      if (value <= 0 || value > remaining) {
        _snack(
          context,
          'Masukkan nominal antara Rp1 dan ${Money.format(remaining)}.',
        );
      } else {
        try {
          await _finance.contributeToGoal(
            goal['id'] as int,
            value,
            note: note.text,
          );
          if (mounted) _snack(context, 'Kontribusi berhasil dicatat.');
        } catch (error) {
          if (mounted) _snack(context, 'Kontribusi gagal: $error');
        }
      }
    }
    amount.dispose();
    note.dispose();
  }

  Future<void> _showHistory(Map<String, dynamic> goal) async {
    final items = await _finance.goalContributions(goal['id'] as int);
    if (!mounted) return;
    final historyHeight = (items.length * 76.0).clamp(80.0, 360.0).toDouble();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat tabungan',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              goal['name'].toString(),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(child: Text('Belum ada kontribusi.')),
              )
            else
              SizedBox(
                height: historyHeight,
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final date = DateTime.tryParse(
                      item['occurred_at'].toString(),
                    );
                    final noteText = item['note']?.toString() ?? '';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.savings_outlined),
                      ),
                      title: Text(
                        Money.format(item['amount'] as num),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        [
                          if (noteText.isNotEmpty) noteText,
                          if (date != null)
                            DateFormat(
                              'd MMM yyyy, HH:mm',
                              'id_ID',
                            ).format(date),
                        ].join(' • '),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteGoal(Map<String, dynamic> goal) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus target?'),
        content: Text(
          'Target "${goal['name']}" dan riwayat kontribusinya akan dihapus. Saldo dompet tidak berubah.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _finance.deleteGoal(goal['id'] as int);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text(
          'Target tabungan',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Target baru'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 5, 18, 110),
        children: [
          GlassSurface(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL SALDO DOMPET',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  Money.format(_finance.totalBalance),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: _GoalSummaryMetric(
                        label: 'Dialokasikan ke target',
                        value: Money.format(_finance.totalGoalSaved),
                        icon: Icons.savings_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _GoalSummaryMetric(
                        label: 'Total harga target',
                        value: Money.format(_finance.totalGoalTarget),
                        icon: Icons.flag_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeading(
            'Target yang sedang dikejar',
            trailing: Text(
              '${_finance.goals.length} target',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 10),
          if (_finance.goals.isEmpty)
            const EmptyState(
              icon: Icons.flag_outlined,
              title: 'Belum ada target',
              subtitle:
                  'Tambahkan barang yang ingin kamu beli, foto, harga, dan rencana menabungnya.',
            ),
          for (final goal in _finance.goals) ...[
            _GoalCard(
              goal: goal,
              onAdd: () => _contribute(goal),
              onEdit: () => _openEditor(existing: goal),
              onHistory: () => _showHistory(goal),
              onDelete: () => _deleteGoal(goal),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          GlassSurface(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Kontribusi di halaman ini adalah catatan alokasi tabungan. Total saldo tetap dihitung dari dompet tunai dan digital; kontribusi target tidak otomatis mengurangi saldo dompet atau dihitung sebagai transaksi.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _GoalSummaryMetric extends StatelessWidget {
  const _GoalSummaryMetric({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 17,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    ],
  );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({
    required this.goal,
    required this.onAdd,
    required this.onEdit,
    required this.onHistory,
    required this.onDelete,
  });
  final Map<String, dynamic> goal;
  final VoidCallback onAdd;
  final VoidCallback onEdit;
  final VoidCallback onHistory;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final target = (goal['target_amount'] as num).toInt();
    final saved = (goal['saved_amount'] as num).toInt();
    final planAmount = (goal['plan_amount'] as num?)?.toInt() ?? 0;
    final period = goal['plan_period']?.toString() ?? 'monthly';
    final manuallySetDate = DateTime.tryParse(
      goal['due_date']?.toString() ?? '',
    );
    final remaining = (target - saved).clamp(0, target);
    final ratio = target <= 0
        ? 0.0
        : (saved / target).clamp(0.0, 1.0).toDouble();
    final complete = remaining == 0;
    final estimate = estimateSavingsCompletionDate(
      targetAmount: target,
      savedAmount: saved,
      contributionAmount: planAmount,
      period: period,
    );
    final imageData = goal['image_data']?.toString();
    Widget photo;
    try {
      photo = imageData == null || imageData.isEmpty
          ? const _GoalPhotoPlaceholder()
          : Image.memory(
              base64Decode(imageData),
              fit: BoxFit.cover,
              width: double.infinity,
              height: 170,
            );
    } catch (_) {
      photo = const _GoalPhotoPlaceholder();
    }
    final periodLabel = switch (period) {
      'daily' => 'hari',
      'weekly' => 'minggu',
      _ => 'bulan',
    };
    final periodCount = planAmount > 0 ? (remaining / planAmount).ceil() : 0;
    final estimateText = complete
        ? 'Target sudah tercapai!'
        : estimate == null
        ? 'Atur rencana menabung untuk melihat estimasi.'
        : 'Sekitar $periodCount $periodLabel lagi • ${DateFormat('d MMM yyyy', 'id_ID').format(estimate)}';

    return GlassSurface(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: SizedBox(width: double.infinity, height: 170, child: photo),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal['name'].toString(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Harga barang ${Money.format(target)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (complete)
                const Padding(
                  padding: EdgeInsets.only(top: 3),
                  child: Icon(Icons.check_circle, color: incomeGreen),
                )
              else
                const SizedBox.shrink(),
              PopupMenuButton<String>(
                tooltip: 'Opsi target',
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'history') onHistory();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit target'),
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'history',
                    child: ListTile(
                      leading: Icon(Icons.history),
                      title: Text('Riwayat tabungan'),
                      dense: true,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline),
                      title: Text('Hapus target'),
                      dense: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Terkumpul', style: Theme.of(context).textTheme.bodySmall),
              Text(
                '${(ratio * 100).round()}%',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 9,
              color: complete
                  ? incomeGreen
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  Money.format(saved),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                'dari ${Money.format(target)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Icon(
                complete
                    ? Icons.celebration_outlined
                    : Icons.account_balance_wallet_outlined,
                size: 17,
                color: complete
                    ? incomeGreen
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  complete
                      ? 'Sudah cukup untuk membeli barang ini.'
                      : 'Masih kurang ${Money.format(remaining)}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Theme.of(
                context,
              ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.56),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.event_available_outlined, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimasi target tercapai',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        estimateText,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (planAmount > 0) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Berdasarkan rencana ${Money.format(planAmount)} per $periodLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                      if (manuallySetDate != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Tanggal target pilihan: ${DateFormat('d MMM yyyy', 'id_ID').format(manuallySetDate)}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onHistory,
                  icon: const Icon(Icons.history, size: 17),
                  label: const Text('Riwayat'),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton.icon(
                  onPressed: complete ? null : onAdd,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalPhotoPlaceholder extends StatelessWidget {
  const _GoalPhotoPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    alignment: Alignment.center,
    child: Icon(
      Icons.add_photo_alternate_outlined,
      size: 42,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class _GoalEditorSheet extends StatefulWidget {
  const _GoalEditorSheet({this.existing});
  final Map<String, dynamic>? existing;

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  late final TextEditingController _name;
  late final TextEditingController _target;
  late final TextEditingController _initialSaved;
  late final TextEditingController _planAmount;
  String _period = 'monthly';
  String? _imageData;
  DateTime? _dueDate;

  @override
  void initState() {
    super.initState();
    final goal = widget.existing;
    _name = TextEditingController(text: goal?['name']?.toString() ?? '');
    _target = TextEditingController(
      text: goal == null
          ? ''
          : (goal['target_amount'] as num).toInt().toString(),
    );
    _initialSaved = TextEditingController();
    _planAmount = TextEditingController(
      text: goal == null
          ? ''
          : ((goal['plan_amount'] as num?)?.toInt() ?? 0).toString(),
    );
    _period = goal?['plan_period']?.toString() ?? 'monthly';
    _imageData = goal?['image_data']?.toString();
    _dueDate = DateTime.tryParse(goal?['due_date']?.toString() ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _initialSaved.dispose();
    _planAmount.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil foto'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 78,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > 1800 * 1024) {
        if (mounted) {
          _snack(context, 'Foto terlalu besar. Pilih gambar yang lebih kecil.');
        }
        return;
      }
      if (mounted) setState(() => _imageData = base64Encode(bytes));
    } catch (error) {
      if (mounted) _snack(context, 'Tidak bisa mengambil foto: $error');
    }
  }

  DateTime? get _previewDate => estimateSavingsCompletionDate(
    targetAmount: Money.parse(_target.text),
    savedAmount: widget.existing == null
        ? Money.parse(_initialSaved.text)
        : (widget.existing!['saved_amount'] as num).toInt(),
    contributionAmount: Money.parse(_planAmount.text),
    period: _period,
  );

  void _save() {
    final name = _name.text.trim();
    final target = Money.parse(_target.text);
    final initialSaved = Money.parse(_initialSaved.text);
    final planAmount = Money.parse(_planAmount.text);
    if (name.isEmpty ||
        target <= 0 ||
        planAmount <= 0 ||
        (widget.existing == null && initialSaved > target)) {
      _snack(
        context,
        widget.existing == null && initialSaved > target
            ? 'Saldo awal tidak boleh melebihi harga target.'
            : 'Lengkapi nama, harga barang, dan rencana menabung dengan benar.',
      );
      return;
    }
    Navigator.pop(context, {
      'name': name,
      'target': target,
      'initialSaved': initialSaved,
      'planAmount': planAmount,
      'planPeriod': _period,
      'imageData': _imageData,
      'dueDate': _dueDate,
    });
  }

  @override
  Widget build(BuildContext context) {
    final preview = _previewDate;
    final currentSaved = widget.existing == null
        ? Money.parse(_initialSaved.text)
        : (widget.existing!['saved_amount'] as num).toInt();
    final remaining = (Money.parse(_target.text) - currentSaved).clamp(
      0,
      1 << 62,
    );
    final periodText = switch (_period) {
      'daily' => 'per hari',
      'weekly' => 'per minggu',
      _ => 'per bulan',
    };
    Widget selectedPhoto;
    try {
      selectedPhoto = _imageData == null || _imageData!.isEmpty
          ? const _GoalPhotoPlaceholder()
          : Image.memory(base64Decode(_imageData!), fit: BoxFit.cover);
    } catch (_) {
      selectedPhoto = const _GoalPhotoPlaceholder();
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null
                  ? 'Buat target tabungan'
                  : 'Edit target tabungan',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              'Rencanakan barang yang ingin kamu beli dan lihat perkiraan waktu mencapainya.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickImage,
              borderRadius: BorderRadius.circular(18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 155,
                  width: double.infinity,
                  child: _imageData == null || _imageData!.isEmpty
                      ? Container(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerHighest,
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 35,
                              ),
                              SizedBox(height: 7),
                              Text('Tambahkan foto barang'),
                              Text(
                                'Galeri atau kamera',
                                style: TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        )
                      : selectedPhoto,
                ),
              ),
            ),
            if (_imageData != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() => _imageData = null),
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Hapus foto'),
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama barang',
                hintText: 'Contoh: HP impian',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _target,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Harga barang (Rp)',
                hintText: 'Contoh: 4500000',
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.existing == null) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _initialSaved,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Sudah terkumpul (opsional)',
                  hintText: '0',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
            const SizedBox(height: 17),
            Text(
              'Rencana menabung',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            TextField(
              controller: _planAmount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Nominal tabungan (Rp)',
                hintText: 'Contoh: 500000',
                helperText:
                    'Jumlah yang kamu rencanakan untuk disisihkan $periodText',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 7,
              children: [
                ChoiceChip(
                  label: const Text('Harian'),
                  selected: _period == 'daily',
                  onSelected: (_) => setState(() => _period = 'daily'),
                ),
                ChoiceChip(
                  label: const Text('Mingguan'),
                  selected: _period == 'weekly',
                  onSelected: (_) => setState(() => _period = 'weekly'),
                ),
                ChoiceChip(
                  label: const Text('Bulanan'),
                  selected: _period == 'monthly',
                  onSelected: (_) => setState(() => _period = 'monthly'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final selected = await showDatePicker(
                  context: context,
                  initialDate:
                      _dueDate != null && _dueDate!.isAfter(DateTime.now())
                      ? _dueDate!
                      : DateTime.now().add(const Duration(days: 90)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                );
                if (!mounted) return;
                if (selected != null) setState(() => _dueDate = selected);
              },
              icon: const Icon(Icons.event_outlined),
              label: Text(
                _dueDate == null
                    ? 'Tanggal target opsional'
                    : 'Target: ${DateFormat('d MMM yyyy', 'id_ID').format(_dueDate!)}',
              ),
            ),
            if (_dueDate != null)
              TextButton(
                onPressed: () => setState(() => _dueDate = null),
                child: const Text('Hapus tanggal target'),
              ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Perkiraan otomatis',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    preview == null
                        ? 'Isi harga barang dan rencana menabung untuk melihat estimasi.'
                        : remaining == 0
                        ? 'Target sudah tercapai.'
                        : DateFormat('d MMMM yyyy', 'id_ID').format(preview),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (remaining > 0)
                    Text(
                      'Sisa ${Money.format(remaining)} • ${Money.format(Money.parse(_planAmount.text))} $periodText',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 17),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: Text(
                  widget.existing == null
                      ? 'Simpan target'
                      : 'Simpan perubahan',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  Future<void> _add() async {
    final name = TextEditingController();
    String type = 'expense';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Tambah kategori'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Nama kategori'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: 'Jenis'),
                items: const [
                  DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
                  DropdownMenuItem(
                    value: 'expense',
                    child: Text('Pengeluaran'),
                  ),
                ],
                onChanged: (v) => setDialog(() => type = v ?? type),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await _finance.addCategory(name.text, type);
    }
    name.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _finance,
    builder: (context, _) => Scaffold(
      appBar: AppBar(
        title: const Text(
          'Kategori transaksi',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Kategori baru'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 5, 18, 100),
        children: [
          const SectionHeading('Pemasukan'),
          const SizedBox(height: 8),
          for (final c in _finance.categories.where(
            (c) => c['type'] == 'income',
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GlassSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.south_west, color: incomeGreen),
                  title: Text(
                    c['name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: c['is_default'] == 1
                      ? const Text(
                          'Default',
                          style: TextStyle(color: muted, fontSize: 10),
                        )
                      : const Icon(Icons.label_outline),
                ),
              ),
            ),
          const SizedBox(height: 14),
          const SectionHeading('Pengeluaran'),
          const SizedBox(height: 8),
          for (final c in _finance.categories.where(
            (c) => c['type'] == 'expense',
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GlassSurface(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.north_east, color: expenseRed),
                  title: Text(
                    c['name'].toString(),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: c['is_default'] == 1
                      ? const Text(
                          'Default',
                          style: TextStyle(color: muted, fontSize: 10),
                        )
                      : const Icon(Icons.label_outline),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
