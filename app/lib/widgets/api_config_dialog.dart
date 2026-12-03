import 'package:flutter/material.dart';
import '../services/api_config.dart';
import '../services/api_service.dart';

class ApiConfigDialog extends StatefulWidget {
  const ApiConfigDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const ApiConfigDialog(),
    );
  }

  @override
  State<ApiConfigDialog> createState() => _ApiConfigDialogState();
}

class _ApiConfigDialogState extends State<ApiConfigDialog> {
  final _config = ApiConfig();
  final _apiService = ApiService();
  late final TextEditingController _urlController;
  late bool _useMock;
  bool _isChecking = false;
  bool? _isHealthy;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: _config.baseUrl);
    _useMock = _config.useMockMode;
    _testConnection();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isChecking = true;
    });
    final ok = await _apiService.checkHealth(baseUrl: _urlController.text);
    if (mounted) {
      setState(() {
        _isHealthy = ok;
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: const [
          Icon(Icons.dns_rounded, size: 22, color: Color(0xFF0D9488)),
          SizedBox(width: 10),
          Text(
            'REST API Configuration',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set the backend URL or toggle offline Mock API mode for testing without a running server.',
              style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _urlController,
              onChanged: (_) => setState(() => _isHealthy = null),
              decoration: InputDecoration(
                labelText: 'Base URL',
                hintText: 'https://127.0.0.1:8443',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                suffixIcon: IconButton(
                  icon: _isChecking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh, size: 20),
                  onPressed: _testConnection,
                  tooltip: 'Test Connection',
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                ActionChip(
                  label: const Text(
                    'HTTPS :8443 (Local)',
                    style: TextStyle(fontSize: 11),
                  ),
                  onPressed: () {
                    _urlController.text = 'https://127.0.0.1:8443';
                    _testConnection();
                  },
                ),
                ActionChip(
                  label: const Text(
                    'HTTP :8000 (Local)',
                    style: TextStyle(fontSize: 11),
                  ),
                  onPressed: () {
                    _urlController.text = 'http://127.0.0.1:8000';
                    _testConnection();
                  },
                ),
                ActionChip(
                  label: const Text(
                    'LAN HTTPS (${ApiConfig.lanIp}:8443)',
                    style: TextStyle(fontSize: 11),
                  ),
                  onPressed: () {
                    _urlController.text = 'https://${ApiConfig.lanIp}:8443';
                    _testConnection();
                  },
                ),
                ActionChip(
                  label: const Text(
                    'LAN HTTP (${ApiConfig.lanIp}:8000)',
                    style: TextStyle(fontSize: 11),
                  ),
                  onPressed: () {
                    _urlController.text = 'http://${ApiConfig.lanIp}:8000';
                    _testConnection();
                  },
                ),
                ActionChip(
                  label: const Text(
                    'Emulator (10.0.2.2:8443)',
                    style: TextStyle(fontSize: 11),
                  ),
                  onPressed: () {
                    _urlController.text = 'https://10.0.2.2:8443';
                    _testConnection();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _isHealthy == true
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isHealthy == true
                      ? const Color(0xFFA7F3D0)
                      : const Color(0xFFFECACA),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isHealthy == true
                        ? Icons.check_circle
                        : Icons.error_outline,
                    size: 16,
                    color: _isHealthy == true
                        ? const Color(0xFF059669)
                        : const Color(0xFFDC2626),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isHealthy == true
                          ? 'Server Online (Responding 200 OK)'
                          : 'Server unreachable · verify Django backend on 8000/8443',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isHealthy == true
                            ? const Color(0xFF065F46)
                            : const Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'In-Memory Mock Mode',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Simulate REST API locally without starting the server',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              value: _useMock,
              activeThumbColor: const Color(0xFF0D9488),
              onChanged: (val) {
                setState(() {
                  _useMock = val;
                });
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0D9488),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            _config.setBaseUrl(_urlController.text);
            _config.setMockMode(_useMock);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  _useMock
                      ? 'Switched to In-Memory Mock API'
                      : 'REST API URL saved: ${_config.baseUrl}',
                ),
                backgroundColor: const Color(0xFF0D9488),
              ),
            );
          },
          child: const Text('Save Settings'),
        ),
      ],
    );
  }
}
