import 'package:flutter/material.dart';

import 'screens/altimeter_screen.dart';
import 'screens/compass_screen.dart';
import 'screens/decibel_screen.dart';
import 'screens/level_screen.dart';
import 'services/sensor_bundle.dart';
import 'theme/theme.dart';
import 'widgets/sliding_navigation_bar.dart';
import 'widgets/tab_transition_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = ThemeController();
  await themeController.load();
  runApp(SensorApp(themeController: themeController));
}

class SensorApp extends StatefulWidget {
  const SensorApp({
    super.key,
    required this.themeController,
    this.sensors,
    this.initialTabIndex = 0,
  });

  final ThemeController themeController;
  final SensorBundle? sensors;
  final int initialTabIndex;

  @override
  State<SensorApp> createState() => _SensorAppState();
}

class _SensorAppState extends State<SensorApp> {
  late final SensorBundle _sensors;
  late final bool _ownsSensors;

  @override
  void initState() {
    super.initState();
    _ownsSensors = widget.sensors == null;
    _sensors = widget.sensors ?? SensorBundle();
  }

  @override
  void dispose() {
    if (_ownsSensors) {
      _sensors.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.themeController,
      builder: (context, _) {
        final mode = widget.themeController.themeMode;
        return MaterialApp(
          title: 'Sensör',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          themeAnimationDuration: AppMotion.themeTransition,
          themeAnimationCurve: AppMotion.curve,
          builder: (context, child) {
            final platformDark =
                MediaQuery.platformBrightnessOf(context) == Brightness.dark;
            final isDark = mode == ThemeMode.dark ||
                (mode == ThemeMode.system && platformDark);
            final targetTheme = isDark ? AppTheme.dark() : AppTheme.light();
            return AnimatedTheme(
              data: targetTheme,
              duration: AppMotion.resolve(context, AppMotion.themeTransition),
              curve: AppMotion.curve,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SensorHomeShell(
            themeController: widget.themeController,
            sensors: _sensors,
            initialTabIndex: widget.initialTabIndex,
          ),
        );
      },
    );
  }
}

class SensorHomeShell extends StatefulWidget {
  const SensorHomeShell({
    super.key,
    required this.themeController,
    required this.sensors,
    this.initialTabIndex = 0,
  });

  final ThemeController themeController;
  final SensorBundle sensors;
  final int initialTabIndex;

  @override
  State<SensorHomeShell> createState() => _SensorHomeShellState();
}

class _SensorHomeShellState extends State<SensorHomeShell> {
  late int _selectedIndex;

  static const List<NavTabItem> _tabs = <NavTabItem>[
    NavTabItem(
      label: 'Pusula',
      icon: Icons.explore_outlined,
      selectedIcon: Icons.explore_rounded,
    ),
    NavTabItem(
      label: 'Su terazisi',
      icon: Icons.adjust_outlined,
      selectedIcon: Icons.adjust_rounded,
    ),
    NavTabItem(
      label: 'Rakım',
      icon: Icons.terrain_outlined,
      selectedIcon: Icons.terrain_rounded,
    ),
    NavTabItem(
      label: 'Desibel',
      icon: Icons.graphic_eq_outlined,
      selectedIcon: Icons.graphic_eq_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, _tabs.length - 1);
  }

  void _onSelectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
    if (index == 2) {
      widget.sensors.altimeter.ensureInitialCalibration();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: AppSpacing.s8,
              height: AppSpacing.s8,
              decoration: BoxDecoration(
                color: colors.accentSoft,
                borderRadius: AppRadius.buttonBorder,
                border: Border.all(
                  color: colors.accent.withValues(alpha: 0.25),
                  width: AppSpacing.borderWidth,
                ),
              ),
              child: Icon(
                Icons.sensors_rounded,
                size: AppSpacing.iconMd,
                color: colors.accent,
              ),
            ),
            const SizedBox(width: AppSpacing.s2 + 2),
            const Text('Sensör'),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(AppSpacing.borderWidth),
          child: Divider(
            height: AppSpacing.borderWidth,
            thickness: AppSpacing.borderWidth,
            color: colors.border,
          ),
        ),
        actions: <Widget>[
          AnimatedBuilder(
            animation: widget.themeController,
            builder: (context, _) {
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.s2),
                child: IconButton(
                  key: const Key('theme_toggle_button'),
                  onPressed: widget.themeController.cycle,
                  tooltip: widget.themeController.tooltip,
                  icon: AnimatedSwitcher(
                    duration: AppMotion.resolve(context, AppMotion.fast),
                    child: Icon(
                      widget.themeController.icon,
                      key: ValueKey<ThemeMode>(
                        widget.themeController.themeMode,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: TabTransitionView(
        tabIndex: _selectedIndex,
        child: IndexedStack(
          index: _selectedIndex,
          children: <Widget>[
            CompassScreen(controller: widget.sensors.compass),
            LevelScreen(controller: widget.sensors.level),
            AltimeterScreen(controller: widget.sensors.altimeter),
            DecibelScreen(controller: widget.sensors.decibel),
          ],
        ),
      ),
      bottomNavigationBar: SlidingNavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onSelectTab,
        items: _tabs,
      ),
    );
  }
}
