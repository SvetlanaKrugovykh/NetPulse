import '../entities/ping_result.dart';
import '../repositories/host_repository.dart';

/// Persists a single ping result and prunes old records for the host.
class SavePingResultUseCase {
  final HostRepository _repository;
  final int keepLatest;

  SavePingResultUseCase(this._repository, {this.keepLatest = 500});

  Future<void> call(PingResult result) async {
    await _repository.savePingResult(result);
    // Prune after every save to prevent unbounded DB growth.
    // This is cheap because SQLite handles it in a single DELETE WHERE.
    await _repository.pruneHistory(result.hostId, keepLatest: keepLatest);
  }
}

/// Loads ping history for the host detail screen.
class GetPingHistoryUseCase {
  final HostRepository _repository;
  GetPingHistoryUseCase(this._repository);

  Future<List<PingResult>> call(String hostId, {int limit = 100}) =>
      _repository.getPingHistory(hostId, limit: limit);
}
