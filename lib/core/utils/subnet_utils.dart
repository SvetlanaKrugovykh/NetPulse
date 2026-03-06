/// Utility helpers for network address calculations.
library;

class SubnetUtils {
  SubnetUtils._();

  /// Extracts the /24 subnet prefix from an IP address string.
  ///
  /// Examples:
  ///   "192.168.1.100" → "192.168.1"
  ///   "10.0.0.50"     → "10.0.0"
  ///
  /// Returns null if the address is malformed.
  static String? subnetPrefix(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return null;
    return '${parts[0]}.${parts[1]}.${parts[2]}';
  }

  /// Checks whether an IP string is a valid IPv4 address.
  static bool isValidIpv4(String ip) {
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    return parts.every((p) {
      final n = int.tryParse(p);
      return n != null && n >= 0 && n <= 255;
    });
  }
}
