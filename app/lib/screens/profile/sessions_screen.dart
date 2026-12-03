import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_config.dart';
import '../auth/login_screen.dart';

/// Exercise 08: Security, Active Sessions, Token Management & SSL Status
class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  late Future<List<Map<String, dynamic>>> _sessionsFuture;

  @override
  void initState() {
    super.initState();
    _sessionsFuture = _loadSessions();
  }

  Future<List<Map<String, dynamic>>> _loadSessions() {
    final token = ref.read(authProvider).user?.token ?? '';
    return ref.read(apiServiceProvider).getSessions(token: token);
  }

  void _refresh() {
    setState(() {
      _sessionsFuture = _loadSessions();
    });
  }

  Future<void> _revokeSession(int id) async {
    final token = ref.read(authProvider).user?.token ?? '';
    try {
      await ref
          .read(apiServiceProvider)
          .revokeSession(token: token, sessionId: id);
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Session #$id revoked')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ApiConfig();
    final isHttps = config.isHttps;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Security & Sessions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: 'Refresh Sessions',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Security Checklist Banner (Exercise 08)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isHttps
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isHttps
                      ? const Color(0xFFA7F3D0)
                      : const Color(0xFFFDE68A),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isHttps ? Icons.lock : Icons.lock_open,
                        color: isHttps
                            ? const Color(0xFF059669)
                            : const Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isHttps
                              ? 'HTTPS / SSL Certificate Active'
                              : 'Connected over HTTP (${config.baseUrl})',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: isHttps
                                ? const Color(0xFF065F46)
                                : const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '• Prepared SQL statements & 20-row search limit\n'
                    '• PBKDF2-SHA256 password hashing\n'
                    '• Server-side session & token revocation\n'
                    '• Self-signed SSL/TLS certificate (port 8443)',
                    style: TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF334155)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Your Server Sessions',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                TextButton.icon(
                  onPressed: () {
                    ref.read(authProvider.notifier).logout(all: true);
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout, size: 16, color: Color(0xFFDC2626)),
                  label: const Text(
                    'Logout All Devices',
                    style: TextStyle(color: Color(0xFFDC2626)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            FutureBuilder<List<Map<String, dynamic>>>(
              future: _sessionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snapshot.hasError) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(snapshot.error.toString()),
                    ),
                  );
                }
                final sessions = snapshot.data ?? [];
                if (sessions.isEmpty) {
                  return const Text('No session history found.');
                }
                return Column(
                  children: sessions.map((session) {
                    final active = session['is_active'] == true;
                    final isCurrent = session['is_current'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ListTile(
                        leading: Icon(
                          active ? Icons.devices : Icons.block,
                          color: active
                              ? const Color(0xFF0D9488)
                              : Colors.grey,
                        ),
                        title: Row(
                          children: [
                            Text(
                              'Token ${session['token_preview']}',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (isCurrent) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFCCFBF1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'CURRENT',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F766E),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${session['device_info']} • IP: ${session['ip_address'] ?? 'local'}\nStatus: ${active ? 'Active' : 'Revoked'}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        isThreeLine: true,
                        trailing: active && !isCurrent
                            ? IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Color(0xFFDC2626),
                                ),
                                tooltip: 'Revoke Session',
                                onPressed: () =>
                                    _revokeSession(session['id'] as int),
                              )
                            : null,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
