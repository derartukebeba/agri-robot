import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/addis_time_utils.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../dashboard/models/device.dart';
import '../map/models/mission_model.dart';
import '../robot/models/robot_capabilities.dart';
import 'models/schedule_model.dart';
import 'schedules_controller.dart';
import 'utils/schedule_validator.dart';
import 'widgets/weekday_chips.dart';

class ScheduleEditorScreen extends ConsumerStatefulWidget {
  const ScheduleEditorScreen({
    super.key,
    this.scheduleId,
  });

  final int? scheduleId;

  @override
  ConsumerState<ScheduleEditorScreen> createState() =>
      _ScheduleEditorScreenState();
}

class _ScheduleEditorScreenState extends ConsumerState<ScheduleEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  String? _selectedDeviceId;
  int? _selectedMissionId;
  MissionTaskType _selectedTaskType = MissionTaskType.monitor;
  ScheduleRepeat _repeat = ScheduleRepeat.daily;
  TimeOfDay _timeOfDay = const TimeOfDay(hour: 6, minute: 30);
  List<int> _weekdays = [0, 3]; // Mon, Thu default for weekly
  DateTime? _onceDate;
  bool _saving = false;
  bool _initializedFromExisting = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = AddisTimeUtils.nowAddis().add(const Duration(days: 1));
    _onceDate = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _hydrateFromSchedule(ScheduleModel s) {
    if (_initializedFromExisting) return;
    _initializedFromExisting = true;
    _nameCtrl.text = s.name;
    _selectedDeviceId = s.deviceId;
    _selectedMissionId = s.missionId;
    _repeat = s.repeat;
    final parsed = AddisTimeUtils.parseHourMinute(s.localTime);
    if (parsed != null) {
      _timeOfDay = TimeOfDay(hour: parsed.hour, minute: parsed.minute);
    }
    _weekdays = List<int>.from(s.localWeekdays);
    if (s.localDate != null && s.localDate!.isNotEmpty) {
      final dt = DateTime.tryParse(s.localDate!);
      if (dt != null) {
        _onceDate = DateTime(dt.year, dt.month, dt.day);
      }
    }
  }

  Future<void> _pickDate() async {
    final nowAddis = AddisTimeUtils.nowAddis();
    final initial = _onceDate ?? nowAddis.add(const Duration(days: 1));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(nowAddis.year, nowAddis.month, nowAddis.day),
      lastDate: DateTime(nowAddis.year + 2),
    );
    if (picked != null) {
      setState(() => _onceDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeOfDay,
    );
    if (picked != null) {
      setState(() => _timeOfDay = picked);
    }
  }

  ScheduleDraft _buildDraft() => ScheduleDraft(
        editingId: widget.scheduleId,
        name: _nameCtrl.text,
        deviceId: _selectedDeviceId,
        missionId: _selectedMissionId,
        repeat: _repeat,
        localHour: _timeOfDay.hour,
        localMinute: _timeOfDay.minute,
        localWeekdays: _weekdays,
        localDate: _onceDate,
      );

  Future<void> _save(List<ScheduleModel> existingSchedules) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final draft = _buildDraft();
    final validation = ScheduleValidator.validate(draft, existingSchedules);
    if (!validation.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validation.error!)),
      );
      return;
    }

    if (validation.overlapWarning != null) {
      final proceed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Schedule overlap'),
              content: Text('${validation.overlapWarning}\n\nSave anyway?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text('Save anyway'),
                ),
              ],
            ),
          ) ??
          false;
      if (!proceed || !mounted) return;
    }

    setState(() => _saving = true);

    final localTimeStr =
        AddisTimeUtils.formatHourMinute(_timeOfDay.hour, _timeOfDay.minute);
    late final String startTimeUtc;
    String? startDateUtc;
    var backendWeekdays = <int>[];

    if (_repeat == ScheduleRepeat.once && _onceDate != null) {
      final localDateStr = DateFormat('yyyy-MM-dd').format(_onceDate!);
      final shifted = AddisTimeUtils.addisDateAndTimeToUtc(
        localDateStr,
        localTimeStr,
      );
      startDateUtc = shifted.date;
      startTimeUtc = shifted.time;
    } else {
      startTimeUtc = AddisTimeUtils.addisTimeStringToUtc(localTimeStr);
      if (_repeat == ScheduleRepeat.weekly) {
        // Shift weekdays backward by 1 if converting UTC+3 -> UTC crosses midnight backward.
        final dayBack = _timeOfDay.hour < 3 ? 1 : 0;
        backendWeekdays = _weekdays
            .map((d) => (d - dayBack + 7) % 7)
            .toList()
          ..sort();
      }
    }

    try {
      final controller = ref.read(schedulesControllerProvider.notifier);
      if (widget.scheduleId == null) {
        await controller.createSchedule(
          deviceId: _selectedDeviceId!,
          missionId: _selectedMissionId!,
          name: _nameCtrl.text.trim(),
          repeat: _repeat.apiValue,
          startTimeUtc: startTimeUtc,
          weekdays: backendWeekdays,
          startDateUtc: startDateUtc,
        );
      } else {
        await controller.updateSchedule(
          widget.scheduleId!,
          deviceId: _selectedDeviceId!,
          missionId: _selectedMissionId!,
          name: _nameCtrl.text.trim(),
          repeat: _repeat.apiValue,
          startTimeUtc: startTimeUtc,
          weekdays: backendWeekdays,
          startDateUtc: startDateUtc,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.scheduleId == null
                ? 'Schedule created'
                : 'Schedule updated',
          ),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.friendlyMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final devicesAsync = ref.watch(devicesProvider);
    final missionsAsync = ref.watch(missionsProvider);
    final schedulesAsync = ref.watch(schedulesControllerProvider);

    final existing = schedulesAsync.valueOrNull ?? const <ScheduleModel>[];
    if (widget.scheduleId != null && !_initializedFromExisting) {
      for (final s in existing) {
        if (s.id == widget.scheduleId) {
          _hydrateFromSchedule(s);
          break;
        }
      }
    }

    final robots = (devicesAsync.valueOrNull ?? const <Device>[])
        .where((d) => !d.isSoilNode)
        .toList();
    final missions = missionsAsync.valueOrNull ?? const <MissionModel>[];

    if (_selectedDeviceId == null && robots.isNotEmpty) {
      _selectedDeviceId = robots.first.deviceId;
    }
    if (_selectedMissionId == null && missions.isNotEmpty) {
      _selectedMissionId = missions.first.id;
    }

    final capabilities = _selectedDeviceId != null
        ? (ref
                .watch(robotCapabilitiesProvider(_selectedDeviceId!))
                .valueOrNull ??
            const RobotCapabilities())
        : const RobotCapabilities();
    if (!capabilities.isActive(_selectedTaskType.apiValue)) {
      _selectedTaskType = MissionTaskType.monitor;
    }

    final selectedRobotName = robots
        .where((r) => r.deviceId == _selectedDeviceId)
        .map((r) => r.name)
        .firstOrNull ??
        '';
    final selectedMissionName = missions
        .where((m) => m.id == _selectedMissionId)
        .map((m) => m.name)
        .firstOrNull ??
        '';

    final localTimeStr =
        AddisTimeUtils.formatHourMinute(_timeOfDay.hour, _timeOfDay.minute);
    final validation = ScheduleValidator.validate(_buildDraft(), existing);

    final preview = ScheduleValidator.buildPreviewSentence(
      missionName: selectedMissionName,
      robotName: selectedRobotName,
      repeat: _repeat,
      localTime: localTimeStr,
      localWeekdays: _weekdays,
      localDate: _onceDate,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.scheduleId == null ? 'New Schedule' : 'Edit Schedule',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppTextField(
              controller: _nameCtrl,
              label: 'Schedule name',
              icon: Icons.event_available_outlined,
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: robots.any((r) => r.deviceId == _selectedDeviceId)
                  ? _selectedDeviceId
                  : null,
              decoration: const InputDecoration(
                labelText: 'Robot',
                prefixIcon: Icon(Icons.precision_manufacturing_outlined),
              ),
              items: [
                for (final r in robots)
                  DropdownMenuItem(value: r.deviceId, child: Text(r.name)),
              ],
              onChanged: (v) {
                setState(() {
                  _selectedDeviceId = v;
                  _selectedTaskType = MissionTaskType.monitor;
                });
                if (v != null) {
                  ref.invalidate(robotCapabilitiesProvider(v));
                }
              },
              validator: (v) => v == null ? 'Select a robot' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<MissionTaskType>(
              initialValue: _selectedTaskType,
              decoration: const InputDecoration(
                labelText: 'Task type (robot capabilities)',
                prefixIcon: Icon(Icons.extension_outlined),
              ),
              items: [
                for (final t in MissionTaskType.values)
                  DropdownMenuItem<MissionTaskType>(
                    value: t,
                    enabled: capabilities.isActive(t.apiValue),
                    child: Text(
                      capabilities.isActive(t.apiValue)
                          ? t.label
                          : '${t.label} (Module not installed on this robot)',
                      style: capabilities.isActive(t.apiValue)
                          ? null
                          : TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ),
              ],
              onChanged: (v) {
                if (v != null && capabilities.isActive(v.apiValue)) {
                  setState(() => _selectedTaskType = v);
                }
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              initialValue: missions.any((m) => m.id == _selectedMissionId)
                  ? _selectedMissionId
                  : null,
              decoration: const InputDecoration(
                labelText: 'Mission',
                prefixIcon: Icon(Icons.route_outlined),
              ),
              items: [
                for (final m in missions)
                  DropdownMenuItem(value: m.id, child: Text(m.name)),
              ],
              onChanged: (v) => setState(() => _selectedMissionId = v),
              validator: (v) => v == null ? 'Select a mission' : null,
            ),
            const SizedBox(height: 20),
            Text(
              'Repeat',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SegmentedButton<ScheduleRepeat>(
              segments: [
                for (final r in ScheduleRepeat.values)
                  ButtonSegment(value: r, label: Text(r.label)),
              ],
              selected: {_repeat},
              onSelectionChanged: (s) => setState(() => _repeat = s.first),
            ),
            const SizedBox(height: 16),
            if (_repeat == ScheduleRepeat.once) ...[
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: cs.secondary),
                ),
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Start date (Addis Ababa)'),
                subtitle: Text(
                  _onceDate == null
                      ? 'Choose date'
                      : DateFormat('EEE, MMM d, yyyy').format(_onceDate!),
                ),
                onTap: _pickDate,
              ),
              const SizedBox(height: 12),
            ],
            if (_repeat == ScheduleRepeat.weekly) ...[
              Text(
                'Weekdays',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              WeekdayChips(
                selectedWeekdays: _weekdays,
                onChanged: (next) => setState(() => _weekdays = next),
              ),
              const SizedBox(height: 16),
            ],
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: cs.secondary),
              ),
              leading: const Icon(Icons.access_time_outlined),
              title: const Text('Start time (Addis Ababa UTC+3)'),
              subtitle: Text(localTimeStr),
              onTap: _pickTime,
            ),
            const SizedBox(height: 16),
            if (validation.overlapWarning != null)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.warning.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.warning),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: cs.warning),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        validation.overlapWarning!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            Card(
              color: cs.secondary.withValues(alpha: 0.45),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: cs.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        preview,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: widget.scheduleId == null
                  ? 'Save schedule'
                  : 'Update schedule',
              loading: _saving,
              onPressed: () => _save(existing),
            ),
          ],
        ),
      ),
    );
  }
}
