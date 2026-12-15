import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/thresholds.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../dashboard/models/device.dart';
import 'alerts_controller.dart';
import 'models/alert_rule.dart';

Future<void> showAlertRuleEditor(
  BuildContext context, {
  AlertRule? existingRule,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AlertRuleEditorSheet(existingRule: existingRule),
  );
}

class AlertRuleEditorSheet extends ConsumerStatefulWidget {
  const AlertRuleEditorSheet({super.key, this.existingRule});

  final AlertRule? existingRule;

  @override
  ConsumerState<AlertRuleEditorSheet> createState() => _AlertRuleEditorSheetState();
}

class _AlertRuleEditorSheetState extends ConsumerState<AlertRuleEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _thresholdController;

  String? _deviceId;
  late String _metric;
  late String _operator;
  bool _saving = false;

  bool get _isEditing => widget.existingRule != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRule;
    _deviceId = existing?.deviceId;
    _metric = existing?.metric ?? 'moisture';
    _operator = existing?.operator ?? '<';
    _thresholdController = TextEditingController(
      text: existing != null ? Formatters.number(existing.threshold) : '',
    );
    _thresholdController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() => setState(() {});

  @override
  void dispose() {
    _thresholdController.removeListener(_onFieldChanged);
    _thresholdController.dispose();
    super.dispose();
  }

  void _applyPreset({
    required String metric,
    required String operator,
    required String threshold,
  }) {
    setState(() {
      _metric = metric;
      _operator = operator;
      _thresholdController.text = threshold;
    });
  }

  String _previewSentence(List<Device> devices) {
    final meta = SensorThresholds.metaFor(_metric);
    final deviceName = devices
            .where((d) => d.deviceId == _deviceId)
            .map((d) => d.name)
            .firstOrNull ??
        (_deviceId ?? 'device');
    final thresholdText = _thresholdController.text.trim();
    final valueDisplay = thresholdText.isEmpty ? '?' : thresholdText;
    final unitSuffix = meta.unit.isEmpty ? '' : ' ${meta.unit}';
    final direction = _operator == '<' ? 'below' : 'above';
    return 'Alert me when ${meta.label.toLowerCase()} goes $direction $valueDisplay$unitSuffix on $deviceName.';
  }

  String? _validateThreshold(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a threshold';
    final number = double.tryParse(text);
    if (number == null) return 'Enter a valid number';
    final meta = SensorThresholds.metaFor(_metric);
    if (number < meta.minValid || number > meta.maxValid) {
      return 'Must be between ${Formatters.number(meta.minValid)} and ${Formatters.number(meta.maxValid)}';
    }
    return null;
  }

  Future<void> _save(List<AlertRule> existingRules) async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    if (_deviceId == null) return;

    final threshold = double.parse(_thresholdController.text.trim());
    final duplicate = existingRules.any(
      (r) =>
          r.id != widget.existingRule?.id &&
          r.deviceId == _deviceId &&
          r.metric == _metric &&
          r.operator == _operator,
    );

    if (duplicate) {
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('A rule for this device, metric, and condition already exists.'),
            backgroundColor: colors.error,
          ),
        );
      return;
    }

    setState(() => _saving = true);
    try {
      final controller = ref.read(alertRulesControllerProvider.notifier);
      if (_isEditing) {
        await controller.updateRule(widget.existingRule!.id, threshold: threshold);
      } else {
        await controller.createRule(
          deviceId: _deviceId!,
          metric: _metric,
          operator: _operator,
          threshold: threshold,
        );
      }
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(_isEditing ? 'Rule updated' : 'Alert rule added')),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: colors.error),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = ref.watch(devicesProvider).valueOrNull ?? const <Device>[];
    final existingRules = ref.watch(alertRulesControllerProvider).valueOrNull ?? const <AlertRule>[];
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final meta = SensorThresholds.metaFor(_metric);

    if (_deviceId == null && devices.isNotEmpty) {
      _deviceId = devices.first.deviceId;
    }

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? 'Edit alert rule' : 'New alert rule',
                style: textTheme.titleMedium,
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('Low moisture (<25)'),
                      onPressed: () => _applyPreset(metric: 'moisture', operator: '<', threshold: '25'),
                    ),
                    ActionChip(
                      label: const Text('pH out of range'),
                      onPressed: () => _applyPreset(metric: 'ph', operator: '<', threshold: '5.5'),
                    ),
                    ActionChip(
                      label: const Text('Low battery (<3.5)'),
                      onPressed: () => _applyPreset(metric: 'battery', operator: '<', threshold: '3.5'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: devices.any((d) => d.deviceId == _deviceId) ? _deviceId : null,
                decoration: const InputDecoration(labelText: 'Device'),
                items: [
                  for (final d in devices)
                    DropdownMenuItem(value: d.deviceId, child: Text('${d.name} (${d.deviceId})')),
                ],
                validator: (v) => v == null || v.isEmpty ? 'Select a device' : null,
                onChanged: _isEditing || _saving
                    ? null
                    : (value) => setState(() => _deviceId = value),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _metric,
                decoration: const InputDecoration(labelText: 'Metric'),
                items: [
                  for (final m in SensorThresholds.allMetrics)
                    DropdownMenuItem(value: m.key, child: Text(m.label)),
                ],
                onChanged: _isEditing || _saving
                    ? null
                    : (value) {
                        if (value != null) setState(() => _metric = value);
                      },
              ),
              const SizedBox(height: 16),
              Text('Condition', style: textTheme.bodyMedium),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: '<', label: Text('Below (<)')),
                    ButtonSegment(value: '>', label: Text('Above (>)')),
                  ],
                  selected: {_operator},
                  onSelectionChanged: _isEditing || _saving
                      ? null
                      : (selection) => setState(() => _operator = selection.first),
                ),
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _thresholdController,
                label: 'Threshold',
                icon: Icons.tune,
                suffixText: meta.unit.isEmpty ? null : meta.unit,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(existingRules),
                validator: _validateThreshold,
                enabled: !_saving,
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.secondary.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _previewSentence(devices),
                  style: textTheme.bodyMedium?.copyWith(color: colors.primary),
                ),
              ),
              const SizedBox(height: 20),
              PrimaryButton(
                label: _isEditing ? 'Update rule' : 'Save rule',
                loading: _saving,
                onPressed: () => _save(existingRules),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
