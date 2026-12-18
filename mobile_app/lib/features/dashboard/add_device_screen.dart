import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/responsive_web_shell.dart';

class AddDeviceScreen extends ConsumerStatefulWidget {
  const AddDeviceScreen({super.key});

  @override
  ConsumerState<AddDeviceScreen> createState() => _AddDeviceScreenState();
}

class _AddDeviceScreenState extends ConsumerState<AddDeviceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _deviceIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _fieldNameController = TextEditingController();
  String _kind = 'soil_node';
  bool _saving = false;

  @override
  void dispose() {
    _deviceIdController.dispose();
    _nameController.dispose();
    _fieldNameController.dispose();
    super.dispose();
  }

  String? _validateDeviceId(String? value, BuildContext context) {
    final l10n = context.l10n;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return l10n.deviceValEnterId;
    if (text.contains(RegExp(r'[\s/]'))) {
      return l10n.deviceValIdInvalid;
    }
    return null;
  }

  String? _validateName(String? value, BuildContext context) {
    if (value == null || value.trim().isEmpty) {
      return context.l10n.deviceValEnterName;
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;

    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).addDevice(
            deviceId: _deviceIdController.text.trim(),
            name: _nameController.text.trim(),
            kind: _kind,
            fieldName: _fieldNameController.text.trim(),
          );
      ref.invalidate(devicesProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.deviceAddedMessage)));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/dashboard');
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message), backgroundColor: colors.error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inWebShell = WebShellScope.isActive(context);

    return Scaffold(
      backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
      appBar: inWebShell ? null : AppBar(title: Text(l10n.deviceAddTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _deviceIdController,
                  label: l10n.deviceIdLabel,
                  icon: Icons.tag,
                  textInputAction: TextInputAction.next,
                  validator: (v) => _validateDeviceId(v, context),
                  enabled: !_saving,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _nameController,
                  label: l10n.deviceNameLabel,
                  icon: Icons.sensors,
                  textInputAction: TextInputAction.next,
                  validator: (v) => _validateName(v, context),
                  enabled: !_saving,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration: InputDecoration(
                    labelText: l10n.deviceKindLabel,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'soil_node',
                      child: Text(l10n.deviceKindSoilNode),
                    ),
                    DropdownMenuItem(
                      value: 'rover',
                      child: Text(l10n.deviceKindRover),
                    ),
                    DropdownMenuItem(
                      value: 'robot',
                      child: Text(l10n.deviceKindRobot),
                    ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value != null) setState(() => _kind = value);
                        },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _fieldNameController,
                  label: l10n.deviceFieldNameLabel,
                  icon: Icons.landscape_outlined,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !_saving,
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: l10n.deviceAddTitle,
                  loading: _saving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
            ),
          ),
        ),
      ),
    );
  }
}
