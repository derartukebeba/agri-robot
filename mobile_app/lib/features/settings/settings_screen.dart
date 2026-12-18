import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/providers.dart';
import '../../core/storage/locale_storage.dart';
import '../../core/widgets/responsive_web_shell.dart';
import '../../core/widgets/server_url_button.dart';
import '../auth/auth_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _currentLanguageName(String code) {
    for (final opt in LocaleStorage.supportedOptions) {
      if (opt.code == code) return opt.nativeName;
    }
    return 'English';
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final pushState = ref.watch(pushStateProvider);
    final currentLocale = ref.watch(localeControllerProvider);
    final inWebShell = WebShellScope.isActive(context);

    return Scaffold(
      backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
      appBar: inWebShell ? null : AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(l10n.settingsNotificationsTitle),
                  subtitle: Text(
                    pushState.tokenRegistered
                        ? l10n.settingsNotificationsActive
                        : l10n.settingsNotificationsSubtitle,
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/notifications'),
                ),
                Divider(height: 1, color: colors.outline.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.rule_outlined),
                  title: Text(l10n.settingsAlertRulesTitle),
                  subtitle: Text(l10n.settingsAlertRulesSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/alerts'),
                ),
                Divider(height: 1, color: colors.outline.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.language_outlined),
                  title: Text(l10n.settingsLanguageTitle),
                  subtitle: Text(_currentLanguageName(currentLocale.languageCode)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/language'),
                ),
                Divider(height: 1, color: colors.outline.withValues(alpha: 0.5)),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: Text(l10n.settingsHelpCenterTitle),
                  subtitle: Text(l10n.settingsHelpCenterSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/help'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Center(child: ServerUrlButton()),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout),
            label: Text(l10n.authLogout),
          ),
        ],
      ),
    );
  }
}
