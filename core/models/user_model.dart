// file: lib/core/models/user_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a review left by an employee for an employer.
class EmployeeReview {
  final String employeeId;
  final String jobId;
  final String comment;
  final double rating;

  EmployeeReview({
    required this.employeeId,
    required this.jobId,
    required this.comment,
    required this.rating,
  });
}

/// Represents a user in the SkillXchange application.
/// This model centralizes the logic for parsing user data from Firestore.
class UserModel {
  final String id;
  final String name;
  final String contactEmail;
  final String phoneNumber;
  final String socialMediaLink;
  final String profession;
  final String userImgUrl;
  final bool isCompany;
  final List<String> skills;
  final List<String> languages;
  final List<String> institutions;
  final List<String> bookmarks;
  final List<String> following;
  final List<String> followedBy;
  final List<String> usrHistory;
  final List<EmployeeReview> employeeReviews;
  final List<String> workedAt; // List of Poster UIDs this user has worked for

  UserModel({
    required this.id,
    required this.name,
    this.contactEmail = '',
    this.phoneNumber = '',
    this.socialMediaLink = '',
    this.profession = 'N/A',
    this.userImgUrl = '',
    this.isCompany = false,
    this.skills = const [],
    this.languages = const [],
    this.institutions = const [],
    this.bookmarks = const [],
    this.following = const [],
    this.followedBy = const [],
    this.usrHistory = const [],
    this.employeeReviews = const [],
    this.workedAt = const [],
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    List<String> _parseStringList(dynamic list) {
      if (list is List) return list.whereType<String>().toList();
      return [];
    }

    List<EmployeeReview> _parseReviews(dynamic list) {
      if (list is! List) return [];
      final List<EmployeeReview> parsedReviews = [];
      for (var reviewData in list) {
        if (reviewData is Map<String, dynamic>) {
          parsedReviews.add(EmployeeReview(
            employeeId: reviewData['employeeId'] ?? '',
            jobId: reviewData['jobId'] ?? '',
            comment: reviewData['comment'] ?? '',
            rating: (reviewData['rating'] as num?)?.toDouble() ?? 0.0,
          ));
        }
      }
      return parsedReviews;
    }

    return UserModel(
      id: doc.id,
      name: data['name'] ?? 'Unnamed User',
      contactEmail: data['contactEmail'] ?? '',
      phoneNumber: data['phoneNb'] ?? '',
      socialMediaLink: data['socialMediaLink'] ?? '',
      profession: data['profession'] ?? 'N/A',
      userImgUrl: data['userImg'] ?? '',
      isCompany: data['isCompany'] ?? false,
      skills: _parseStringList(data['skills']),
      languages: _parseStringList(data['languages']),
      institutions: _parseStringList(data['institutions']),
      bookmarks: _parseStringList(data['bookmarks']),
      following: _parseStringList(data['following']),
      followedBy: _parseStringList(data['followedBy']),
      usrHistory: _parseStringList(data['usrHistory']),
      employeeReviews: _parseReviews(data['employeeReviews']),
      workedAt: _parseStringList(data['workedAt']),
    );
  }
}