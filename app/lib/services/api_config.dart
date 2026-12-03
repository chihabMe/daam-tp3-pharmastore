import 'package:flutter/foundation.dart';

class ApiConfig {
  static final ApiConfig _instance = ApiConfig._internal();
  factory ApiConfig() => _instance;
  ApiConfig._internal() {
    _baseUrl = _resolveInitialBaseUrl();
  }

  static const _configuredUrl = String.fromEnvironment('PHARMA_API_URL');
  static const String lanIp = '10.153.110.68';

  late String _baseUrl;
  bool _useMockMode = false;

  static String _resolveInitialBaseUrl() {
    if (_configuredUrl.isNotEmpty) {
      return _configuredUrl;
    }
    if (kIsWeb) {
      // On Flutter Web, automatically talk to the same host/scheme serving /app/
      final origin = Uri.base.origin;
      if (origin.startsWith('http')) {
        return origin;
      }
      return 'http://127.0.0.1:8000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Physical Android phones on LAN can reach lanIp:8443; emulators can use 10.0.2.2:8443
      return 'https://$lanIp:8443';
    }
    // Linux/Desktop defaults to local HTTPS server secured with generated SSL cert (Exercise 08)
    return 'https://127.0.0.1:8443';
  }

  String get baseUrl => _baseUrl;
  bool get useMockMode => _useMockMode;
  bool get isHttps => _baseUrl.toLowerCase().startsWith('https://');

  void setBaseUrl(String url) {
    var trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    _baseUrl = trimmed;
  }

  void setMockMode(bool enabled) {
    _useMockMode = enabled;
  }
}
