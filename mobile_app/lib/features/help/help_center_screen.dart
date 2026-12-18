import 'package:flutter/material.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/widgets/responsive_web_shell.dart';

class HelpSectionItem {
  const HelpSectionItem({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final sections = [
      HelpSectionItem(
        icon: Icons.agriculture_outlined,
        title: l10n.helpSecATitle,
        body: l10n.helpSecABody,
      ),
      HelpSectionItem(
        icon: Icons.precision_manufacturing_outlined,
        title: l10n.helpSecBTitle,
        body: l10n.helpSecBBody,
      ),
      HelpSectionItem(
        icon: Icons.dashboard_outlined,
        title: l10n.helpSecCTitle,
        body: l10n.helpSecCBody,
      ),
      HelpSectionItem(
        icon: Icons.water_drop_outlined,
        title: l10n.helpSecDTitle,
        body: l10n.helpSecDBody,
      ),
      HelpSectionItem(
        icon: Icons.thermostat_outlined,
        title: l10n.helpSecETitle,
        body: l10n.helpSecEBody,
      ),
      HelpSectionItem(
        icon: Icons.eco_outlined,
        title: l10n.helpSecFTitle,
        body: l10n.helpSecFBody,
      ),
      HelpSectionItem(
        icon: Icons.gamepad_outlined,
        title: l10n.helpSecGTitle,
        body: l10n.helpSecGBody,
      ),
      HelpSectionItem(
        icon: Icons.notifications_active_outlined,
        title: l10n.helpSecHTitle,
        body: l10n.helpSecHBody,
      ),
      HelpSectionItem(
        icon: Icons.cloud_off_outlined,
        title: l10n.helpSecITitle,
        body: l10n.helpSecIBody,
      ),
      HelpSectionItem(
        icon: Icons.language_outlined,
        title: l10n.helpSecJTitle,
        body: l10n.helpSecJBody,
      ),
      HelpSectionItem(
        icon: Icons.build_outlined,
        title: l10n.helpSecKTitle,
        body: l10n.helpSecKBody,
      ),
    ];

    final inWebShell = WebShellScope.isActive(context);

    return Scaffold(
      backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
      appBar: inWebShell ? null : AppBar(title: Text(l10n.helpCenterTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.secondary.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colors.outline),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.help_outline, color: colors.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.helpCenterIntroBanner,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < sections.length; i++) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: i == 0,
                  leading: CircleAvatar(
                    backgroundColor: colors.secondary.withValues(alpha: 0.5),
                    child: Icon(sections[i].icon, color: colors.primary, size: 20),
                  ),
                  title: Text(
                    sections[i].title,
                    style: textTheme.titleMedium?.copyWith(fontSize: 15),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        sections[i].body,
                        style: textTheme.bodyMedium?.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
