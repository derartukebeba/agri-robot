import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/l10n/l10n_extensions.dart';
import 'core/l10n/locale_controller.dart';
import 'core/live/live_event.dart';
import 'core/providers.dart';
import 'core/storage/locale_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/responsive_web_shell.dart';
import 'features/alerts/alerts_controller.dart';
import 'features/alerts/alerts_screen.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/dashboard/add_device_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/dashboard/device_detail_screen.dart';
import 'features/help/help_center_screen.dart';
import 'features/robot/robot_control_screen.dart';
import 'features/settings/language_screen.dart';
import 'features/settings/notification_settings_screen.dart';
import 'features/settings/settings_screen.dart';


class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthStatus>(authControllerProvider, (_, __) => refreshNotifier.refresh());
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authStatus = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authStatus == AuthStatus.loading) {
        return location == '/splash' ? null : '/splash';
      }

      if (authStatus == AuthStatus.unauthenticated) {
        if (location == '/login' || location == '/register') return null;
        return '/login';
      }

      if (location == '/splash' || location == '/login' || location == '/register') {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      ShellRoute(
        builder: (_, state, child) => ResponsiveWebShell(
          currentPath: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
          GoRoute(path: '/devices/add', builder: (_, __) => const AddDeviceScreen()),
          GoRoute(
            path: '/device/:id',
            builder: (_, s) => DeviceDetailScreen(deviceId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: '/robot/:id',
            builder: (_, s) => RobotControlScreen(deviceId: s.pathParameters['id']!),
          ),
          GoRoute(path: '/alerts', builder: (_, __) => const AlertsScreen()),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
          GoRoute(
            path: '/settings/notifications',
            builder: (_, __) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: '/settings/language',
            builder: (_, __) => const LanguageScreen(),
          ),
          GoRoute(
            path: '/settings/help',
            builder: (_, __) => const HelpCenterScreen(),
          ),
        ],
      ),
    ],
  );
});

class AgriApp extends ConsumerStatefulWidget {
  const AgriApp({super.key});

  @override
  ConsumerState<AgriApp> createState() => _AgriAppState();
}

class _AgriAppState extends ConsumerState<AgriApp> with WidgetsBindingObserver {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final Set<int> _shownAlertIds = {};
  bool _inForeground = true;
  bool _permissionDialogOpen = false;
  String? _queuedNotificationRoute;
  StreamSubscription<String>? _tapSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      _setupPushListeners();
      _syncAuthState(ref.read(authControllerProvider));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tapSub?.cancel();
    super.dispose();
  }

  void _setupPushListeners() {
    final push = ref.read(pushServiceProvider);
    final initialRoute = push.consumePendingRoute();
    if (initialRoute != null) {
      _handleNotificationRoute(initialRoute);
    }
    _tapSub = push.tappedRoutes.listen(_handleNotificationRoute);
  }

  void _handleNotificationRoute(String route) {
    final authStatus = ref.read(authControllerProvider);
    if (authStatus == AuthStatus.authenticated) {
      _navigateToRoute(route);
    } else {
      _queuedNotificationRoute = route;
    }
  }

  void _navigateToRoute(String route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(routerProvider).push(route);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    _syncLiveSocket(ref.read(authControllerProvider));
  }

  Future<void> _syncAuthState(AuthStatus authStatus) async {
    _syncLiveSocket(authStatus);
    final push = ref.read(pushServiceProvider);
    await push.syncAfterAuth(authenticated: authStatus == AuthStatus.authenticated);

    if (authStatus == AuthStatus.authenticated) {
      final pending = _queuedNotificationRoute;
      if (pending != null) {
        _queuedNotificationRoute = null;
        _navigateToRoute(pending);
      }
      await _maybeShowPermissionExplanation();
    }
  }

  void _syncLiveSocket(AuthStatus authStatus) {
    final live = ref.read(liveServiceProvider);
    final hasNetwork = ref.read(connectivityStatusProvider).valueOrNull ?? true;
    if (authStatus == AuthStatus.authenticated && _inForeground && hasNetwork) {
      live.connect();
    } else {
      live.disconnect(resetSession: authStatus != AuthStatus.authenticated);
    }
  }

  void _handleConnectivityRestored() {
    final authStatus = ref.read(authControllerProvider);
    if (authStatus != AuthStatus.authenticated) return;

    ref.read(networkReachableProvider.notifier).state = true;
    if (_inForeground) {
      // LiveService.connect() safely guards against duplicate WebSocket connections.
      ref.read(liveServiceProvider).connect();
    }
    ref.invalidate(devicesProvider);
    final devices = ref.read(devicesProvider).valueOrNull;
    if (devices != null) {
      for (final d in devices) {
        if (d.isSoilNode) {
          ref.read(latestProvider(d.deviceId).notifier).refresh();
        }
      }
    }
    ref.read(alertsControllerProvider.notifier).refresh();
  }

  Future<void> _maybeShowPermissionExplanation() async {
    if (_permissionDialogOpen || !mounted) return;
    final push = ref.read(pushServiceProvider);
    final shouldPrompt = await push.shouldPromptPermission();
    if (!shouldPrompt || !mounted) return;
    if (ref.read(authControllerProvider) != AuthStatus.authenticated) return;

    final navContext = ref.read(routerProvider).routerDelegate.navigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;
    final l10n = navContext.l10n;

    _permissionDialogOpen = true;
    try {
      final allow = await showDialog<bool>(
        context: navContext,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.pushEnableTitle),
          content: Text(l10n.pushEnableBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.commonNotNow),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.commonAllow),
            ),
          ],
        ),
      );
      if (allow == true) {
        await push.requestPermission();
      } else {
        await push.markPermissionPromptDeclined();
      }
    } finally {
      _permissionDialogOpen = false;
    }
  }

  void _showAlertSnackBar(AlertEvent event) {
    if (_shownAlertIds.contains(event.alert.id)) return;
    _shownAlertIds.add(event.alert.id);
    if (_shownAlertIds.length > 200) {
      _shownAlertIds.remove(_shownAlertIds.first);
    }
    ref.read(pushServiceProvider).markAlertShown(event.alert.id);

    final navContext = ref.read(routerProvider).routerDelegate.navigatorKey.currentContext;
    final viewLabel = navContext != null ? navContext.l10n.commonView : 'View';

    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(event.alert.message),
          action: SnackBarAction(
            label: viewLabel,
            onPressed: () => ref.read(routerProvider).push('/alerts'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthStatus>(authControllerProvider, (_, next) {
      _syncAuthState(next);
    });

    ref.listen<AsyncValue<bool>>(connectivityStatusProvider, (previous, next) {
      final wasOnline = previous?.valueOrNull;
      final isOnline = next.valueOrNull;
      if (isOnline == false) {
        ref.read(networkReachableProvider.notifier).state = false;
      } else if (isOnline == true && wasOnline == false) {
        _handleConnectivityRestored();
      }
    });

    ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is AlertEvent) {
        _showAlertSnackBar(event);
      }
    });

    final locale = ref.watch(localeControllerProvider);

    return MaterialApp.router(
      onGenerateTitle: (ctx) => ctx.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: lightTheme,
      locale: locale,
      supportedLocales: LocaleStorage.supportedLocales,
      localizationsDelegates: agriLocalizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
