import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Platform channel bridge to native certificate pinning code.
///
/// ╔══════════════════════════════════════════════════════════════════════════╗
/// ║  INTERVIEW TALKING POINT — NATIVE PLATFORM CHANNELS                   ║
/// ║                                                                        ║
/// ║  "When have you written Swift/Kotlin for Flutter?"                     ║
/// ║                                                                        ║
/// ║  This is a real MethodChannel, NOT a wrapped plugin. The native side:  ║
/// ║  • iOS: CertPinning.swift uses URLSessionDelegate for SPKI pinning    ║
/// ║  • Android: CertPinning.kt uses OkHttp CertificatePinner             ║
/// ║                                                                        ║
/// ║  Why native-level pinning instead of Dart-level?                       ║
/// ║  • TLS handshake validation happens BEFORE any response data reaches  ║
/// ║    Dart code. A Dart-level check would still receive the (potentially  ║
/// ║    MITM-proxied) response before validating — the attacker already     ║
/// ║    has the plaintext request.                                          ║
/// ║  • Native pinning runs inside the OS's TLS stack, which is hardened   ║
/// ║    and audited. Custom Dart TLS implementations are not.              ║
/// ╚══════════════════════════════════════════════════════════════════════════╝
@lazySingleton
class NativeSecurityChannel {
  static const _channel = MethodChannel('com.demo.fintechsync/security');

  /// Verify a server's SSL certificate via native SPKI pinning.
  ///
  /// Returns `true` if the server's public key hash matches our pinned hashes.
  /// Returns `false` if the certificate doesn't match (potential MITM attack).
  /// Throws a `PlatformException` if the native code encounters an error.
  Future<bool> verifyCertificate(String host) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'verifyCertificate',
        {'host': host},
      );
      return result ?? false;
    } on PlatformException catch (_) {
      // Log the error but don't crash — fail closed (reject the connection)
      //
      // [Interview note — Fail Closed vs Fail Open]:
      // In security, always "fail closed": if we can't verify the cert,
      // reject the connection rather than allowing it through.
      // "Fail open" (allow on error) defeats the purpose of pinning.
      return false;
    }
  }

  /// Check if certificate pinning is available on this platform.
  Future<bool> isPinningAvailable() async {
    try {
      final result = await _channel.invokeMethod<bool>('isPinningAvailable');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}
