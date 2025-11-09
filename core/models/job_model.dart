// file: lib/core/models/job_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a Job Posting or Internship in the SkillXchange application.
class JobModel {
  final String id;
  final String title;
  final String description;
  final String posterUID;
  final String companyName;
  final String companyLogoUrl;
  final GeoPoint location;
  final int salary;
  final String experience;
  final String jobType;
  final String level;
  final String educationalRequirements;
  final String applicationDeadline;
  final String paymentType;
  final int teamSize;
  final List<String> skills;
  final List<String> responsibilities;
  final List<String> requirements;
  final List<String> benefits;
  final List<String> reportingManager;
  final Timestamp createdAt;
  final String sourceCollection; // 'Job Postings', 'Internships', 'jobHistory', etc.
  final List<String> hires; // List of user IDs hired for this job
  final List<String> reviews; // List of user IDs who have reviewed this job
  final Map<String, dynamic> applications; // Contains applicantId -> {coverLetter, referrals, etc.}
  final List<String> consideredApplicants; // Users moved from 'applications' to 'considered'
  final List<Map<String, dynamic>> payments; // List of payment records for hirees

  JobModel({
    required this.id,
    required this.title,
    this.description = '',
    required this.posterUID,
    this.companyName = '',
    this.companyLogoUrl = '',
    required this.location,
    this.salary = 0,
    this.experience = 'N/A',
    this.jobType = 'N/A',
    this.level = 'N/A',
    this.educationalRequirements = 'N/A',
    this.applicationDeadline = 'N/A',
    this.paymentType = 'N/A',
    this.teamSize = 0,
    this.skills = const [],
    this.responsibilities = const [],
    this.requirements = const [],
    this.benefits = const [],
    this.reportingManager = const [],
    required this.createdAt,
    required this.sourceCollection,
    this.hires = const [],
    this.reviews = const [],
    this.applications = const {},
    this.consideredApplicants = const [],
    this.payments = const [],
  });

  /// Creates a JobModel from a Firestore document, centralizing parsing logic.
  factory JobModel.fromFirestore(DocumentSnapshot doc, {required String source}) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    List<String> _parseStringList(dynamic list) {
      if (list is List) return list.whereType<String>().toList();
      return [];
    }
    
    List<Map<String, dynamic>> _parseMapList(dynamic list) {
        if (list is List) return list.whereType<Map<String, dynamic>>().toList();
        return [];
    }

    int _parseInteger(dynamic value) {
      if (value is int) return value;
      if (value is double) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    return JobModel(
      id: doc.id,
      title: data['title'] ?? data['jobTitle'] ?? 'No Title',
      description: data['description'] ?? data['jobDescription'] ?? '',
      posterUID: data['posterUID'] ?? data['uid'] ?? '',
      companyName: data['companyName'] ?? 'N/A',
      companyLogoUrl: data['companyLogo'] ?? data['postImg'] ?? '',
      location: data['location'] ?? const GeoPoint(0, 0),
      salary: _parseInteger(data['salary'] ?? data['fromRate']),
      experience: data['experience'] ?? 'N/A',
      jobType: data['jobType'] ?? data['employmentType'] ?? 'N/A',
      level: data['level'] ?? 'N/A',
      educationalRequirements: data['educationalRequirements'] ?? data['eduReq'] ?? 'N/A',
      applicationDeadline: data['applicationDeadline'] ?? data['deadline'] ?? 'N/A',
      paymentType: data['paymentType'] ?? 'N/A',
      teamSize: _parseInteger(data['teamSize'] ?? data['teamsize']),
      skills: _parseStringList(data['skills']),
      responsibilities: _parseStringList(data['responsibilities']),
      requirements: _parseStringList(data['requirements']),
      benefits: _parseStringList(data['benefits']),
      reportingManager: _parseStringList(data['reportingManager']),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      sourceCollection: source,
      hires: _parseStringList(data['hires']),
      reviews: _parseStringList(data['reviews']),
      applications: data['applications'] as Map<String, dynamic>? ?? {},
      consideredApplicants: _parseStringList(data['consideredApplicants']),
      payments: _parseMapList(data['payments']),
    );
  }
}