/// Domain-level failures - used in repository return types.
library;

abstract class AppFailure {
  final String message;
  const AppFailure(this.message);

  @override
  String toString() => '$runtimeType($message)';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.message);
}

class DatabaseFailure extends AppFailure {
  const DatabaseFailure(super.message);
}

class PermissionFailure extends AppFailure {
  const PermissionFailure(super.message);
}

class ScanFailure extends AppFailure {
  const ScanFailure(super.message);
}
