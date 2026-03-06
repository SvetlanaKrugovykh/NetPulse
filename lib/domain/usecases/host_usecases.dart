import '../entities/host.dart';
import '../repositories/host_repository.dart';

/// Adds a discovered host to the persisted monitor list.
class AddHostUseCase {
  final HostRepository _repository;
  AddHostUseCase(this._repository);

  Future<void> call(Host host) => _repository.addHost(host);
}

/// Removes a host from the monitor list.
class RemoveHostUseCase {
  final HostRepository _repository;
  RemoveHostUseCase(this._repository);

  Future<void> call(String hostId) => _repository.removeHost(hostId);
}

/// Fetches all monitored hosts.
class GetMonitoredHostsUseCase {
  final HostRepository _repository;
  GetMonitoredHostsUseCase(this._repository);

  Future<List<Host>> call() => _repository.getMonitoredHosts();
}
