import 'package:cloud_firestore/cloud_firestore.dart';

// Model representing data STORED in Firestore per category
class StoredCategoryStats {
  final String categoryName;
  final int jobCount;
  final double averageSalary;
  final double averageHiringRatio;
  final int hiringRatioSampleSize;
  final Timestamp lastUpdated;

  StoredCategoryStats({
    required this.categoryName,
    required this.jobCount,
    required this.averageSalary,
    required this.averageHiringRatio,
    required this.hiringRatioSampleSize,
    required this.lastUpdated,
  });

  factory StoredCategoryStats.fromJson(Map<String, dynamic> json) {
    return StoredCategoryStats(
      categoryName: json['categoryName'] ?? 'Unknown',
      jobCount: (json['jobCount'] as num? ?? 0).toInt(),
      averageSalary: (json['averageFromRate'] as num? ?? 0.0).toDouble(),
      averageHiringRatio: (json['averageHiringRatio'] as num? ?? 0.0).toDouble(),
      hiringRatioSampleSize: (json['hiringRatioSampleSize'] as num? ?? 0).toInt(),
      lastUpdated: json['lastUpdated'] as Timestamp? ?? Timestamp.now(),
    );
  }
}

// Model for the skill_counts document
class StoredSkillCounts {
  final Map<String, int> counts;
  final Timestamp lastUpdated;

  StoredSkillCounts({required this.counts, required this.lastUpdated});

  factory StoredSkillCounts.fromJson(Map<String, dynamic> json) {
    final Map<String, int> loadedCounts = {};
    if (json['counts'] is Map) {
      (json['counts'] as Map).forEach((key, value) {
        if (value is num) {
          loadedCounts[key] = value.toInt();
        }
      });
    }
    return StoredSkillCounts(
      counts: loadedCounts,
      lastUpdated: json['lastUpdated'] as Timestamp? ?? Timestamp.now(),
    );
  }
}

// Model for the meta document
class StatisticsMeta {
  final Timestamp lastPublishedOverall;

  StatisticsMeta({required this.lastPublishedOverall});

  factory StatisticsMeta.fromJson(Map<String, dynamic> json) {
    return StatisticsMeta(
      lastPublishedOverall: json['lastPublishedOverall'] as Timestamp? ?? Timestamp.now(),
    );
  }
}