import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/live/live_event.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/main_nav_shell.dart';
import 'features/alerts/alerts_screen.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/dashboard/add_device_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/dashboard/device_detail_screen.dart';
import 'features/map/field_editor_screen.dart';
import 'features/map/fields_list_screen.dart';
import 'features/map/map_screen.dart';
import 'features/map/mission_planner_screen.dart';
import 'features/map/missions_list_screen.dart';
import 'features/operations/operations_screen.dart';
import 'features/robot/robot_control_screen.dart';
import 'features/schedules/schedule_detail_screen.dart';
import 'features/schedules/schedule_editor_screen.dart';
import 'features/schedules/schedules_screen.dart';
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
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainNavShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (_, __) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/map',
                builder: (_, __) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/schedules',
                builder: (_, __) => const SchedulesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/alerts',
                builder: (_, __) => const AlertsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/devices/add', builder: (_, __) => const AddDeviceScreen()),
      GoRoute(
        path: '/device/:id',
        builder: (_, s) => DeviceDetailScreen(deviceId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/robot/:id',
        builder: (_, s) => RobotControlScreen(deviceId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/fields', builder: (_, __) => const FieldsListScreen()),
      GoRoute(path: '/fields/edit', builder: (_, __) => const FieldEditorScreen()),
      GoRoute(
        path: '/fields/edit/:id',
        builder: (_, s) => FieldEditorScreen(
          fieldId: int.tryParse(s.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(path: '/missions', builder: (_, __) => const MissionsListScreen()),
      GoRoute(path: '/missions/edit', builder: (_, __) => const MissionPlannerScreen()),
      GoRoute(
        path: '/missions/edit/:id',
        builder: (_, s) => MissionPlannerScreen(
          missionId: int.tryParse(s.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(path: '/schedules/new', builder: (_, __) => const ScheduleEditorScreen()),
      GoRoute(
        path: '/schedules/edit/:id',
        builder: (_, s) => ScheduleEditorScreen(
          scheduleId: int.tryParse(s.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/schedules/:id/runs',
        builder: (_, s) => ScheduleDetailScreen(
          scheduleId: int.parse(s.pathParameters['id']!),
        ),
      ),
      GoRoute(path: '/operations', builder: (_, __) => const OperationsScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(
        path: '/settings/notifications',
        builder: (_, __) => const NotificationSettingsScreen(),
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
      final router = ref.read(routerProvider);
      if (route == '/dashboard' ||
          route == '/map' ||
          route == '/schedules' ||
          route == '/alerts') {
        router.go(route);
      } else {
        router.push(route);
      }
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
    if (authStatus == AuthStatus.authenticated && _inForeground) {
      live.connect();
    } else {
      live.disconnect(resetSession: authStatus != AuthStatus.authenticated);
    }
  }

  Future<void> _maybeShowPermissionExplanation() async {
    if (_permissionDialogOpen || !mounted) return;
    final push = ref.read(pushServiceProvider);
    final shouldPrompt = await push.shouldPromptPermission();
    if (!shouldPrompt || !mounted) return;
    if (ref.read(authControllerProvider) != AuthStatus.authenticated) return;

    final navContext = ref.read(routerProvider).routerDelegate.navigatorKey.currentContext;
    if (navContext == null || !navContext.mounted) return;

    _permissionDialogOpen = true;
    try {
      final allow = await showDialog<bool>(
        context: navContext,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Enable alerts'),
          content: const Text(
            'Get alerts when soil moisture is low or the robot needs attention.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Not now'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Allow'),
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

    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(event.alert.message),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => ref.read(routerProvider).go('/alerts'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthStatus>(authControllerProvider, (_, next) {
      _syncAuthState(next);
    });

    ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is AlertEvent) {
        _showAlertSnackBar(event);
      }
    });

    return MaterialApp.router(
      title: 'Agri Robot',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,
      theme: lightTheme,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
