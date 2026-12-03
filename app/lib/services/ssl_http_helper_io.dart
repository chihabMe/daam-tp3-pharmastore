import 'dart:io';
import 'package:flutter/services.dart';

class _PharmaHttpOverrides extends HttpOverrides {
  final SecurityContext? _context;
  _PharmaHttpOverrides(this._context);

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(_context ?? context);
    // Allow our self-signed local SAN certificate even if accessed via an arbitrary LAN IP
    client.badCertificateCallback =
        (X509Certificate cert, String host, int port) {
          return cert.subject.contains('pharmastore.local') ||
              cert.issuer.contains('Constantine 2 University');
        };
    return client;
  }
}

/// Exercise 08: Loads the generated SSL certificate from assets/certs/pharmastore.crt
/// and configures HttpOverrides so HTTPS requests to the local Django server succeed.
Future<void> configureSslCertificate() async {
  try {
    final certBytes = await rootBundle.load('assets/certs/pharmastore.crt');
    final context = SecurityContext.defaultContext;
    context.setTrustedCertificatesBytes(certBytes.buffer.asUint8List());
    HttpOverrides.global = _PharmaHttpOverrides(context);
  } catch (_) {
    // Fallback if certificate already trusted or running in unit test
    HttpOverrides.global = _PharmaHttpOverrides(null);
  }
}
