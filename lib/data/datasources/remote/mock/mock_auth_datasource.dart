import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../models/user_model.dart';

/// Mock auth datasource for development.
@Named('mock')
@lazySingleton
class MockAuthDatasource {
  final _uuid = const Uuid();
  UserModel? _currentUser;
  final _authStateController = StreamController<UserModel?>.broadcast();

  /// Simulate email/password sign-in.
  Future<UserModel> signInWithEmail(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));

    // Accept any non-empty credentials for demo
    if (email.isEmpty || password.isEmpty) {
      throw Exception('Email and password are required');
    }

    _currentUser = UserModel(
      id: _uuid.v4(),
      email: email,
      displayName: email.split('@').first,
      authProvider: 'email',
    );

    _authStateController.add(_currentUser);
    return _currentUser!;
  }

  /// Simulate Google sign-in.
  Future<UserModel> signInWithGoogle() async {
    await Future.delayed(const Duration(milliseconds: 1200));

    _currentUser = UserModel(
      id: _uuid.v4(),
      email: 'demo.user@gmail.com',
      displayName: 'Demo User',
      photoUrl:
          'https://ui-avatars.com/api/?name=Demo+User&background=00D09E&color=fff',
      authProvider: 'google',
    );

    _authStateController.add(_currentUser);
    return _currentUser!;
  }

  /// Simulate anonymous sign-in.
  Future<UserModel> signInAnonymously() async {
    await Future.delayed(const Duration(milliseconds: 500));

    _currentUser = UserModel(
      id: _uuid.v4(),
      displayName: 'Guest User',
      authProvider: 'anonymous',
      isAnonymous: true,
    );

    _authStateController.add(_currentUser);
    return _currentUser!;
  }

  /// Simulate upgrading anonymous to full account.
  Future<UserModel> upgradeAnonymous(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 800));

    if (_currentUser == null || !_currentUser!.isAnonymous) {
      throw Exception('No anonymous user to upgrade');
    }

    _currentUser = _currentUser!.copyWith(
      email: email,
      displayName: email.split('@').first,
      authProvider: 'email',
      isAnonymous: false,
    );

    _authStateController.add(_currentUser);
    return _currentUser!;
  }

  /// Simulate sign out.
  Future<void> signOut() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _currentUser = null;
    _authStateController.add(null);
  }

  /// Watch auth state changes.
  Stream<UserModel?> watchAuthState() => _authStateController.stream;

  /// Get current user.
  UserModel? getCurrentUser() => _currentUser;

  /// Simulate token refresh.
  Future<String> refreshToken() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return 'mock_token_${DateTime.now().millisecondsSinceEpoch}';
  }

  void dispose() {
    _authStateController.close();
  }
}
