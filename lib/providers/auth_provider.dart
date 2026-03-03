import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:flutter/material.dart';
import '../models/user.dart' as models;
import '../config/backend_config.dart';
import '../services/data_service.dart';

class AuthProvider with ChangeNotifier {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;
  final DataService _dataService = BackendConfig.dataService;

  firebase_auth.User? _firebaseUser;
  models.User? _userModel;
  bool _isLoading = false;

  firebase_auth.User? get firebaseUser => _firebaseUser;
  models.User? get userModel => _userModel;
  bool get isAuthenticated => _firebaseUser != null;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _isLoading = true;
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  void _onAuthStateChanged(firebase_auth.User? firebaseUser) {
    _firebaseUser = firebaseUser;
    if (firebaseUser != null) {
      _loadUserData(firebaseUser.uid);
      OneSignal.login(firebaseUser.uid);
    } else {
      _userModel = null;
      _isLoading = false;
      OneSignal.logout();
    }
    notifyListeners();
  }

  Future<void> _loadUserData(String uid) async {
    _userModel = await _dataService.getUser(uid);
    if (_userModel == null && _firebaseUser != null) {
      // Create minimal profile for existing users without profile
      _userModel = models.User(
        uid: uid,
        email: _firebaseUser!.email!,
        firstName: '',
        lastName: '',
      );
      await _dataService.createUser(_userModel!);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<String?> signUp(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'An account with this email already exists.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        default:
          return 'Sign up failed. Please try again.';
      }
    } catch (e) {
      // Handle network errors, timeouts, etc.
      return 'Network error. Please check your connection and try again.';
    }
  }

  Future<String?> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'user-not-found':
          return 'No account found with this email.';
        case 'wrong-password':
          return 'Incorrect password.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'too-many-requests':
          return 'Too many failed attempts. Please try again later.';
        default:
          return 'Sign in failed. Please check your credentials.';
      }
    } catch (e) {
      // Handle network errors, timeouts, etc.
      return 'Network error. Please check your connection and try again.';
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> createUserProfile(models.User user) async {
    await _dataService.createUser(user);
    _userModel = user;
    notifyListeners();
  }

  Future<void> updateUserProfile(models.User user) async {
    await _dataService.updateUser(user);
    _userModel = user;
    notifyListeners();
  }

  Future<String?> changePassword(String currentPassword, String newPassword) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'No user logged in';

      final credential = firebase_auth.EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      return null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password':
          return 'Current password is incorrect';
        case 'weak-password':
          return 'New password is too weak';
        default:
          return 'Failed to change password';
      }
    } catch (e) {
      // Handle network errors, timeouts, etc.
      return 'Network error. Please check your connection and try again.';
    }
  }
  Future<void> updateAlarmTone(String? uri) async {
    if (_userModel != null) {
      final updatedUser = models.User(
        uid: _userModel!.uid,
        email: _userModel!.email,
        firstName: _userModel!.firstName,
        lastName: _userModel!.lastName,
        phone: _userModel!.phone,
        dateOfBirth: _userModel!.dateOfBirth,
        medicalConditions: _userModel!.medicalConditions,
        alarmToneUri: uri,
        isVoiceEnabled: _userModel!.isVoiceEnabled,
      );
      await updateUserProfile(updatedUser);
    }
  }

  Future<void> updateVoiceReminders(bool enabled) async {
    if (_userModel != null) {
      final updatedUser = models.User(
        uid: _userModel!.uid,
        email: _userModel!.email,
        firstName: _userModel!.firstName,
        lastName: _userModel!.lastName,
        phone: _userModel!.phone,
        dateOfBirth: _userModel!.dateOfBirth,
        medicalConditions: _userModel!.medicalConditions,
        alarmToneUri: _userModel!.alarmToneUri,
        isVoiceEnabled: enabled,
      );
      await updateUserProfile(updatedUser);
    }
  }
}

