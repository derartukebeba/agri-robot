import 'package:flutter/material.dart';
import '../../../core/l10n/l10n_extensions.dart';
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

  String? _validateLat(BuildContext context, String? value) {
    final l10n = context.l10n;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return l10n.robotEnterLatitude;
    final lat = double.tryParse(text);
    if (lat == null || lat < -90 || lat > 90) return l10n.robotLatRange;
    return null;
  }

  String? _validateLon(BuildContext context, String? value) {
    final l10n = context.l10n;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return l10n.robotEnterLongitude;
    final lon = double.tryParse(text);
    if (lon == null || lon < -180 || lon > 180) return l10n.robotLonRange;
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
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.robotGoToTitle, style: textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _latController,
                      label: l10n.robotLatitude,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.next,
                      validator: (v) => _validateLat(context, v),
                      enabled: widget.enabled && !widget.loading,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      controller: _lonController,
                      label: l10n.robotLongitude,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) => _validateLon(context, v),
                      enabled: widget.enabled && !widget.loading,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: l10n.robotSendHere,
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
