import 'package:flutter/material.dart';

import '../../domain/entities/host.dart';
import '../../domain/entities/ping_result.dart';
import '../theme/app_theme.dart';
import 'status_indicator.dart';

/// A single row in the host list / monitor list.
class HostTile extends StatelessWidget {
  final Host host;
  final PingResult? latestResult;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  /// Optional widget shown on the right (overrides the default trailing row).
  final Widget? trailing;

  const HostTile({
    super.key,
    required this.host,
    this.latestResult,
    this.onTap,
    this.onRemove,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: onTap,
        leading: _leading,
        title: Text(
          host.displayName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          host.displayName != host.ip ? host.ip : '',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.5),
            fontSize: 12,
          ),
        ),
        trailing:
            trailing ??
            (latestResult != null || onRemove != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (latestResult != null) ...[
                        Text(
                          latestResult!.latencyMs > 0
                              ? '${latestResult!.latencyMs} ms'
                              : '—',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(width: 8),
                        StatusIndicator(status: latestResult!.status),
                        const SizedBox(width: 4),
                      ],
                      if (onRemove != null)
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: onRemove,
                          color: Colors.white38,
                        ),
                    ],
                  )
                : null),
      ),
    );
  }

  Widget get _leading {
    if (latestResult == null) {
      return const CircleAvatar(
        radius: 18,
        backgroundColor: Colors.white12,
        child: Icon(Icons.computer, size: 18, color: Colors.white54),
      );
    }
    final color = switch (latestResult!.status) {
      PingStatus.alive => AppTheme.colorAlive,
      PingStatus.highLatency => AppTheme.colorHighLatency,
      PingStatus.unreachable => AppTheme.colorUnreachable,
    };
    return CircleAvatar(
      radius: 18,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Icon(Icons.computer, size: 18, color: color),
    );
  }
}
