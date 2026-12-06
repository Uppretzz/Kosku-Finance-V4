import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../core/app_settings.dart';
import 'screens.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with TickerProviderStateMixin {
  late final AnimationController _pageController;
  late final AnimationController _indicatorController;
  Animation<double>? _pageTween;
  Animation<double>? _indicatorTween;
  double _pagePosition = 0;
  double _indicatorPosition = 0;
  double _screenWidth = 1;
  bool _dragging = false;

  static const _tabs = <({IconData icon, String label})>[
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.receipt_long_rounded, label: 'Transaksi'),
    (icon: Icons.calendar_month_rounded, label: 'Kalender'),
    (icon: Icons.query_stats_rounded, label: 'Laporan'),
    (icon: Icons.person_rounded, label: 'Profil'),
  ];

  @override
  void initState() {
    super.initState();
    _pageController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 360),
        )..addListener(() {
          final animation = _pageTween;
          if (animation != null && mounted) {
            setState(() => _pagePosition = animation.value);
          }
        });
    _indicatorController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 240),
        )..addListener(() {
          final animation = _indicatorTween;
          if (animation != null && mounted) {
            setState(() => _indicatorPosition = animation.value);
          }
        });
  }

  void _animateTo(int index, {bool fromTap = false}) {
    final target = index.clamp(0, _tabs.length - 1).toDouble();
    _dragging = false;
    if (!AppSettings.instance.animationsEnabled ||
        AppSettings.instance.reduceMotion) {
      setState(() {
        _pagePosition = target;
        _indicatorPosition = target;
      });
      return;
    }
    _pageController.stop();
    _indicatorController.stop();
    _pageController.duration = Duration(
      milliseconds: AppSettings.instance.pageTransitionMs,
    );
    _indicatorController.duration = Duration(
      milliseconds: fromTap
          ? AppSettings.instance.indicatorTapMs
          : AppSettings.instance.pageTransitionMs,
    );
    _pageTween = Tween<double>(begin: _pagePosition, end: target).animate(
      CurvedAnimation(parent: _pageController, curve: Curves.easeInOutCubic),
    );
    _indicatorTween = Tween<double>(begin: _indicatorPosition, end: target)
        .animate(
          CurvedAnimation(
            parent: _indicatorController,
            curve: Curves.easeInOutCubic,
          ),
        );
    _pageController.forward(from: 0);
    _indicatorController.forward(from: 0);
  }

  void _onDragStart(DragStartDetails details) {
    _pageController.stop();
    _indicatorController.stop();
    _dragging = true;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (!_dragging || _screenWidth <= 0) return;
    final next = (_pagePosition - details.delta.dx / _screenWidth)
        .clamp(0.0, (_tabs.length - 1).toDouble())
        .toDouble();
    setState(() {
      _pagePosition = next;
      _indicatorPosition = next;
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_dragging) return;
    final velocity = details.primaryVelocity ?? 0;
    int target;
    if (velocity.abs() > 520) {
      target = (_pagePosition + (velocity < 0 ? 0.65 : -0.65)).round();
    } else {
      target = _pagePosition.round();
    }
    target = target.clamp(0, _tabs.length - 1).toInt();
    _animateTo(target);
  }

  void _openSettings() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _indicatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const HomeScreen(),
      const TransactionsScreen(),
      const CalendarScreen(),
      const ReportsScreen(),
      ProfileScreen(onOpenSettings: _openSettings),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            _screenWidth = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: _onDragUpdate,
              onHorizontalDragEnd: _onDragEnd,
              child: ClipRect(
                child: Stack(
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      Positioned.fill(
                        child: Transform.translate(
                          offset: Offset(
                            (i - _pagePosition) * constraints.maxWidth,
                            0,
                          ),
                          child: IgnorePointer(
                            ignoring: (i - _pagePosition).abs() > 0.48,
                            child: RepaintBoundary(child: pages[i]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: _FloatingNavigation(
        tabs: _tabs,
        indicatorPosition: _indicatorPosition,
        onTap: (index) => _animateTo(index, fromTap: true),
      ),
    );
  }
}

class _FloatingNavigation extends StatelessWidget {
  const _FloatingNavigation({
    required this.tabs,
    required this.indicatorPosition,
    required this.onTap,
  });
  final List<({IconData icon, String label})> tabs;
  final double indicatorPosition;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: AppSettings.instance,
      builder: (context, _) {
        final settings = AppSettings.instance;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / tabs.length;
              return ClipRRect(
                borderRadius: BorderRadius.circular(27),
                child: BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: settings.surfaceGlassEnabled
                        ? settings.surfaceBlur
                        : 0,
                    sigmaY: settings.surfaceGlassEnabled
                        ? settings.surfaceBlur
                        : 0,
                  ),
                  child: Container(
                    height: 76,
                    decoration: BoxDecoration(
                      color: (isDark ? const Color(0xFF292929) : Colors.white)
                          .withValues(
                            alpha: settings.surfaceGlassEnabled
                                ? (0.92 - settings.surfaceTransparency)
                                      .clamp(0.25, 0.98)
                                      .toDouble()
                                : 1,
                          ),
                      borderRadius: BorderRadius.circular(27),
                      border: Border.all(
                        color: (isDark ? Colors.white : Colors.black)
                            .withValues(
                              alpha: settings.surfaceGlassEnabled
                                  ? 0.03 + settings.surfaceBorder * 0.12
                                  : 0.06,
                            ),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.25 : 0.08,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: Duration.zero,
                          curve: Curves.linear,
                          left: indicatorPosition * itemWidth + 4,
                          top: 5,
                          width: itemWidth - 8,
                          height: 66,
                          child: _ActiveGlassPill(isDark: isDark),
                        ),
                        Row(
                          children: List.generate(tabs.length, (index) {
                            final active =
                                (indicatorPosition - index).abs() < 0.48;
                            return Expanded(
                              child: Semantics(
                                button: true,
                                selected: active,
                                label: tabs[index].label,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(22),
                                  onTap: () => onTap(index),
                                  child: SizedBox(
                                    height: 76,
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          tabs[index].icon,
                                          size: 22,
                                          color: active
                                              ? (isDark
                                                    ? Colors.white
                                                    : Colors.black)
                                              : (isDark
                                                    ? Colors.white70
                                                    : Colors.black54),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          tabs[index].label,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: active
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            color: active
                                                ? (isDark
                                                      ? Colors.white
                                                      : Colors.black)
                                                : (isDark
                                                      ? Colors.white70
                                                      : Colors.black54),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ActiveGlassPill extends StatelessWidget {
  const _ActiveGlassPill({required this.isDark});
  final bool isDark;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppSettings.instance,
    builder: (context, _) {
      final settings = AppSettings.instance;
      return ClipRRect(
        borderRadius: BorderRadius.circular(23),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: settings.surfaceGlassEnabled ? settings.surfaceBlur + 8 : 0,
            sigmaY: settings.surfaceGlassEnabled ? settings.surfaceBlur + 8 : 0,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha:
                    ((isDark ? 0.12 : 0.065) +
                            settings.surfaceTransparency * 0.22)
                        .clamp(0.02, 0.28)
                        .toDouble(),
              ),
              borderRadius: BorderRadius.circular(23),
              border: Border.all(
                color: (isDark ? Colors.white : Colors.black).withValues(
                  alpha: 0.11 + settings.surfaceReflection * 0.12,
                ),
              ),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.white.withValues(
                    alpha: settings.surfaceReflection * 0.22,
                  ),
                  Colors.white.withValues(alpha: 0.015),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
