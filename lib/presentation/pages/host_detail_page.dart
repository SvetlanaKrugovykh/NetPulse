import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/host.dart';
import '../../domain/entities/ping_result.dart';
import '../../domain/usecases/ping_usecases.dart';
import '../theme/app_theme.dart';
import '../widgets/status_indicator.dart';
import '../../di/service_locator.dart';

/// Host detail screen: ping history, packet loss %, min/avg/max latency chart.
class HostDetailPage extends StatefulWidget {
  final Host host;

  const HostDetailPage({super.key, required this.host});

  @override
  State<HostDetailPage> createState() => _HostDetailPageState();
}

class _HostDetailPageState extends State<HostDetailPage> {
  final _timeFmt = DateFormat('HH:mm:ss');
  List<PingResult> _history = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final useCase = sl<GetPingHistoryUseCase>();
    final history = await useCase(widget.host.id, limit: 100);
    if (mounted) setState(() { _history = history; _loading = false; });
  }

  // ── Statistics ────────────────────────────────────────────────────────────

  int get _totalChecks => _history.length;

  int get _lostCount =>
      _history.where((r) => r.status == PingStatus.unreachable).length;

  double get _packetLoss =>
      _totalChecks == 0 ? 0 : (_lostCount / _totalChecks) * 100;

  List<PingResult> get _reachable =>
      _history.where((r) => r.latencyMs > 0).toList();

  int get _minLatency =>
      _reachable.isEmpty ? 0 : _reachable.map((r) => r.latencyMs).reduce((a, b) => a < b ? a : b);

  int get _maxLatency =>
      _reachable.isEmpty ? 0 : _reachable.map((r) => r.latencyMs).reduce((a, b) => a > b ? a : b);

  double get _avgLatency => _reachable.isEmpty
      ? 0
      : _reachable.map((r) => r.latencyMs).reduce((a, b) => a + b) /
          _reachable.length;

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.host.displayName)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _history.isEmpty
              ? const Center(
                  child: Text('No ping history yet.',
                      style: TextStyle(color: Colors.white54)))
              : RefreshIndicator(
                  onRefresh: _loadHistory,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _StatsCard(
                        totalChecks: _totalChecks,
                        lostCount: _lostCount,
                        packetLoss: _packetLoss,
                        minLatency: _minLatency,
                        avgLatency: _avgLatency,
                        maxLatency: _maxLatency,
                      ),
                      const SizedBox(height: 16),
                      if (_reachable.isNotEmpty) ...[
                        const Text('Latency history',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        SizedBox(height: 160, child: _LatencyChart(results: _reachable)),
                        const SizedBox(height: 16),
                      ],
                      const Text('Recent pings',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      ..._history.take(50).map((r) => _PingRow(
                            result: r,
                            timeFmt: _timeFmt,
                          )),
                    ],
                  ),
                ),
    );
  }
}

// ── Widgets ───────────────────────────────────────────────────────────────

class _StatsCard extends StatelessWidget {
  final int totalChecks, lostCount, minLatency, maxLatency;
  final double packetLoss, avgLatency;

  const _StatsCard({
    required this.totalChecks,
    required this.lostCount,
    required this.packetLoss,
    required this.minLatency,
    required this.avgLatency,
    required this.maxLatency,
  });

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Statistics',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Stat(label: 'Checks', value: '$totalChecks'),
                  _Stat(
                    label: 'Packet loss',
                    value: '${packetLoss.toStringAsFixed(1)}%',
                    color: packetLoss > 10
                        ? AppTheme.colorUnreachable
                        : AppTheme.colorAlive,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _Stat(label: 'Min', value: '$minLatency ms'),
                  _Stat(label: 'Avg', value: '${avgLatency.toStringAsFixed(1)} ms'),
                  _Stat(label: 'Max', value: '$maxLatency ms'),
                ],
              ),
            ],
          ),
        ),
      );
}

class _Stat extends StatelessWidget {
  final String label, value;
  final Color? color;
  const _Stat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style:
                    const TextStyle(fontSize: 11, color: Colors.white54)),
            const SizedBox(height: 2),
            Text(value,
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: color ?? Colors.white)),
          ],
        ),
      );
}

class _LatencyChart extends StatelessWidget {
  final List<PingResult> results;
  const _LatencyChart({required this.results});

  @override
  Widget build(BuildContext context) {
    // Show latest 40 points, newest on the right.
    final pts = results.reversed.take(40).toList().reversed.toList();
    final spots = pts.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.latencyMs.toDouble());
    }).toList();

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppTheme.colorAlive,
            barWidth: 2,
            dotData: FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppTheme.colorAlive.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _PingRow extends StatelessWidget {
  final PingResult result;
  final DateFormat timeFmt;
  const _PingRow({required this.result, required this.timeFmt});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text(timeFmt.format(result.timestamp),
                style:
                    const TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(width: 12),
            StatusIndicator(status: result.status),
            const Spacer(),
            Text(
              result.latencyMs > 0 ? '${result.latencyMs} ms' : '—',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(width: 8),
            Text(
              result.method,
              style:
                  const TextStyle(fontSize: 11, color: Colors.white38),
            ),
          ],
        ),
      );
}
