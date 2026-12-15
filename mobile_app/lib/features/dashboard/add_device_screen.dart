import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';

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

  String? _validateDeviceId(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Please enter a device ID';
    if (text.contains(RegExp(r'[\s/]'))) {
      return 'Device ID cannot contain spaces or "/"';
    }
    return null;
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Please enter a device name';
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;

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
        ..showSnackBar(const SnackBar(content: Text('Device added')));
      context.pop();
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
    return Scaffold(
      appBar: AppBar(title: const Text('Add device')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                AppTextField(
                  controller: _deviceIdController,
                  label: 'Device ID',
                  icon: Icons.tag,
                  textInputAction: TextInputAction.next,
                  validator: _validateDeviceId,
                  enabled: !_saving,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _nameController,
                  label: 'Name',
                  icon: Icons.sensors,
                  textInputAction: TextInputAction.next,
                  validator: _validateName,
                  enabled: !_saving,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration: const InputDecoration(
                    labelText: 'Kind',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'soil_node', child: Text('Soil Node')),
                    DropdownMenuItem(value: 'rover', child: Text('Rover')),
                    DropdownMenuItem(value: 'robot', child: Text('Robot')),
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
                  label: 'Field name (optional)',
                  icon: Icons.landscape_outlined,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !_saving,
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Add device',
                  loading: _saving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
