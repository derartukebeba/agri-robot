import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/dashboard/models/device.dart';
import '../../features/dashboard/widgets/connection_indicator.dart';
import '../../l10n/app_localizations.dart';
import '../l10n/l10n_extensions.dart';
import '../l10n/locale_controller.dart';
import '../providers.dart';
import '../storage/locale_storage.dart';
import '../theme/app_colors.dart';
import 'app_logo.dart';

class WebShellScope extends InheritedWidget {
  const WebShellScope({
    super.key,
    required this.inWebShell,
    required super.child,
  });

  final bool inWebShell;

  static bool isActive(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WebShellScope>()?.inWebShell ??
        false;
  }

  @override
  bool updateShouldNotify(WebShellScope oldWidget) =>
      oldWidget.inWebShell != inWebShell;
}

class ResponsiveWebShell extends ConsumerWidget {
  const ResponsiveWebShell({
    super.key,
    required this.currentPath,
    required this.child,
  });

  final String currentPath;
  final Widget child;

  static const double desktopBreakpoint = 900;
  static const Color canvasBg = Color(0xFFF7FAF8);
  static const Color borderColor = Color(0xFFDCE7E0);

  String _pageTitle(BuildContext context, List<Device>? devices) {
    final l10n = context.l10n;
    if (currentPath == '/dashboard') return l10n.dashboardTitle;
    if (currentPath == '/alerts') return l10n.alertsTitle;
    if (currentPath == '/settings') return l10n.settingsTitle;
    if (currentPath == '/settings/language') return l10n.languageScreenTitle;
    if (currentPath == '/settings/help') return l10n.helpCenterTitle;
    if (currentPath == '/settings/notifications') return l10n.notifSettingsTitle;
    if (currentPath == '/devices/add') return l10n.deviceAddTitle;
    if (currentPath.startsWith('/robot/')) {
      final id = currentPath.substring('/robot/'.length);
      if (devices != null) {
        for (final d in devices) {
          if (d.deviceId == id) return d.name;
        }
      }
      return l10n.dashboardControlRobot;
    }
    if (currentPath.startsWith('/device/')) {
      final id = currentPath.substring('/device/'.length);
      if (devices != null) {
        for (final d in devices) {
          if (d.deviceId == id) return d.name;
        }
      }
      return id;
    }
    return l10n.appTitle;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < desktopBreakpoint) {
      return WebShellScope(inWebShell: false, child: child);
    }

    final l10n = context.l10n;
    final devices = ref.watch(devicesProvider).valueOrNull;
    final canPop = (GoRouter.maybeOf(context)?.canPop() ?? false) &&
        (currentPath == '/devices/add' ||
            currentPath.startsWith('/device/') ||
            currentPath == '/settings/notifications');

    return Scaffold(
      backgroundColor: canvasBg,
      body: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    border: Border(
                      bottom: BorderSide(color: borderColor),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (canPop) ...[
                        IconButton(
                          onPressed: () => context.pop(),
                          icon: const Icon(Icons.arrow_back),
                          color: AppColors.mainText,
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          _pageTitle(context, devices),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AppColors.mainText,
                              ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: borderColor),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 2),
                          child: ConnectionIndicator(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton.icon(
                        onPressed: () => context.push('/devices/add'),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.dashboardAddDevice),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: WebShellScope(
                        inWebShell: true,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          AgriRightNavigationPanel(currentPath: currentPath),
        ],
      ),
    );
  }
}

class AgriRightNavigationPanel extends ConsumerWidget {
  const AgriRightNavigationPanel({
    super.key,
    required this.currentPath,
    this.inDrawer = false,
  });

  final String currentPath;
  final bool inDrawer;

  Device? _firstRover(List<Device>? devices) {
    if (devices == null) return null;
    for (final d in devices) {
      if (!d.isSoilNode) return d;
    }
    return null;
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.authLogoutConfirmTitle),
        content: Text(l10n.authLogoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.authLogout),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  void _navigate(BuildContext context, String location, {bool forcePush = false}) {
    final shouldPush = forcePush || (inDrawer && location != '/dashboard');
    if (inDrawer) {
      Navigator.of(context).pop();
    }
    if (location == currentPath) return;
    if (shouldPush) {
      context.push(location);
    } else {
      context.go(location);
    }
  }

  Future<void> _selectLanguage(
    BuildContext context,
    WidgetRef ref,
    AppLanguageOption option,
  ) async {
    await ref.read(localeControllerProvider.notifier).setLocale(option.code);
    if (!context.mounted) return;
    final updated = lookupAppLocalizations(Locale(option.code));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(updated.languageSelectedFeedback(option.nativeName)),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final devices = ref.watch(devicesProvider).valueOrNull;
    final unackedCount = ref.watch(unreadAlertCountProvider);
    final currentLanguageCode =
        ref.watch(localeControllerProvider).languageCode;
    final rover = _firstRover(devices);
    const borderColor = ResponsiveWebShell.borderColor;

    final panel = Container(
      width: inDrawer ? null : 264,
      decoration: BoxDecoration(
        color: AppColors.white,
        border: inDrawer
            ? null
            : const Border(left: BorderSide(color: borderColor)),
      ),
      child: Column(
        children: [
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Row(
              children: [
                const AppLogo(size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.forestGreen,
                              letterSpacing: -0.3,
                            ),
                      ),
                      Text(
                        l10n.appSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: const Color(0xFF5A6D63),
                            ),
                      ),
                    ],
                  ),
                ),
                if (inDrawer)
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                    color: AppColors.mainText,
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _SidebarNavItem(
                  icon: Icons.dashboard_outlined,
                  label: l10n.navDashboard,
                  selected: currentPath == '/dashboard' ||
                      currentPath.startsWith('/device/'),
                  onTap: () => _navigate(context, '/dashboard'),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.smart_toy_outlined,
                  label: l10n.dashboardControlRobot,
                  selected: currentPath.startsWith('/robot/'),
                  onTap: () {
                    if (rover != null) {
                      _navigate(context, '/robot/${rover.deviceId}');
                    } else {
                      _navigate(context, '/devices/add', forcePush: true);
                    }
                  },
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.notifications_outlined,
                  label: l10n.navAlerts,
                  selected: currentPath == '/alerts',
                  badgeCount: unackedCount,
                  onTap: () => _navigate(context, '/alerts'),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.settings_outlined,
                  label: l10n.navSettings,
                  selected: currentPath == '/settings' ||
                      currentPath == '/settings/notifications',
                  onTap: () => _navigate(context, '/settings'),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.language_outlined,
                  label: l10n.navLanguage,
                  selected: currentPath == '/settings/language',
                  onTap: () => _navigate(context, '/settings/language'),
                ),
                const SizedBox(height: 4),
                _SidebarNavItem(
                  icon: Icons.help_outline,
                  label: l10n.navHelpCenter,
                  selected: currentPath == '/settings/help',
                  onTap: () => _navigate(context, '/settings/help'),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: borderColor)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.navLanguage,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF5A6D63),
                      ),
                ),
                const SizedBox(height: 8),
                Column(
                  children: [
                    for (var i = 0; i < LocaleStorage.supportedOptions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 6),
                      _SidebarLanguageOption(
                        option: LocaleStorage.supportedOptions[i],
                        selected: currentLanguageCode ==
                            LocaleStorage.supportedOptions[i].code,
                        onTap: () => _selectLanguage(
                          context,
                          ref,
                          LocaleStorage.supportedOptions[i],
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      if (inDrawer) {
                        Navigator.of(context).pop();
                      }
                      await _confirmLogout(context, ref);
                    },
                    icon: const Icon(Icons.logout, size: 16),
                    label: Text(l10n.authLogout),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF394A41),
                      side: const BorderSide(color: borderColor),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (inDrawer) {
      return Drawer(
        width: 276,
        backgroundColor: AppColors.white,
        child: SafeArea(child: panel),
      );
    }
    return panel;
  }
}

class _SidebarLanguageOption extends StatelessWidget {
  const _SidebarLanguageOption({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final AppLanguageOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE8F5EE) : const Color(0xFFF6F9F7),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected
                  ? AppColors.forestGreen
                  : ResponsiveWebShell.borderColor,
            ),
          ),
          child: Row(
            children: [
              Text(option.flag, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  option.nativeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected
                        ? AppColors.forestGreen
                        : const Color(0xFF394A41),
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle,
                  size: 16,
                  color: AppColors.forestGreen,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.forestGreen : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: selected ? AppColors.forestGreen : const Color(0xFFEFF5F1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? AppColors.white : const Color(0xFF394A41),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.white : const Color(0xFF394A41),
                  ),
                ),
              ),
              if (badgeCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.white.withValues(alpha: 0.2)
                        : const Color(0xFFFDECEA),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.white : AppColors.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
