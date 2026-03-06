import 'package:equatable/equatable.dart';

import '../../../domain/entities/host.dart';
import '../../../domain/entities/ping_result.dart';

// ── Events ────────────────────────────────────────────────────────────────

abstract class MonitorEvent extends Equatable {
  const MonitorEvent();
  @override
  List<Object?> get props => [];
}

class MonitorStarted extends MonitorEvent {
  const MonitorStarted();
}

class MonitorStopped extends MonitorEvent {
  const MonitorStopped();
}

class MonitorHostRemoved extends MonitorEvent {
  final String hostId;
  const MonitorHostRemoved(this.hostId);
  @override
  List<Object?> get props => [hostId];
}

class MonitorResultsUpdated extends MonitorEvent {
  final List<PingResult> results;
  const MonitorResultsUpdated(this.results);
  @override
  List<Object?> get props => [results];
}

class MonitorBackgroundToggled extends MonitorEvent {
  final bool enabled;
  const MonitorBackgroundToggled({required this.enabled});
  @override
  List<Object?> get props => [enabled];
}

// ── State ─────────────────────────────────────────────────────────────────

class MonitorState extends Equatable {
  final List<Host> hosts;
  final Map<String, PingResult> latestResults;
  final bool isMonitoring;
  final bool isBackgroundEnabled;

  const MonitorState({
    this.hosts = const [],
    this.latestResults = const {},
    this.isMonitoring = false,
    this.isBackgroundEnabled = false,
  });

  MonitorState copyWith({
    List<Host>? hosts,
    Map<String, PingResult>? latestResults,
    bool? isMonitoring,
    bool? isBackgroundEnabled,
  }) =>
      MonitorState(
        hosts: hosts ?? this.hosts,
        latestResults: latestResults ?? this.latestResults,
        isMonitoring: isMonitoring ?? this.isMonitoring,
        isBackgroundEnabled: isBackgroundEnabled ?? this.isBackgroundEnabled,
      );

  @override
  List<Object?> get props =>
      [hosts, latestResults, isMonitoring, isBackgroundEnabled];
}
