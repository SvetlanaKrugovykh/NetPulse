import 'package:get_it/get_it.dart';

import '../data/datasources/database_helper.dart';
import '../data/repositories/host_repository_impl.dart';
import '../domain/repositories/host_repository.dart';
import '../domain/usecases/host_usecases.dart';
import '../domain/usecases/ping_usecases.dart';
import '../services/background_service.dart';
import '../services/monitor_service.dart';
import '../services/network_scanner_service.dart';
import '../services/ping_service.dart';
import '../presentation/blocs/monitor/monitor_bloc.dart';
import '../presentation/blocs/scanner/scanner_bloc.dart';

/// Global service locator.
final sl = GetIt.instance;

/// Registers all dependencies.
/// Called once in [main] before [runApp].
void setupDependencies() {
  // ── Infrastructure ───────────────────────────────────────────────────────
  sl.registerSingleton<DatabaseHelper>(DatabaseHelper.instance);

  // ── Repository ───────────────────────────────────────────────────────────
  sl.registerSingleton<HostRepository>(
    HostRepositoryImpl(sl()),
  );

  // ── Use cases ────────────────────────────────────────────────────────────
  sl.registerFactory(() => AddHostUseCase(sl()));
  sl.registerFactory(() => RemoveHostUseCase(sl()));
  sl.registerFactory(() => GetMonitoredHostsUseCase(sl()));
  sl.registerFactory(() => SavePingResultUseCase(sl()));
  sl.registerFactory(() => GetPingHistoryUseCase(sl()));

  // ── Services ─────────────────────────────────────────────────────────────
  sl.registerSingleton<PingService>(PingService());
  sl.registerSingleton<NetworkScannerService>(NetworkScannerService());
  sl.registerSingleton<BackgroundService>(BackgroundService.instance);

  // MonitorService is a singleton because it holds the active Timer.
  sl.registerSingleton<MonitorService>(
    MonitorService(sl(), sl()),
  );

  // ── BloCs ────────────────────────────────────────────────────────────────
  // Registered as factories so each widget tree gets a fresh instance if needed.
  sl.registerFactory<ScannerBloc>(() => ScannerBloc(sl(), sl()));
  sl.registerFactory<MonitorBloc>(
    () => MonitorBloc(sl(), sl(), sl(), sl()),
  );
}
