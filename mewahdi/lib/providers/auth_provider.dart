import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../core/constants/app_constants.dart';

enum AuthStatus {
  loading,
  authenticated,
  emailUnverified,
  unauthenticated,
}

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();

  AuthStatus _status = AuthStatus.loading;
  UserModel? _user;
  String? _error;
  String? _rawErrorCode;
  bool _isLoading = false;

  // 1. ADD THIS FLAG to control concurrency
  bool _isAuthenticatingManually = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get error => _error;
  String? get rawErrorCode => _rawErrorCode;
  bool get isLoading => _isLoading;

  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get hasRole => _user?.role.isNotEmpty ?? false;

  void init() {
    _authService.authStateChanges.listen((firebaseUser) async {
      // 2. STOP THE STREAM if a button press is already handling the login
      if (_isAuthenticatingManually) return;

      if (firebaseUser == null) {
        if (_status != AuthStatus.unauthenticated) {
          _status = AuthStatus.unauthenticated;
          _user = null;
          notifyListeners();
        }
        return;
      }

      if (!firebaseUser.emailVerified) {
        if (_status != AuthStatus.emailUnverified) {
          _status = AuthStatus.emailUnverified;
          notifyListeners();
        }
        return;
      }

      // 3. IDEMPOTENT CHECK: Skip if already loaded
      if (_status == AuthStatus.authenticated &&
          _user?.uid == firebaseUser.uid) {
        return;
      }

      _status = AuthStatus.loading;
      notifyListeners();

      await _loadUser(firebaseUser);

      _status = AuthStatus.authenticated;
      notifyListeners();
    });
  }

  Future<void> _loadUser(User firebaseUser) async {
    try {
      final loaded = await _firestoreService.getUser(firebaseUser.uid);

      if (loaded != null) {
        _user = loaded;
      } else {
        _user = UserModel.newUser(
          uid: firebaseUser.uid,
          name: firebaseUser.displayName ?? '',
          email: firebaseUser.email ?? '',
          username: '',
        );
      }
    } catch (e) {
      debugPrint('_loadUser error: $e');
    }
  }

  Future<void> reloadUser() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;
    await _loadUser(firebaseUser);
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearErrors();
    _isAuthenticatingManually = true;

    try {
      final cred = await _authService.signInWithEmail(
        email: email,
        password: password,
      );

      // Instantly sync state so the UI routes correctly BEFORE the stream fires
      if (cred.user != null) {
        if (!cred.user!.emailVerified) {
          _status = AuthStatus.emailUnverified;
        } else {
          _status = AuthStatus.loading;
          notifyListeners();
          await _loadUser(cred.user!);
          _status = AuthStatus.authenticated;
        }
        notifyListeners();
      }

      return true;
    } on FirebaseAuthException catch (e) {
      _rawErrorCode = e.code;
      _error = e.message;
      return false;
    } catch (e) {
      _rawErrorCode = 'unknown';
      _error = e.toString();
      return false;
    } finally {
      _isAuthenticatingManually = false;
      _setLoading(false);
    }
  }

  Future<bool> signInWithGoogle() async {
    _setLoading(true);
    _clearErrors();
    _isAuthenticatingManually = true;

    try {
      final cred = await _authService.signInWithGoogle();

      // Instantly sync state so the UI routes correctly BEFORE the stream fires
      if (cred.user != null) {
        if (!cred.user!.emailVerified) {
          _status = AuthStatus.emailUnverified;
        } else {
          _status = AuthStatus.loading;
          notifyListeners();
          await _loadUser(cred.user!);
          _status = AuthStatus.authenticated;
        }
        notifyListeners();
      }

      return true;
    } on FirebaseAuthException catch (e) {
      _rawErrorCode = e.code;
      _error = e.message;
      return false;
    } catch (e) {
      _rawErrorCode = 'unknown';
      _error = e.toString();
      return false;
    } finally {
      _isAuthenticatingManually = false;
      _setLoading(false);
    }
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    _setLoading(true);
    _clearErrors();
    _isAuthenticatingManually = true;

    try {
      final cred = await _authService.signUpWithEmail(
        email: email,
        password: password,
      );

      try {
        final username = await _firestoreService.generateUniqueUsername(name);
        final user = UserModel.newUser(
          uid: cred.user!.uid,
          name: name,
          email: email,
          username: username,
          phone: phone,
        );
        await _firestoreService.createUser(user);
        _user = user;
        await cred.user!.sendEmailVerification();
      } catch (e) {
        debugPrint('signUp: post-creation step failed (non-fatal): $e');
      }

      // Always move off the splash screen once the account is created
      _status = AuthStatus.emailUnverified;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _rawErrorCode = e.code;
      _error = e.message;
      return false;
    } catch (e) {
      _rawErrorCode = 'unknown';
      _error = e.toString();
      return false;
    } finally {
      _isAuthenticatingManually = false;
      _setLoading(false);
    }
  }

  Future<bool> resendVerificationEmail() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      await user.sendEmailVerification();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> checkEmailVerified() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      await user.reload();

      if (FirebaseAuth.instance.currentUser?.emailVerified == true) {
        await _loadUser(user);
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    _setLoading(true);
    _clearErrors();

    try {
      await _authService.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _rawErrorCode = e.code;
      _error = e.message;
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> setRole(String role) async {
    if (_user == null) return false;

    try {
      // Updates local state
      _user = _user!.copyWith(role: role);

      // Use createUser (.set) instead of updateUser (.update)
      // If the user doc doesn't exist yet (e.g., Google Sign In), this safely creates it!
      await _firestoreService.createUser(_user!);

      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('setRole error: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  Future<String> uploadIdForVerification(File idImage) async {
    try {
      final url = await _storageService.uploadIdImage(_user!.uid, idImage);

      await _firestoreService.updateVerificationStatus(
        _user!.uid,
        AppConstants.verificationPending,
        imageUrl: url,
      );

      return 'ok';
    } catch (e) {
      _error = e.toString();
      return 'error';
    }
  }

  void clearError() {
    _clearErrors();
    notifyListeners();
  }

  void _clearErrors() {
    _error = null;
    _rawErrorCode = null;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
