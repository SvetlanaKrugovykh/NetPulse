import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../domain/entities/host.dart';
import '../../../domain/usecases/host_usecases.dart';
import '../../../services/network_scanner_service.dart';
import 'scanner_state.dart';

export 'scanner_state.dart';

/// Manages network scan lifecycle.
///
/// Battery note:
///   Scanning is user-initiated only. The BLoC cannot trigger a scan on its
///   own; it only responds to [ScanStarted] and [ScanCancelled] events.
class ScannerBloc extends Bloc<ScannerEvent, ScannerState> {
  final NetworkScannerService _scanner;
  final AddHostUseCase _addHost;

  ScannerBloc(this._scanner, this._addHost) : super(const ScannerIdle()) {
    on<ScanStarted>(_onScanStarted);
    on<ScanCancelled>(_onScanCancelled);
  }

  Future<void> _onScanStarted(
    ScanStarted event,
    Emitter<ScannerState> emit,
  ) async {
    // Request location permission (required for Wi-Fi info on Android 8+).
    final status = await Permission.location.request();
    if (!status.isGranted) {
      emit(
        const ScannerFailure(
          'Location permission is required to read Wi-Fi network information.',
        ),
      );
      return;
    }

    emit(const ScannerScanning(progress: 0.0));

    final deviceIp = await _scanner.getDeviceIp();
    if (deviceIp == null || deviceIp.isEmpty) {
      emit(
        const ScannerFailure(
          'Could not determine device IP. Make sure you are connected to Wi-Fi.',
        ),
      );
      return;
    }

    final hosts = await _scanner.scanSubnet(
      deviceIp: deviceIp,
      onProgress: (p) => emit(ScannerScanning(progress: p)),
    );

    // Sort by last octet for a natural order.
    hosts.sort((a, b) {
      final aOctet = int.tryParse(a.ip.split('.').last) ?? 0;
      final bOctet = int.tryParse(b.ip.split('.').last) ?? 0;
      return aOctet.compareTo(bOctet);
    });

    emit(ScannerSuccess(hosts));
  }

  void _onScanCancelled(ScanCancelled event, Emitter<ScannerState> emit) {
    emit(const ScannerIdle());
  }

  /// Convenience: add a host to the monitor list from scanner results.
  Future<void> addToMonitor(Host host) => _addHost(host);
}
