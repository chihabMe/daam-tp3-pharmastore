import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  final String languageCode; // 'en', 'fr', 'ar'
  final ThemeMode themeMode;
  final List<String> searchHistory;
  final bool isLoaded;

  const SettingsState({
    this.languageCode = 'en',
    this.themeMode = ThemeMode.light,
    this.searchHistory = const [],
    this.isLoaded = false,
  });

  bool get isDarkMode => themeMode == ThemeMode.dark;

  SettingsState copyWith({
    String? languageCode,
    ThemeMode? themeMode,
    List<String>? searchHistory,
    bool? isLoaded,
  }) {
    return SettingsState(
      languageCode: languageCode ?? this.languageCode,
      themeMode: themeMode ?? this.themeMode,
      searchHistory: searchHistory ?? this.searchHistory,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

/// Exercise 06: Parameters & Persistence
/// - Language selection & Dark/Light mode persisted in SharedPreferences
/// - Search bar inputs persisted in FlutterSecureStorage
class SettingsNotifier extends StateNotifier<SettingsState> {
  static const _langKey = 'pharmastore_language_code';
  static const _darkModeKey = 'pharmastore_dark_mode';
  static const _secureSearchKey = 'pharmastore_secure_search_history';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  SettingsNotifier() : super(const SettingsState()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    String lang = 'en';
    ThemeMode mode = ThemeMode.light;
    List<String> history = const [];

    try {
      final prefs = await SharedPreferences.getInstance();
      lang = prefs.getString(_langKey) ?? 'en';
      final isDark = prefs.getBool(_darkModeKey) ?? false;
      mode = isDark ? ThemeMode.dark : ThemeMode.light;
    } catch (_) {
      // Safe fallback in headless tests without SharedPreferences plugin
    }

    try {
      final raw = await _secureStorage.read(key: _secureSearchKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          history = decoded.map((e) => e.toString()).toList();
        }
      }
    } catch (_) {
      // Safe fallback when secure storage keyring isn't available in tests
    }

    state = SettingsState(
      languageCode: lang,
      themeMode: mode,
      searchHistory: history,
      isLoaded: true,
    );
  }

  Future<void> setLanguage(String code) async {
    state = state.copyWith(languageCode: code);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_langKey, code);
    } catch (_) {}
  }

  Future<void> setDarkMode(bool enabled) async {
    final mode = enabled ? ThemeMode.dark : ThemeMode.light;
    state = state.copyWith(themeMode: mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModeKey, enabled);
    } catch (_) {}
  }

  /// Exercise 06: Save what the user entered in search bars to flutter_secure_storage
  Future<void> saveSearchTerm(String query) async {
    final cleaned = query.trim();
    if (cleaned.isEmpty) return;

    final updated = [
      cleaned,
      ...state.searchHistory.where(
        (item) => item.toLowerCase() != cleaned.toLowerCase(),
      ),
    ].take(10).toList();

    state = state.copyWith(searchHistory: updated);
    try {
      await _secureStorage.write(
        key: _secureSearchKey,
        value: jsonEncode(updated),
      );
    } catch (_) {}
  }

  Future<void> removeSearchTerm(String query) async {
    final updated = state.searchHistory
        .where((item) => item != query)
        .toList();
    state = state.copyWith(searchHistory: updated);
    try {
      await _secureStorage.write(
        key: _secureSearchKey,
        value: jsonEncode(updated),
      );
    } catch (_) {}
  }

  Future<void> clearSearchHistory() async {
    state = state.copyWith(searchHistory: const []);
    try {
      await _secureStorage.delete(key: _secureSearchKey);
    } catch (_) {}
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>(
      (ref) => SettingsNotifier(),
    );
