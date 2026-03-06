import 'package:equatable/equatable.dart';

/// A host discovered on the local network or manually added by the user.
class Host extends Equatable {
  final String id;          // UUID - stable across app restarts
  final String ip;          // e.g. "192.168.1.10"
  final String? hostname;   // reverse-DNS name (null if not resolvable)
  final bool isMonitored;   // true when the user added it to the monitor list
  final DateTime? addedAt;  // when it was added to the monitor list

  const Host({
    required this.id,
    required this.ip,
    this.hostname,
    this.isMonitored = false,
    this.addedAt,
  });

  /// Display name: prefer hostname, fall back to IP.
  String get displayName => (hostname != null && hostname!.isNotEmpty && hostname != ip)
      ? hostname!
      : ip;

  Host copyWith({
    String? id,
    String? ip,
    String? hostname,
    bool? isMonitored,
    DateTime? addedAt,
  }) =>
      Host(
        id: id ?? this.id,
        ip: ip ?? this.ip,
        hostname: hostname ?? this.hostname,
        isMonitored: isMonitored ?? this.isMonitored,
        addedAt: addedAt ?? this.addedAt,
      );

  @override
  List<Object?> get props => [id, ip, hostname, isMonitored, addedAt];
}
