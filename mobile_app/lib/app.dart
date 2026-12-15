import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/live/live_event.dart';
import 'core/providers.dart';
import 'core/theme/app_theme.dart';
import 'features/alerts/alerts_screen.dart';
import 'features/auth/auth_controller.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/register_screen.dart';
import 'features/auth/splash_screen.dart';
import 'features/dashboard/add_device_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/dashboard/device_detail_screen.dart';
import 'features/robot/robot_control_screen.dart';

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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() => _syncLiveSocket(ref.read(authControllerProvider)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    _syncLiveSocket(ref.read(authControllerProvider));
  }

  void _syncLiveSocket(AuthStatus authStatus) {
    final live = ref.read(liveServiceProvider);
    if (authStatus == AuthStatus.authenticated && _inForeground) {
      live.connect();
    } else {
      live.disconnect(resetSession: authStatus != AuthStatus.authenticated);
    }
  }

  void _showAlertSnackBar(AlertEvent event) {
    if (_shownAlertIds.contains(event.alert.id)) return;
    _shownAlertIds.add(event.alert.id);
    if (_shownAlertIds.length > 200) {
      _shownAlertIds.remove(_shownAlertIds.first);
    }

    final messenger = _messengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(event.alert.message),
          action: SnackBarAction(
            label: 'View',
            onPressed: () => ref.read(routerProvider).push('/alerts'),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthStatus>(authControllerProvider, (_, next) {
      _syncLiveSocket(next);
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
