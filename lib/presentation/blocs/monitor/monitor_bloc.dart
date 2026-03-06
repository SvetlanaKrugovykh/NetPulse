import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/ping_result.dart';
import '../../../domain/usecases/host_usecases.dart';
import '../../../services/background_service.dart';
import '../../../services/monitor_service.dart';
import 'monitor_state.dart';

export 'monitor_state.dart';

/// Coordinates host monitoring.
///
/// Receives [MonitorResultsUpdated] from [MonitorService] callbacks and
/// distributes the latest [PingResult]s to the UI.
///
/// Battery note:
///   - Starts [MonitorService] lazily on first [MonitorStarted] event.
///   - Stops the service when the host list is empty or user pauses.
class MonitorBloc extends Bloc<MonitorEvent, MonitorState> {
  final GetMonitoredHostsUseCase _getHosts;
  final RemoveHostUseCase _removeHost;
  final MonitorService _monitorService;
  final BackgroundService _bgService;

  MonitorBloc(
    this._getHosts,
    this._removeHost,
    this._monitorService,
    this._bgService,
  ) : super(const MonitorState()) {
    on<MonitorStarted>(_onStarted);
    on<MonitorStopped>(_onStopped);
    on<MonitorHostRemoved>(_onHostRemoved);
    on<MonitorResultsUpdated>(_onResultsUpdated);
    on<MonitorBackgroundToggled>(_onBackgroundToggled);
  }

  // ── Handlers ──────────────────────────────────────────────────────────────

  Future<void> _onStarted(
    MonitorStarted event,
    Emitter<MonitorState> emit,
  ) async {
    final hosts = await _getHosts();
    emit(state.copyWith(hosts: hosts, isMonitoring: true));

    _monitorService.updateHosts(hosts);
    _monitorService.onRoundComplete = (results) {
      add(MonitorResultsUpdated(results));
    };
    _monitorService.start();
  }

  Future<void> _onStopped(
    MonitorStopped event,
    Emitter<MonitorState> emit,
  ) async {
    _monitorService.stop();
    emit(state.copyWith(isMonitoring: false));
  }

  Future<void> _onHostRemoved(
    MonitorHostRemoved event,
    Emitter<MonitorState> emit,
  ) async {
    await _removeHost(event.hostId);
    final updatedHosts = state.hosts
        .where((h) => h.id != event.hostId)
        .toList();
    final updatedResults = Map<String, PingResult>.from(state.latestResults)
      ..remove(event.hostId);

    emit(state.copyWith(hosts: updatedHosts, latestResults: updatedResults));
    _monitorService.updateHosts(updatedHosts);
  }

  void _onResultsUpdated(
    MonitorResultsUpdated event,
    Emitter<MonitorState> emit,
  ) {
    final updated = Map<String, PingResult>.from(state.latestResults);
    for (final r in event.results) {
      updated[r.hostId] = r;
    }
    emit(state.copyWith(latestResults: updated));
  }

  Future<void> _onBackgroundToggled(
    MonitorBackgroundToggled event,
    Emitter<MonitorState> emit,
  ) async {
    if (event.enabled) {
      await _bgService.startService();
    } else {
      await _bgService.stopService();
    }
    emit(state.copyWith(isBackgroundEnabled: event.enabled));
  }

  @override
  Future<void> close() {
    _monitorService.stop();
    return super.close();
  }
}
