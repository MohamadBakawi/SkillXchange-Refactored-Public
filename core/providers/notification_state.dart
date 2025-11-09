// file: lib/core/providers/notification_state.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the state of user notifications to determine if there are new, unseen alerts.
///
/// It listens to the user's notification document in Firestore and compares a hash
/// of the current data with a locally stored hash of the last-seen data.
class NotificationState with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _hasNewNotifications = false;
  bool _isLoading = true;
  String? _lastSeenNotificationsHash;
  String? _currentNotificationsHash;
  StreamSubscription? _notificationSubscription;
  StreamSubscription? _authSubscription;

  // --- Public Getters ---
  bool get hasNewNotifications => _hasNewNotifications;
  bool get isLoading => _isLoading;

  NotificationState() {
    // Listen for changes in Firebase authentication state (login/logout).
    _authSubscription = _auth.authStateChanges().listen((User? user) {
      _resetAndListen(user);
    });
    // Initial check with the current user.
    _resetAndListen(_auth.currentUser);
  }

  /// Resets the notification state and starts listening for a new user.
  /// Called on login, logout, and initial startup.
  Future<void> _resetAndListen(User? user) async {
    _isLoading = true;
    _hasNewNotifications = false;
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
    notifyListeners();

    if (user != null) {
      await _loadLastSeenHash(user.uid);
      _listenToNotifications(user.uid);
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Loads the last-seen hash from local storage for a specific user.
  Future<void> _loadLastSeenHash(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastSeenNotificationsHash = prefs.getString('lastSeenNotificationsHash_$userId');
    } catch (e) {
      debugPrint("NotificationState: Error loading last seen hash: $e");
      _lastSeenNotificationsHash = null;
    }
  }

  /// Saves the current notification hash to local storage for a specific user.
  Future<void> _saveLastSeenHash(String userId) async {
    if (_currentNotificationsHash == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lastSeenNotificationsHash_$userId', _currentNotificationsHash!);
    } catch (e) {
      debugPrint("NotificationState: Error saving last seen hash: $e");
    }
  }

  /// Subscribes to the user's notification document in Firestore.
  void _listenToNotifications(String userId) {
    _notificationSubscription = _firestore
        .collection('notifications')
        .doc(userId)
        .snapshots()
        .listen((snapshot) {
      _handleNotificationUpdate(snapshot);
      if (_isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    }, onError: (error) {
      _isLoading = false;
      _hasNewNotifications = false;
      notifyListeners();
      debugPrint("NotificationState: Error listening to notifications: $error");
    });
  }

  /// Called whenever the Firestore document changes.
  void _handleNotificationUpdate(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    _currentNotificationsHash = _calculateNotificationsHash(snapshot.data());

    bool currentNotificationsExist = _currentNotificationsHash != _calculateNotificationsHash(null);

    // If there are current notifications and their hash is different from the last one we saw,
    // then we have new notifications.
    if (currentNotificationsExist && _currentNotificationsHash != _lastSeenNotificationsHash) {
      _hasNewNotifications = true;
    } else {
      _hasNewNotifications = false;
    }
    notifyListeners();
  }

  /// Marks the current notifications as "seen" by updating the local hash.
  /// This should be called when the user opens the alerts page.
  Future<void> markNotificationsAsSeen() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return;

    _lastSeenNotificationsHash = _currentNotificationsHash;
    _hasNewNotifications = false;
    await _saveLastSeenHash(userId);
    notifyListeners();
  }

  /// Creates a consistent, sorted JSON string from the notification data to act as a hash.
  /// This ensures that the order of items in Firestore arrays does not affect the hash.
  String _calculateNotificationsHash(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) {
      return 'empty';
    }

    try {
      // Create a new map to hold sorted lists to ensure consistency.
      final sortedData = <String, dynamic>{};
      data.forEach((key, value) {
        if (value is List) {
          // Sort lists of strings.
          if (value.every((item) => item is String)) {
            final sortedList = List<String>.from(value)..sort();
            sortedData[key] = sortedList;
          }
          // Sort lists of maps (like 'applier' notifications).
          else if (value.every((item) => item is Map)) {
            final listMap = List<Map<String, dynamic>>.from(value.cast<Map>());
            listMap.sort((a, b) {
              final aStr = jsonEncode(a); // A simple way to compare maps
              final bStr = jsonEncode(b);
              return aStr.compareTo(bStr);
            });
            sortedData[key] = listMap;
          } else {
             sortedData[key] = value;
          }
        } else {
           sortedData[key] = value;
        }
      });
      return jsonEncode(sortedData);
    } catch (e) {
      debugPrint("NotificationState: Error creating notification hash: $e");
      return 'error_hashing_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}