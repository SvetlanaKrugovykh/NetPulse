import 'package:equatable/equatable.dart';

import '../../../domain/entities/host.dart';

// ── Events ────────────────────────────────────────────────────────────────

abstract class ScannerEvent extends Equatable {
  const ScannerEvent();
  @override
  List<Object?> get props => [];
}

class ScanStarted extends ScannerEvent {
  const ScanStarted();
}

class ScanCancelled extends ScannerEvent {
  const ScanCancelled();
}

// ── States ────────────────────────────────────────────────────────────────

abstract class ScannerState extends Equatable {
  const ScannerState();
  @override
  List<Object?> get props => [];
}

class ScannerIdle extends ScannerState {
  const ScannerIdle();
}

class ScannerScanning extends ScannerState {
  final double progress;
  const ScannerScanning({this.progress = 0.0});
  @override
  List<Object?> get props => [progress];
}

class ScannerSuccess extends ScannerState {
  final List<Host> hosts;
  const ScannerSuccess(this.hosts);
  @override
  List<Object?> get props => [hosts];
}

class ScannerFailure extends ScannerState {
  final String message;
  const ScannerFailure(this.message);
  @override
  List<Object?> get props => [message];
}
