import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'controllers/finance_controller.dart';
import 'data/backup_service.dart';
import 'data/notification_service.dart';
import 'core/app_settings.dart';
import 'core/money.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'ui/app_shell.dart';
import 'ui/components.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('id_ID');
  await AppSettings.instance.load();
  await FinanceController.instance.initialize();
  try {
    await NotificationService.instance.initialize();
    await NotificationService.instance.syncSchedules(
      goals: FinanceController.instance.goals,
    );
  } catch (_) {
    // A notification permission or exact-alarm setting may be unavailable.
    // The app should still open normally; the user can manage this in Settings.
  }
  try {
    await BackupService.instance.ensureDailyBackup();
  } catch (_) {}
  runApp(const KosKuApp());
}

class KosKuApp extends StatelessWidget {
  const KosKuApp({super.key});

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: dark ? const Color(0xFFBDBDBD) : const Color(0xFF171717),
      brightness: brightness,
      surface: dark ? const Color(0xFF151515) : const Color(0xFFF7F7F7),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF0D0D0D)
          : const Color(0xFFF5F5F5),
      appBarTheme: AppBarTheme(
        backgroundColor: dark
            ? const Color(0xFF0D0D0D)
            : const Color(0xFFF5F5F5),
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: scheme.primary, width: 1.3),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettings.instance,
      builder: (context, _) => MaterialApp(
        title: 'KosKu Finance',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: AppSettings.instance.themeMode,
        home: const SplashGate(),
      ),
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.25,
          end: 1.12,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.12,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 15,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 30),
    ]).animate(_controller);
    _opacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(
          begin: 0.0,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 18,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 60),
      TweenSequenceItem(
        tween: Tween(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 22,
      ),
    ]).animate(_controller);
    if (!AppSettings.instance.animationsEnabled ||
        AppSettings.instance.reduceMotion) {
      // Show the logo at its settled scale without motion for reduced-motion users.
      _controller.value = 0.78;
      Future<void>.delayed(
        const Duration(milliseconds: 350),
        _continueFromSplash,
      );
    } else {
      _controller.forward().then((_) => _continueFromSplash());
    }
  }

  void _continueFromSplash() {
    if (!mounted) return;
    final Widget destination = FinanceController.instance.onboardingComplete
        ? (AppSettings.instance.appLockEnabled
              ? const AppLockScreen()
              : const AppShell())
        : const OnboardingScreen();
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => destination));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: Center(
      child: FadeTransition(
        opacity: _opacity,
        child: ScaleTransition(
          scale: _scale,
          child: Image.asset(
            'assets/images/kosku_logo.png',
            width: 190,
            height: 190,
            fit: BoxFit.contain,
          ),
        ),
      ),
    ),
  );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _cash = TextEditingController(text: '0');
  final _digitalName = TextEditingController();
  final _digital = TextEditingController(text: '0');
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _cash.dispose();
    _digitalName.dispose();
    _digital.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await FinanceController.instance.completeOnboarding(
        name: _name.text,
        age: int.parse(_age.text),
        cashBalance: Money.parse(_cash.text),
        digitalWalletName: _digitalName.text,
        digitalBalance: Money.parse(_digital.text),
      );
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menyimpan data: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _positive(String? value, {bool allowZero = true}) {
    final parsed = Money.parse(value ?? '');
    if (value == null || value.trim().isEmpty) return 'Wajib diisi';
    if (parsed < 0 || (!allowZero && parsed == 0)) {
      return 'Masukkan angka yang valid';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 34, 22, 30),
          children: [
            Center(
              child: Image.asset(
                'assets/images/kosku_logo.png',
                height: 96,
                width: 96,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Selamat datang di KosKu',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 7),
            Text(
              'Kenalan dulu, lalu masukkan kondisi keuangan awalmu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeading('Data diri'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama kamu',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nama wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Umur',
                      prefixIcon: Icon(Icons.cake_outlined),
                    ),
                    validator: (v) {
                      final age = int.tryParse(v ?? '');
                      if (age == null || age < 1 || age > 120) {
                        return 'Masukkan umur yang valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 25),
                  const SectionHeading('Saldo awal'),
                  const SizedBox(height: 7),
                  Text(
                    'Saldo awal dicatat sebagai modal awal dompet, bukan pemasukan transaksi.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cash,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Saldo uang tunai (Rp)',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    validator: _positive,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _digitalName,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama dompet digital (opsional)',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _digital,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Saldo dompet digital awal (Rp)',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                    validator: _positive,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _finish,
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Simpan dan mulai'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 17),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Data tersimpan di perangkat ini dan dapat diedit lagi dari halaman Profil.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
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
}

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});
  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  static const _storage = FlutterSecureStorage();
  String _pin = '';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  Future<void> _tryBiometric() async {
    if (!AppSettings.instance.biometricEnabled || _busy) return;
    try {
      final auth = LocalAuthentication();
      if (!await auth.isDeviceSupported()) return;
      final ok = await auth.authenticate(localizedReason: 'Buka KosKu Finance');
      if (ok && mounted) _openApp();
    } catch (_) {
      // PIN remains available when biometric authentication is unavailable.
    }
  }

  void _openApp() {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const AppShell()));
  }

  void _addDigit(String digit) {
    if (_busy || _pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
  }

  void _removeDigit() {
    if (_busy || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _verify() async {
    if (_busy) return;
    if (_pin.length < 4 || _pin.length > 6) {
      setState(() => _error = 'PIN harus terdiri dari 4–6 angka.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await _storage.read(key: 'kosku_pin_hash');
      final entered = sha256.convert(utf8.encode(_pin)).toString();
      if (saved != null && saved == entered) {
        if (mounted) _openApp();
      } else if (mounted) {
        setState(() {
          _pin = '';
          _error = 'PIN belum cocok. Coba lagi.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _pin = '';
          _error = 'Tidak bisa memeriksa PIN: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final keyOrder = <Widget>[
      for (var digit = 1; digit <= 9; digit++)
        LiquidGlassKeypadButton(
          label: '$digit',
          enabled: !_busy && _pin.length < 6,
          onTap: () => _addDigit('$digit'),
        ),
      if (AppSettings.instance.biometricEnabled)
        LiquidGlassKeypadButton(
          icon: Icons.fingerprint,
          onTap: _tryBiometric,
          enabled: !_busy,
        )
      else
        const SizedBox.shrink(),
      LiquidGlassKeypadButton(
        label: '0',
        enabled: !_busy && _pin.length < 6,
        onTap: () => _addDigit('0'),
      ),
      LiquidGlassKeypadButton(
        icon: Icons.backspace_outlined,
        enabled: !_busy && _pin.isNotEmpty,
        onTap: _removeDigit,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset('assets/images/kosku_logo.png', width: 92),
                  const SizedBox(height: 18),
                  Text(
                    'KosKu terkunci',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Masukkan PIN untuk membuka aplikasi.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 25),
                  GlassSurface(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 25,
                      vertical: 15,
                    ),
                    radius: 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(6, (index) {
                        final filled = index < _pin.length;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 13,
                          height: 13,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: filled
                                ? (isDark ? Colors.white : Colors.black)
                                : Colors.transparent,
                            border: Border.all(
                              color: Theme.of(context).colorScheme.onSurface
                                  .withValues(alpha: filled ? 0.0 : 0.38),
                              width: 1.4,
                            ),
                            boxShadow: filled
                                ? [
                                    BoxShadow(
                                      color: (isDark ? Colors.white : Colors.black)
                                          .withValues(alpha: 0.18),
                                      blurRadius: 7,
                                    ),
                                  ]
                                : const [],
                          ),
                        );
                      }),
                    ),
                  ),
                  SizedBox(
                    height: 22,
                    child: Center(
                      child: _error == null
                          ? Text(
                              '${_pin.length}/6 angka',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            )
                          : Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: expenseRed,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 18,
                    childAspectRatio: 1,
                    children: keyOrder,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _busy ? null : _verify,
                      child: Text(_busy ? 'Memeriksa...' : 'Buka aplikasi'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gunakan 4–6 angka sesuai PIN yang sudah kamu atur.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
