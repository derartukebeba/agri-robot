import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';

/// Animated robot map marker whose coordinate updates are throttled to at most
/// one per second and interpolated smoothly between positions.
class AnimatedRobotMarker extends StatefulWidget {
  const AnimatedRobotMarker({
    super.key,
    required this.targetPosition,
    required this.online,
    required this.name,
    this.headingDegrees,
    required this.onTap,
  });

  final LatLng targetPosition;
  final bool online;
  final String name;
  final double? headingDegrees;
  final VoidCallback onTap;

  @override
  State<AnimatedRobotMarker> createState() => _AnimatedRobotMarkerState();
}

class _AnimatedRobotMarkerState extends State<AnimatedRobotMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late LatLng _from;
  late LatLng _to;
  DateTime _lastAcceptedUpdate = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _from = widget.targetPosition;
    _to = widget.targetPosition;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didUpdateWidget(covariant AnimatedRobotMarker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetPosition == widget.targetPosition) return;
    final now = DateTime.now();
    if (now.difference(_lastAcceptedUpdate) < const Duration(seconds: 1)) {
      return;
    }
    _lastAcceptedUpdate = now;

    final t = _controller.value;
    _from = LatLng(
      _from.latitude + (_to.latitude - _from.latitude) * t,
      _from.longitude + (_to.longitude - _from.longitude) * t,
    );
    _to = widget.targetPosition;
    _controller
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bgColor = widget.online ? cs.success : cs.onSurfaceVariant;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeOut.transform(_controller.value);
        final current = LatLng(
          _from.latitude + (_to.latitude - _from.latitude) * t,
          _from.longitude + (_to.longitude - _from.longitude) * t,
        );
        return Transform.translate(
          offset: Offset.zero,
          child: Semantics(
            label: widget.name,
            child: MarkerLayer(
              markers: [
                Marker(
                  point: current,
                  width: 44,
                  height: 44,
                  child: GestureDetector(
                    onTap: widget.onTap,
                    child: Container(
                      decoration: BoxDecoration(
                        color: bgColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: cs.onPrimary, width: 2.5),
                      ),
                      child: Center(
                        child: widget.headingDegrees != null
                            ? Transform.rotate(
                                angle: widget.headingDegrees! * (math.pi / 180),
                                child: Icon(
                                  Icons.navigation,
                                  color: cs.onPrimary,
                                  size: 22,
                                ),
                              )
                            : Icon(
                                Icons.precision_manufacturing,
                                color: cs.onPrimary,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
