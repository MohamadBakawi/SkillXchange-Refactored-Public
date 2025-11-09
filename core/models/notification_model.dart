// file: lib/core/models/notification_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

// A small data class for a single "new applicant" notification.
class ApplicantNotification {
  final String jobId;
  final String applicantId;

  ApplicantNotification({required this.jobId, required this.applicantId});
}

// A small data class for a single "referral request" notification.
class ReferralRequestNotification {
  final String jobId;
  final String requesterId;

  ReferralRequestNotification({required this.jobId, required this.requesterId});
}

// A small data class for a single "job invitation" notification.
class JobInvitationNotification {
  final String jobId;
  final String senderId;

  JobInvitationNotification({required this.jobId, required this.senderId});
}

/// A model to represent the entire notification document for a user.
/// It centralizes the complex parsing of the various notification arrays.
class NotificationModel {
  final List<String> acceptedOffers; // List of Job IDs
  final List<ApplicantNotification> newApplicants;
  final List<ReferralRequestNotification> referralRequests;
  final List<JobInvitationNotification> jobInvitations;

  NotificationModel({
    this.acceptedOffers = const [],
    this.newApplicants = const [],
    this.referralRequests = const [],
    this.jobInvitations = const [],
  });

  /// The single source of truth for creating a NotificationModel from a Firestore document.
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    // --- Parse Accepted Offers (List of Strings) ---
    final List<String> parsedAcceptedOffers = (data['accepted'] as List?)
        ?.whereType<String>().toList() ?? [];

    // --- Parse New Applicants (List of Maps) ---
    final List<ApplicantNotification> parsedNewApplicants = [];
    if (data['applier'] is List) {
      for (var item in (data['applier'] as List)) {
        if (item is Map) {
          final jobId = item['jobId']?.toString();
          final applierId = item['applierId']?.toString();
          if (jobId != null && applierId != null) {
            parsedNewApplicants.add(ApplicantNotification(jobId: jobId, applicantId: applierId));
          }
        }
      }
    }

    // --- Parse Referral Requests (List of Maps) ---
    final List<ReferralRequestNotification> parsedReferralRequests = [];
    if (data['referrals'] is List) {
      for (var item in (data['referrals'] as List)) {
        if (item is Map) {
          final jobId = item['jobId']?.toString();
          final requesterId = item['requesterId']?.toString();
          if (jobId != null && requesterId != null) {
            parsedReferralRequests.add(ReferralRequestNotification(jobId: jobId, requesterId: requesterId));
          }
        }
      }
    }

    // --- Parse Job Invitations (List of Maps) ---
    final List<JobInvitationNotification> parsedJobInvitations = [];
    if (data['invitations'] is List) {
      for (var item in (data['invitations'] as List)) {
        if (item is Map) {
          final jobId = item['jobId']?.toString();
          final senderId = item['senderId']?.toString();
          if (jobId != null && senderId != null) {
            parsedJobInvitations.add(JobInvitationNotification(jobId: jobId, senderId: senderId));
          }
        }
      }
    }

    return NotificationModel(
      acceptedOffers: parsedAcceptedOffers,
      newApplicants: parsedNewApplicants,
      referralRequests: parsedReferralRequests,
      jobInvitations: parsedJobInvitations,
    );
  }
}