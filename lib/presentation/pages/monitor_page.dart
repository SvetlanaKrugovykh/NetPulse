import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/ping_result.dart';
import '../blocs/monitor/monitor_bloc.dart';
import '../widgets/host_tile.dart';
import 'host_detail_page.dart';

/// Monitor screen — shows all monitored hosts with live status.
class MonitorPage extends StatefulWidget {
  const MonitorPage({super.key});

  @override
  State<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends State<MonitorPage> {
  final _timeFmt = DateFormat('HH:mm:ss');

  @override
  void initState() {
    super.initState();
    context.read<MonitorBloc>().add(const MonitorStarted());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitor'),
        actions: [
          BlocBuilder<MonitorBloc, MonitorState>(
            buildWhen: (p, n) => p.isBackgroundEnabled != n.isBackgroundEnabled,
            builder: (context, state) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Background', style: TextStyle(fontSize: 13)),
                Switch(
                  value: state.isBackgroundEnabled,
                  onChanged: (v) => context.read<MonitorBloc>().add(
                    MonitorBackgroundToggled(enabled: v),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ],
      ),
      body: BlocBuilder<MonitorBloc, MonitorState>(
        builder: (context, state) {
          if (state.hosts.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    size: 56,
                    color: Colors.white24,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No hosts monitored.',
                    style: TextStyle(color: Colors.white54),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Add hosts from the Scanner screen.',
                    style: TextStyle(color: Colors.white38, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: state.hosts.length,
            itemBuilder: (context, i) {
              final host = state.hosts[i];
              final result = state.latestResults[host.id];
              return HostTile(
                host: host,
                latestResult: result,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => HostDetailPage(host: host)),
                ),
                onRemove: () =>
                    _confirmRemove(context, host.id, host.displayName),
              );
            },
          );
        },
      ),
      bottomNavigationBar: BlocBuilder<MonitorBloc, MonitorState>(
        buildWhen: (p, n) => p.latestResults != n.latestResults,
        builder: (context, state) {
          if (state.hosts.isEmpty) return const SizedBox.shrink();
          final aliveCount = state.latestResults.values
              .where((r) => r.status != PingStatus.unreachable)
              .length;
          return Container(
            color: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Text(
                  '$aliveCount / ${state.hosts.length} reachable',
                  style: const TextStyle(fontSize: 13, color: Colors.white60),
                ),
                const Spacer(),
                Text(
                  'Last check: ${_timeFmt.format(DateTime.now())}',
                  style: const TextStyle(fontSize: 12, color: Colors.white38),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _confirmRemove(BuildContext context, String hostId, String name) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove host'),
        content: Text('Remove "$name" from the monitor list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<MonitorBloc>().add(MonitorHostRemoved(hostId));
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}
