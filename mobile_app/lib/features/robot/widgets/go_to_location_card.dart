import 'package:flutter/material.dart';
import '../../../core/constants/robot_constants.dart';
import '../../../core/geo/geo_utils.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../map/models/field_model.dart';
import 'map_target_picker_screen.dart';

class GoToLocationCard extends StatefulWidget {
  const GoToLocationCard({
    super.key,
    required this.enabled,
    required this.loading,
    required this.onSend,
    this.robotLat,
    this.robotLon,
    this.fields = const [],
    this.onReturnToBase,
    this.baseLat,
    this.baseLon,
  });

  final bool enabled;
  final bool loading;
  final void Function(double lat, double lon, String? safetyWarning) onSend;
  final double? robotLat;
  final double? robotLon;
  final List<FieldModel> fields;
  final VoidCallback? onReturnToBase;
  final double? baseLat;
  final double? baseLon;

  @override
  State<GoToLocationCard> createState() => _GoToLocationCardState();
}

class _GoToLocationCardState extends State<GoToLocationCard> {
  final _formKey = GlobalKey<FormState>();
  final _latController = TextEditingController();
  final _lonController = TextEditingController();
  GeoPoint? _selectedTarget;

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

  String? _safetyWarning(double lat, double lon) {
    final pt = GeoPoint(lat, lon);
    final warnings = <String>[];
    if (widget.robotLat != null && widget.robotLon != null) {
      final meters = GeoUtils.distanceMeters(
        GeoPoint(widget.robotLat!, widget.robotLon!),
        pt,
      );
      if (meters > RobotConstants.goToDistanceWarningMeters) {
        warnings.add(
          'Destination is ${(meters / 1000).toStringAsFixed(2)} km from the robot (> 2 km).',
        );
      }
    }
    if (widget.fields.isNotEmpty &&
        !widget.fields.any((f) => GeoUtils.isPointInPolygon(pt, f.boundary))) {
      warnings.add('Destination is outside all mapped fields.');
    }
    return warnings.isEmpty ? null : warnings.join(' ');
  }

  Future<void> _pickOnMap() async {
    if (!widget.enabled || widget.loading) return;
    final picked = await Navigator.of(context).push<GeoPoint>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => MapTargetPickerScreen(
          fields: widget.fields,
          robotLat: widget.robotLat,
          robotLon: widget.robotLon,
          initialLat: _selectedTarget?.lat,
          initialLon: _selectedTarget?.lon,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedTarget = picked;
      _latController.text = picked.lat.toStringAsFixed(6);
      _lonController.text = picked.lon.toStringAsFixed(6);
    });
    widget.onSend(
      picked.lat,
      picked.lon,
      _safetyWarning(picked.lat, picked.lon),
    );
  }

  void _submitManual() {
    if (!widget.enabled || widget.loading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final lat = double.parse(_latController.text.trim());
    final lon = double.parse(_lonController.text.trim());
    setState(() => _selectedTarget = GeoPoint(lat, lon));
    widget.onSend(lat, lon, _safetyWarning(lat, lon));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final warning = _selectedTarget == null
        ? null
        : _safetyWarning(_selectedTarget!.lat, _selectedTarget!.lon);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Go to location', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Pick on map',
              icon: Icons.map_outlined,
              loading: widget.loading,
              onPressed: widget.enabled ? _pickOnMap : null,
            ),
            if (widget.onReturnToBase != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.enabled ? widget.onReturnToBase : null,
                  icon: const Icon(Icons.home_outlined),
                  label: Text(
                    widget.baseLat != null && widget.baseLon != null
                        ? 'Return to base (${widget.baseLat!.toStringAsFixed(4)}, ${widget.baseLon!.toStringAsFixed(4)})'
                        : 'Return to base',
                  ),
                ),
              ),
            ],
            if (_selectedTarget != null) ...[
              const SizedBox(height: 10),
              Text(
                'Selected: ${_selectedTarget!.lat.toStringAsFixed(5)}, '
                '${_selectedTarget!.lon.toStringAsFixed(5)}',
                style: textTheme.bodySmall,
              ),
              if (warning != null) ...[
                const SizedBox(height: 4),
                Text(
                  warning,
                  style: textTheme.bodySmall?.copyWith(color: cs.warning),
                ),
              ],
            ],
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(top: 8),
              title: Text(
                'Enter coordinates manually',
                style: textTheme.bodyMedium?.copyWith(color: cs.primary),
              ),
              children: [
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: _latController,
                              label: 'Latitude',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                                signed: true,
                              ),
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submitManual(),
                              validator: _validateLon,
                              enabled: widget.enabled && !widget.loading,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: widget.enabled && !widget.loading
                              ? _submitManual
                              : null,
                          child: const Text('Send robot here'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
