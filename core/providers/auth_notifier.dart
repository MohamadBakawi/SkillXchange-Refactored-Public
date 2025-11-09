// file: lib/core/providers/auth_notifier.dart

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Manages the application's Firebase authentication state.
///
/// This notifier listens to Firebase's authStateChanges stream and notifies
/// listeners whenever a user logs in or out. It also provides methods for
/// sign-in, sign-up, and sign-out, and tracks the initial authentication check
/// when the app starts.
class AuthNotifier with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;

  // This flag is true only during the app's initial startup while Firebase
  // determines if a user was already logged in from a previous session.
  bool _isAuthenticating = true;

  // --- Public Getters ---
  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isAuthenticating => _isAuthenticating;

  AuthNotifier() {
    // Listen to the stream of authentication state changes from Firebase.
    // This is the core of the notifier's functionality.
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      // Once the first update is received, we are no longer in the initial check.
      if (_isAuthenticating) {
        _isAuthenticating = false;
      }
      // Notify all listening widgets that the authentication state has changed.
      notifyListeners();
    });
  }

  /// Signs in a user with the provided email and password.
  /// Throws an exception if the sign-in fails, which should be caught in the UI.
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      // The authStateChanges listener will automatically update the state and notify listeners.
    } catch (e) {
      // Re-throw the error to be handled and displayed by the UI layer.
      rethrow;
    }
  }

  /// Creates a new user account with the provided email and password.
  /// Returns the UserCredential upon success.
  Future<UserCredential> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(email: email, password: password);
      // The authStateChanges listener will automatically sign the user in and notify listeners.
    } catch (e) {
      rethrow;
    }
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    await _auth.signOut();
    // The authStateChanges listener will handle the state update to null and notify listeners.
  }
}