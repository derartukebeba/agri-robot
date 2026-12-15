import 'package:flutter/material.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';

// TODO: Replace coordinate inputs with an interactive google_maps_flutter map picker.
class GoToLocationCard extends StatefulWidget {
  const GoToLocationCard({
    super.key,
    required this.enabled,
    required this.loading,
    required this.onSend,
  });

  final bool enabled;
  final bool loading;
  final void Function(double lat, double lon) onSend;

  @override
  State<GoToLocationCard> createState() => _GoToLocationCardState();
}

class _GoToLocationCardState extends State<GoToLocationCard> {
  final _formKey = GlobalKey<FormState>();
  final _latController = TextEditingController();
  final _lonController = TextEditingController();

  @override
  void dispose() {
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  String? _validateLat(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter latitude';
    final lat = double.tryParse(text);
    if (lat == null || lat < -90 || lat > 90) return 'Must be -90 to 90';
    return null;
  }

  String? _validateLon(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter longitude';
    final lon = double.tryParse(text);
    if (lon == null || lon < -180 || lon > 180) return 'Must be -180 to 180';
    return null;
  }

  void _submit() {
    if (!widget.enabled || widget.loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final lat = double.parse(_latController.text.trim());
    final lon = double.parse(_lonController.text.trim());
    widget.onSend(lat, lon);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Go to location', style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _latController,
                      label: 'Latitude',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: _validateLat,
                      enabled: widget.enabled && !widget.loading,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      controller: _lonController,
                      label: 'Longitude',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: _validateLon,
                      enabled: widget.enabled && !widget.loading,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: 'Send robot here',
                loading: widget.loading,
                onPressed: widget.enabled ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
