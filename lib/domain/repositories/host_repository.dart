import '../entities/host.dart';
import '../entities/ping_result.dart';

/// Contract for all host/ping data operations.
/// The implementation lives in the data layer (SQLite).
abstract class HostRepository {
  // ── Monitored hosts ──────────────────────────────────────────────────────

  /// Returns all hosts that the user added to the monitor list.
  Future<List<Host>> getMonitoredHosts();

  /// Adds a host to the monitor list (persists to DB).
  Future<void> addHost(Host host);

  /// Removes a host from the monitor list and deletes its ping history.
  Future<void> removeHost(String hostId);

  // ── Ping history ─────────────────────────────────────────────────────────

  /// Saves a ping result to the database.
  Future<void> savePingResult(PingResult result);

  /// Returns the last [limit] ping results for a given host, newest first.
  Future<List<PingResult>> getPingHistory(String hostId, {int limit = 100});

  /// Deletes ping records older than [before] for a given host.
  /// Called periodically to prevent unbounded DB growth.
  Future<void> pruneHistory(String hostId, {required int keepLatest});
}
