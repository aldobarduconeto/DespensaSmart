import 'dart:async';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import 'services/app_settings_service.dart';
import 'services/platform_utils.dart';
import 'services/theme_service.dart';
import 'sync/lan_sync.dart';
import 'views/home_screen.dart';
import 'views/onboarding_screen.dart';
import 'services/expiry_notification_service.dart';
import 'services/pantry_background_service.dart';
import 'services/pantry_notification_plan.dart';
import 'views/shopping_list_screen.dart';
import 'views/recipe_inbox_screen.dart';
import 'views/widgets/desktop_window_controls.dart';

@pragma('vm:entry-point')
void callbackDispatcher() => pantryCallbackDispatcher();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (isDesktopPlatform) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1280, 760),
      minimumSize: Size(480, 520),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  final themeModeFuture = ThemeService.loadThemeMode();
  final accentColorFuture = ThemeService.loadAccentColor();
  final onboardingDoneFuture = ThemeService.isOnboardingCompleted();
  await AppSettingsService.instance.load();
  final themeMode = await themeModeFuture;
  final accentColor = await accentColorFuture;
  final onboardingDone = await onboardingDoneFuture;
  runApp(App(
    initialThemeMode: themeMode,
    initialAccentColor: accentColor,
    initialShowOnboarding: !onboardingDone,
  ));
  unawaited(LanSync.instance.initialize());
}

class App extends StatefulWidget {
  final ThemeMode initialThemeMode;
  final Color initialAccentColor;
  final bool initialShowOnboarding;
  const App({
    super.key,
    this.initialThemeMode = ThemeMode.system,
    this.initialAccentColor = ThemeService.defaultAccentColor,
    this.initialShowOnboarding = false,
  });

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _navigator = GlobalKey<NavigatorState>();
  late bool _showOnboarding = widget.initialShowOnboarding;
  late ThemeMode _themeMode = widget.initialThemeMode;
  late Color _accentColor = widget.initialAccentColor;

  @override
  void initState() {
    super.initState();
    ThemeService.accentColorNotifier.value = widget.initialAccentColor;
    ThemeService.accentColorNotifier.addListener(_onAccentColorChanged);
    PantryBackgroundService.instance.navigation.addListener(_openNotification);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => unawaited(_startNotifications()));
  }

  void _onAccentColorChanged() {
    if (mounted && _accentColor != ThemeService.accentColorNotifier.value) {
      setState(() {
        _accentColor = ThemeService.accentColorNotifier.value;
      });
    }
  }

  Future<void> _startNotifications() async {
    ExpiryNotificationService.instance.onOpenRecipes = () {
      PantryBackgroundService.instance.navigation.value = 'expiry_recipes';
    };
    await ExpiryNotificationService.instance.initialize();
    await PantryBackgroundService.instance.initialize();
  }

  void _openNotification() {
    final payload = PantryBackgroundService.instance.navigation.value;
    final navigator = _navigator.currentState;
    if (navigator == null || payload == null) return;
    if (payload == 'expiry_recipes') {
      navigator.popUntil((route) => route.isFirst);
    } else {
      navigator.push(MaterialPageRoute(
          builder: (_) => payload == stockNoticePayload
              ? const ShoppingListScreen()
              : const RecipeInboxScreen()));
    }
  }

  @override
  void dispose() {
    ThemeService.accentColorNotifier.removeListener(_onAccentColorChanged);
    PantryBackgroundService.instance.navigation
        .removeListener(_openNotification);
    super.dispose();
  }

  Future<void> _setThemeMode(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    await ThemeService.setThemeMode(mode);
  }

  Future<void> _setAccentColor(Color color) async {
    setState(() => _accentColor = color);
    await ThemeService.setAccentColor(color);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Despensa Smart',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeService.theme(Brightness.light, accentColor: _accentColor),
      darkTheme: ThemeService.theme(Brightness.dark, accentColor: _accentColor),
      builder: (context, child) {
        Widget content = child ?? const SizedBox.shrink();
        if (isDesktopPlatform) {
          content = Column(
            children: [
              const AdaptedTitleBar(),
              Expanded(child: content),
            ],
          );
        }
        if (isWindowsDesktop) {
          content = VirtualWindowFrameInit()(context, content);
        }
        return content;
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: _showOnboarding
            ? OnboardingScreen(
                key: const ValueKey('onboarding'),
                onFinish: () => setState(() => _showOnboarding = false),
              )
            : HomeScreen(
                key: const ValueKey('home'),
                themeMode: _themeMode,
                onThemeModeChanged: _setThemeMode,
                accentColor: _accentColor,
                onAccentColorChanged: _setAccentColor,
              ),
      ),
    );
  }
}
