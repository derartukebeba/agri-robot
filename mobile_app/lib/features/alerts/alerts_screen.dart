import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/thresholds.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/responsive_web_shell.dart';
import '../../core/widgets/section_header.dart';
import '../dashboard/models/device.dart';
import 'alert_rule_editor.dart';
import 'alerts_controller.dart';
import 'helpers/alert_grouping.dart';
import 'models/alert_item.dart';
import 'models/alert_rule.dart';

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(pushServiceProvider).clearNotificationsAndBadge(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inWebShell = WebShellScope.isActive(context);
    final colors = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
        appBar: inWebShell
            ? null
            : AppBar(
                title: Text(l10n.alertsTitle),
                bottom: TabBar(
                  tabs: [
                    Tab(text: l10n.alertsTabAlerts),
                    Tab(text: l10n.alertsTabRules),
                  ],
                ),
              ),
        body: Column(
          children: [
            if (inWebShell)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: ResponsiveWebShell.borderColor),
                ),
                child: TabBar(
                  labelColor: colors.primary,
                  unselectedLabelColor: const Color(0xFF5A6D63),
                  indicatorColor: colors.primary,
                  tabs: [
                    Tab(text: l10n.alertsTabAlerts),
                    Tab(text: l10n.alertsTabRules),
                  ],
                ),
              ),
            const Expanded(
              child: TabBarView(
                children: [
                  _AlertsTab(),
                  _RulesTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertsTab extends ConsumerWidget {
  const _AlertsTab();

  String _deviceName(List<Device> devices, String deviceId) {
    for (final d in devices) {
      if (d.deviceId == deviceId) return d.name;
    }
    return deviceId;
  }

  Future<void> _ack(BuildContext context, WidgetRef ref, AlertItem alert) async {
    final l10n = context.l10n;
    try {
      await ref.read(alertsControllerProvider.notifier).acknowledge(alert.id);
    } catch (e) {
      if (!context.mounted) return;
      final colors = Theme.of(context).colorScheme;
      final message = e is ApiException ? e.message : l10n.alertsAckError;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), backgroundColor: colors.error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final alertsState = ref.watch(alertsControllerProvider);
    final devices = ref.watch(devicesProvider).valueOrNull ?? const <Device>[];
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return alertsState.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorState(
        message: e is ApiException ? e.message : l10n.alertsLoadError,
        onRetry: () => ref.read(alertsControllerProvider.notifier).refresh(),
      ),
      data: (alerts) {
        if (alerts.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref.read(alertsControllerProvider.notifier).refresh(),
            child: ListView(
              children: [
                const SizedBox(height: 120),
                EmptyState(
                  icon: Icons.check_circle_outline,
                  title: l10n.alertsEmptyTitle,
                ),
              ],
            ),
          );
        }

        final groups = groupAlertsByDay(alerts, l10n: l10n);
        return RefreshIndicator(
          onRefresh: () => ref.read(alertsControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final group in groups) ...[
                SectionHeader(title: group.label),
                for (final alert in group.items)
                  _AlertRow(
                    alert: alert,
                    deviceName: _deviceName(devices, alert.deviceId),
                    colors: colors,
                    textTheme: textTheme,
                    onAcknowledge: () => _ack(context, ref, alert),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.alert,
    required this.deviceName,
    required this.colors,
    required this.textTheme,
    required this.onAcknowledge,
  });

  final AlertItem alert;
  final String deviceName;
  final ColorScheme colors;
  final TextTheme textTheme;
  final VoidCallback onAcknowledge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unacked = !alert.acknowledged;
    final card = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: unacked ? colors.secondary.withValues(alpha: 0.35) : colors.surface,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.outline.withValues(alpha: 0.8)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: unacked ? colors.warning : colors.onSurface.withValues(alpha: 0.45),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alert.message,
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: unacked ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$deviceName  •  ${l10n.alertsValueLabel(Formatters.number(alert.value))}  •  ${Formatters.alertTime(alert.createdAt)}',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        color: colors.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    if (unacked) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: onAcknowledge,
                          child: Text(l10n.alertsAcknowledge),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!unacked) return card;

    return Dismissible(
      key: ValueKey('alert-${alert.id}'),
      direction: DismissDirection.startToEnd,
      confirmDismiss: (_) async {
        onAcknowledge();
        return false;
      },
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.check, color: colors.onPrimary),
      ),
      child: card,
    );
  }
}

class _RulesTab extends ConsumerWidget {
  const _RulesTab();

  String _formatRuleTitle(BuildContext context, AlertRule rule) {
    final l10n = context.l10n;
    final meta = SensorThresholds.metaFor(rule.metric);
    final unitSuffix = meta.unit.isEmpty ? '' : ' ${meta.unit}';
    return '${l10n.metricLabel(rule.metric)} ${rule.operator} ${Formatters.number(rule.threshold)}$unitSuffix • ${rule.deviceId}';
  }

  Future<bool> _confirmDelete(BuildContext context, AlertRule rule) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.alertsDeleteRuleTitle),
        content: Text(l10n.alertsDeleteRuleMessage(_formatRuleTitle(context, rule))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _deleteWithUndo(BuildContext context, WidgetRef ref, AlertRule rule) async {
    final l10n = context.l10n;
    final controller = ref.read(alertRulesControllerProvider.notifier);
    try {
      await controller.deleteRule(rule);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.alertsRuleDeleted),
            action: SnackBarAction(
              label: l10n.commonUndo,
              onPressed: () {
                controller.restoreRule(rule);
              },
            ),
          ),
        );
    } catch (e) {
      if (!context.mounted) return;
      final colors = Theme.of(context).colorScheme;
      final message = e is ApiException ? e.message : l10n.alertsRuleDeleteError;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), backgroundColor: colors.error));
    }
  }

  Future<void> _toggleRule(
    BuildContext context,
    WidgetRef ref,
    AlertRule rule,
    bool enabled,
  ) async {
    final l10n = context.l10n;
    try {
      await ref.read(alertRulesControllerProvider.notifier).toggleEnabled(rule, enabled);
    } catch (e) {
      if (!context.mounted) return;
      final colors = Theme.of(context).colorScheme;
      final message = e is ApiException ? e.message : l10n.alertsRuleUpdateError;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), backgroundColor: colors.error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rulesState = ref.watch(alertRulesControllerProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAlertRuleEditor(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.alertsAddRule),
      ),
      body: rulesState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          message: e is ApiException ? e.message : l10n.alertsLoadRulesError,
          onRetry: () => ref.read(alertRulesControllerProvider.notifier).refresh(),
        ),
        data: (rules) {
          if (rules.isEmpty) {
            return EmptyState(
              icon: Icons.rule_outlined,
              title: l10n.alertsRulesEmptyTitle,
              subtitle: l10n.alertsRulesEmptySubtitle,
              actionLabel: l10n.alertsAddRule,
              onAction: () => showAlertRuleEditor(context),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(alertRulesControllerProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: rules.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final rule = rules[index];
                return Dismissible(
                  key: ValueKey('rule-${rule.id}'),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => _confirmDelete(context, rule),
                  onDismissed: (_) => _deleteWithUndo(context, ref, rule),
                  background: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: colors.error,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.delete_outline, color: colors.onError),
                  ),
                  child: Card(
                    child: ListTile(
                      onTap: () => showAlertRuleEditor(context, existingRule: rule),
                      title: Text(_formatRuleTitle(context, rule)),
                      trailing: Switch(
                        value: rule.enabled,
                        onChanged: (value) => _toggleRule(context, ref, rule, value),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
