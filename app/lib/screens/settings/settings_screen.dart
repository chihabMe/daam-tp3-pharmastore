import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/settings_provider.dart';
import '../profile/profile_screen.dart';
import '../profile/sessions_screen.dart';

/// Exercise 06: Parameters Screen
/// - Language selection (persisted in SharedPreferences)
/// - Dark / Light mode (persisted in SharedPreferences)
/// - Saved search bar queries (persisted in FlutterSecureStorage)
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final s = AppStrings(settings.languageCode);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.get('settings'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Language Selection Card
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.translate, color: Color(0xFF0D9488)),
                        const SizedBox(width: 10),
                        Text(
                          s.get('language'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.get('language_subtitle'),
                      style: const TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('English')),
                        ButtonSegment(value: 'fr', label: Text('Français')),
                        ButtonSegment(value: 'ar', label: Text('العربية')),
                      ],
                      selected: {settings.languageCode},
                      onSelectionChanged: (sel) {
                        notifier.setLanguage(sel.first);
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Dark / Light Mode Card
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: SwitchListTile(
                secondary: Icon(
                  settings.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: const Color(0xFF0D9488),
                ),
                title: Text(
                  s.get('dark_mode'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  s.get('dark_mode_subtitle'),
                  style: const TextStyle(fontSize: 13),
                ),
                value: settings.isDarkMode,
                onChanged: (val) => notifier.setDarkMode(val),
              ),
            ),

            const SizedBox(height: 14),

            // Saved Searches (FlutterSecureStorage)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lock_outline,
                              color: Color(0xFF0D9488),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.get('secure_searches'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        if (settings.searchHistory.isNotEmpty)
                          TextButton(
                            onPressed: notifier.clearSearchHistory,
                            child: Text(s.get('clear_all')),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.get('secure_searches_subtitle'),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 12),
                    if (settings.searchHistory.isEmpty)
                      Text(
                        s.get('no_saved_searches'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: settings.searchHistory.map((term) {
                          return InputChip(
                            avatar: const Icon(Icons.history, size: 16),
                            label: Text(term),
                            onDeleted: () => notifier.removeSearchTerm(term),
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Shortcuts to Exercise 07 (Profile) and Exercise 08 (Security & Sessions)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const FaIcon(
                      FontAwesomeIcons.userPen,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                    title: Text(
                      s.get('profile'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Modify name, password, map address & photo',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const FaIcon(
                      FontAwesomeIcons.shieldHalved,
                      size: 18,
                      color: Color(0xFF059669),
                    ),
                    title: Text(
                      s.get('security_sessions'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Active tokens, sessions & SSL/TLS status',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SessionsScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
