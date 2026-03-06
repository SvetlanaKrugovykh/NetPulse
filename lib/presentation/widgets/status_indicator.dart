import 'package:flutter/material.dart';

import '../../domain/entities/ping_result.dart';
import '../theme/app_theme.dart';

/// A pulsing dot + label showing current host status.
class StatusIndicator extends StatelessWidget {
  final PingStatus status;

  const StatusIndicator({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Dot(color: _color),
        const SizedBox(width: 6),
        Text(_label, style: TextStyle(color: _color, fontSize: 12)),
      ],
    );
  }

  Color get _color => switch (status) {
        PingStatus.alive => AppTheme.colorAlive,
        PingStatus.highLatency => AppTheme.colorHighLatency,
        PingStatus.unreachable => AppTheme.colorUnreachable,
      };

  String get _label => switch (status) {
        PingStatus.alive => 'Alive',
        PingStatus.highLatency => 'High latency',
        PingStatus.unreachable => 'Unreachable',
      };
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot({required this.color});

  @override
  Widget build(BuildContext context) => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 6)],
        ),
      );
}
