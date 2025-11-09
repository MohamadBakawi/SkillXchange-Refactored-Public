import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:workxchange/core/models/statistics_model.dart';

class StatisticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference for statistics
  CollectionReference get _statsCollection => _firestore.collection('statistics');

  // Document references within 'statistics'
  DocumentReference get _skillCountsDoc => _statsCollection.doc('skill_counts');
  DocumentReference get _metaDoc => _statsCollection.doc('meta');

  /// Fetches all aggregated statistics for every job category.
  Future<List<StoredCategoryStats>> getAllCategoryStatistics() async {
    try {
      // Query documents, excluding the metadata docs
      final querySnapshot = await _statsCollection
          .where(FieldPath.documentId, whereNotIn: ['meta', 'skill_counts'])
          .get();

      if (querySnapshot.docs.isEmpty) return [];

      return querySnapshot.docs.map((doc) {
        return StoredCategoryStats.fromJson(doc.data() as Map<String, dynamic>);
      }).toList();
    } catch (e) {
      debugPrint("Error fetching all category statistics: $e");
      rethrow;
    }
  }

  /// Fetches the document containing aggregated skill counts.
  Future<StoredSkillCounts?> getSkillCounts() async {
    try {
      final docSnapshot = await _skillCountsDoc.get();
      if (docSnapshot.exists) {
        return StoredSkillCounts.fromJson(docSnapshot.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching skill counts: $e");
      rethrow;
    }
  }

  /// Fetches metadata, like the last time statistics were published.
  Future<StatisticsMeta?> getStatisticsMeta() async {
    try {
      final docSnapshot = await _metaDoc.get();
      if (docSnapshot.exists) {
        return StatisticsMeta.fromJson(docSnapshot.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      debugPrint("Error fetching statistics meta: $e");
      rethrow;
    }
  }
}