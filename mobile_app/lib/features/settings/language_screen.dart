import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/storage/locale_storage.dart';
import '../../core/widgets/responsive_web_shell.dart';
import '../../l10n/app_localizations.dart';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  String _subtitleFor(String code, BuildContext context) {
    final l10n = context.l10n;
    switch (code) {
      case 'am':
        return l10n.languageAmharicSub;
      case 'om':
        return l10n.languageOromoSub;
      default:
        return l10n.languageEnglishSub;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeControllerProvider);
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final inWebShell = WebShellScope.isActive(context);

    return Scaffold(
      backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
      appBar: inWebShell ? null : AppBar(title: Text(l10n.languageScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              l10n.languageScreenSubtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.78),
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < LocaleStorage.supportedOptions.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: colors.outline.withValues(alpha: 0.5),
                    ),
                  _LanguageOptionTile(
                    option: LocaleStorage.supportedOptions[i],
                    subtitle: _subtitleFor(
                      LocaleStorage.supportedOptions[i].code,
                      context,
                    ),
                    selected: currentLocale.languageCode ==
                        LocaleStorage.supportedOptions[i].code,
                    onTap: () async {
                      final option = LocaleStorage.supportedOptions[i];
                      await ref
                          .read(localeControllerProvider.notifier)
                          .setLocale(option.code);
                      if (!context.mounted) return;
                      final updatedL10n = lookupAppLocalizations(Locale(option.code));
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              updatedL10n.languageSelectedFeedback(
                                option.nativeName,
                              ),
                            ),
                          ),
                        );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.option,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final AppLanguageOption option;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      selected: selected,
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.14)
              : colors.secondary.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          option.flag,
          style: const TextStyle(fontSize: 22),
        ),
      ),
      title: Text(
        option.nativeName,
        style: textTheme.titleMedium?.copyWith(
          color: selected ? colors.primary : colors.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: textTheme.bodyMedium?.copyWith(
          fontSize: 12,
          color: colors.onSurface.withValues(alpha: 0.72),
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: colors.primary)
          : Icon(
              Icons.radio_button_unchecked,
              color: colors.onSurface.withValues(alpha: 0.4),
            ),
      onTap: onTap,
    );
  }
}
