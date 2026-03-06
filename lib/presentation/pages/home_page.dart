import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/host.dart';
import '../blocs/scanner/scanner_bloc.dart';
import '../widgets/host_tile.dart';
import 'monitor_page.dart';

/// Home screen — shows a Scan button and the list of discovered hosts.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NetPulse'),
        actions: [
          IconButton(
            icon: const Icon(Icons.monitor_heart),
            tooltip: 'Monitor',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MonitorPage()),
            ),
          ),
        ],
      ),
      body: BlocBuilder<ScannerBloc, ScannerState>(
        builder: (context, state) {
          if (state is ScannerIdle) {
            return _IdleBody(onScan: () {
              context.read<ScannerBloc>().add(const ScanStarted());
            });
          }
          if (state is ScannerScanning) {
            return _ScanningBody(progress: state.progress);
          }
          if (state is ScannerSuccess) {
            return _ResultBody(hosts: state.hosts);
          }
          if (state is ScannerFailure) {
            return _ErrorBody(message: state.message);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ── Idle ──────────────────────────────────────────────────────────────────

class _IdleBody extends StatelessWidget {
  final VoidCallback onScan;
  const _IdleBody({required this.onScan});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_find, size: 72, color: Colors.white24),
            const SizedBox(height: 24),
            const Text('Scan your local network',
                style: TextStyle(fontSize: 16, color: Colors.white54)),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: onScan,
              icon: const Icon(Icons.radar),
              label: const Text('Scan Network'),
            ),
          ],
        ),
      );
}

// ── Scanning ──────────────────────────────────────────────────────────────

class _ScanningBody extends StatelessWidget {
  final double progress;
  const _ScanningBody({required this.progress});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 64,
              height: 64,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 20),
            Text(
              'Scanning subnet… ${(progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(color: Colors.white54),
            ),
          ],
        ),
      );
}

// ── Result ────────────────────────────────────────────────────────────────

class _ResultBody extends StatelessWidget {
  final List<Host> hosts;
  const _ResultBody({required this.hosts});

  @override
  Widget build(BuildContext context) {
    if (hosts.isEmpty) {
      return const Center(
        child: Text('No hosts found on this network.',
            style: TextStyle(color: Colors.white54)),
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text('${hosts.length} hosts found',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6), fontSize: 13)),
              const Spacer(),
              TextButton.icon(
                onPressed: () =>
                    context.read<ScannerBloc>().add(const ScanStarted()),
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Re-scan'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: hosts.length,
            itemBuilder: (context, i) {
              final host = hosts[i];
              return HostTile(
                host: host,
                trailing: _AddButton(host: host),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  final Host host;
  const _AddButton({required this.host});

  @override
  Widget build(BuildContext context) => FilledButton.tonal(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () async {
          await context.read<ScannerBloc>().addToMonitor(host);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${host.displayName} added to monitor list.'),
              duration: const Duration(seconds: 2),
            ),
          );
        },
        child: const Text('Monitor', style: TextStyle(fontSize: 12)),
      );
}

// ── Error ─────────────────────────────────────────────────────────────────

class _ErrorBody extends StatelessWidget {
  final String message;
  const _ErrorBody({required this.message});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
              const SizedBox(height: 16),
              Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () =>
                    context.read<ScannerBloc>().add(const ScanStarted()),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
}
