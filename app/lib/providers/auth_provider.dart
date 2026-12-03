import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/user.dart';
import '../services/api_service.dart';

final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

class AuthState {
  final User? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({this.user, this.isLoading = false, this.errorMessage});

  bool get isAuthenticated => user != null;
  bool get isPharmacist => user?.isPharmacist ?? false;
  bool get isClient => user?.isClient ?? false;

  AuthState copyWith({
    User? user,
    bool? isLoading,
    String? errorMessage,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _apiService;

  AuthNotifier(this._apiService) : super(const AuthState());

  /// Exercise 01: User Login via REST API
  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _apiService.login(email: email, password: password);
      state = state.copyWith(user: user, isLoading: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'An unexpected error occurred. Please try again.',
      );
      return false;
    }
  }

  /// Exercise 01: User Registration via REST API
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _apiService.register(
        name: name,
        email: email,
        password: password,
        role: role,
      );
      state = state.copyWith(user: user, isLoading: false, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Registration failed. Please try again.',
      );
      return false;
    }
  }

  /// Exercise 07: Update profile info (name, password, address, geo-location)
  Future<bool> updateProfile({
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    String? currentPassword,
    String? newPassword,
  }) async {
    final currentUser = state.user;
    if (currentUser == null) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _apiService.updateProfile(
        token: currentUser.token,
        name: name,
        address: address,
        latitude: latitude,
        longitude: longitude,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      state = state.copyWith(
        user: updated.copyWith(token: currentUser.token),
        isLoading: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update profile: $e',
      );
      return false;
    }
  }

  /// Exercise 07: Upload profile picture
  Future<bool> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    final currentUser = state.user;
    if (currentUser == null) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _apiService.uploadAvatar(
        token: currentUser.token,
        bytes: bytes,
        filename: filename,
      );
      state = state.copyWith(
        user: updated.copyWith(token: currentUser.token),
        isLoading: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to upload profile picture: $e',
      );
      return false;
    }
  }

  /// Exercise 07: Delete profile picture
  Future<bool> deleteAvatar() async {
    final currentUser = state.user;
    if (currentUser == null) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final updated = await _apiService.deleteAvatar(token: currentUser.token);
      state = state.copyWith(
        user: updated.copyWith(token: currentUser.token),
        isLoading: false,
        clearError: true,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to delete profile picture: $e',
      );
      return false;
    }
  }

  /// Exercise 08: Logout and revoke server-side session token
  void logout({bool all = false}) {
    final token = state.user?.token;
    if (token != null) {
      unawaited(_apiService.logout(token: token, all: all).catchError((_) {}));
    }
    state = const AuthState();
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void setMockUser(User user) {
    state = AuthState(user: user, isLoading: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  return AuthNotifier(apiService);
});
