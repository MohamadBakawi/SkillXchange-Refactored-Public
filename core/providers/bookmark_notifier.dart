// file: lib/core/providers/bookmark_notifier.dart

import 'package:flutter/foundation.dart';
import 'package:workxchange/core/services/firestore_service.dart';

class BookmarkNotifier with ChangeNotifier {
  final FirestoreService _firestoreService;
  final String? _userId;

  Set<String> _bookmarkedJobIds = {};
  bool _isLoading = true;

  Set<String> get bookmarkedJobIds => _bookmarkedJobIds;
  bool get isLoading => _isLoading;

  BookmarkNotifier(this._userId, this._firestoreService) {
    if (_userId != null) {
      _fetchInitialBookmarks();
    } else {
      _isLoading = false;
    }
  }

  Future<void> _fetchInitialBookmarks() async {
    final user = await _firestoreService.getUser(_userId!);
    if (user != null) {
      _bookmarkedJobIds = user.bookmarks.toSet();
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> toggleBookmark(String jobId) async {
    if (_userId == null) {
      // Optionally handle guest user case (e.g., show login prompt)
      return;
    }

    final isBookmarked = _bookmarkedJobIds.contains(jobId);
    
    // Optimistically update the UI
    if (isBookmarked) {
      _bookmarkedJobIds.remove(jobId);
    } else {
      _bookmarkedJobIds.add(jobId);
    }
    notifyListeners();

    try {
      // Perform the database operation
      await _firestoreService.toggleBookmark(_userId, jobId, add: !isBookmarked);
    } catch (e) {
      // If the operation fails, revert the optimistic update
      if (isBookmarked) {
        _bookmarkedJobIds.add(jobId);
      } else {
        _bookmarkedJobIds.remove(jobId);
      }
      notifyListeners();
      // Rethrow to be caught and displayed by the UI
      rethrow;
    }
  }

  bool isBookmarked(String jobId) {
    return _bookmarkedJobIds.contains(jobId);
  }
}