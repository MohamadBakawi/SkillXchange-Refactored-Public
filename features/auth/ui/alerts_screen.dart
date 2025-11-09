// file: lib/features/notifications/ui/alerts_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:workxchange/core/models/notification_model.dart';
import 'package:workxchange/core/models/user_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/providers/notification_state.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/features/profile_management/ui/widgets/profile_div.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  Stream<DocumentSnapshot>? _notificationStream;
  bool _isStreamInitialized = false;

  @override
  void initState() {
    super.initState();
    // Mark notifications as "seen" after the UI has been built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<NotificationState>().markNotificationsAsSeen();
      }
    });
  }

  /// Use didChangeDependencies for safe context access.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Initialize the stream only once.
    if (!_isStreamInitialized) {
      _initializeStream();
      _isStreamInitialized = true;
    }
  }

  /// Initializes the Firestore stream listener for the current user's notifications.
  void _initializeStream() {
    // It's now safe to access providers here.
    final userId = context.read<AuthNotifier>().user?.uid;
    if (userId != null) {
      setState(() {
        _notificationStream = context.read<FirestoreService>().getNotificationStream(userId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Alerts")),
      body: _notificationStream == null
          ? const Center(child: Text("Please log in to see alerts."))
          : StreamBuilder<DocumentSnapshot>(
              stream: _notificationStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text("Error loading notifications: ${snapshot.error}"));
                }
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const Center(child: Text("You have no new alerts."));
                }

                final notifications = NotificationModel.fromFirestore(snapshot.data!);
                final allNotifications = [
                  ...notifications.newApplicants, ...notifications.acceptedOffers,
                  ...notifications.referralRequests, ...notifications.jobInvitations,
                ];

                if (allNotifications.isEmpty) {
                  return const Center(child: Text("You have no new alerts."));
                }

                return ListView(
                  padding: const EdgeInsets.all(8.0),
                  children: [
                    if (notifications.newApplicants.isNotEmpty) _buildSectionHeader("New Applicants"),
                    ...notifications.newApplicants.map((app) => _buildApplicantCard(context, app)),
                    
                    if (notifications.acceptedOffers.isNotEmpty) _buildSectionHeader("Accepted Offers"),
                    ...notifications.acceptedOffers.map((jobId) => _buildOfferCard(context, jobId)),

                    if (notifications.referralRequests.isNotEmpty) _buildSectionHeader("Referral Requests"),
                    ...notifications.referralRequests.map((req) => _buildReferralCard(context, req)),

                    if (notifications.jobInvitations.isNotEmpty) _buildSectionHeader("Job Invitations"),
                    ...notifications.jobInvitations.map((inv) => _buildInvitationCard(context, inv)),
                  ],
                );
              },
            ),
    );
  }

  // --- Widget Builder Helpers ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
    );
  }

  /// Builds a card for a 'New Applicant' notification.
  Widget _buildApplicantCard(BuildContext context, ApplicantNotification app) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.person_add_alt_1, color: Colors.blue),
        title: const Text("New Application Received", style: TextStyle(fontWeight: FontWeight.bold)),
        // --- THE FIX: Use a FutureBuilder to fetch the applicant's profile data ---
        subtitle: FutureBuilder<UserModel?>(
          future: context.read<FirestoreService>().getUser(app.applicantId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Text("Loading applicant...");
            }
            if (!snapshot.hasData) {
              return const Text("Applicant profile not found.");
            }
            // Once the UserModel is fetched, pass it to the stateless ProfileDiv.
            return ProfileDiv(user: snapshot.data!);
          },
        ),
        trailing: IconButton(
          icon: const Icon(Icons.work_outline),
          tooltip: 'View Job Posting',
          onPressed: () => _navigateToJobDetails(context, app.jobId),
        ),
      ),
    );
  }

  /// Builds a card for an 'Accepted Offer' notification.
  Widget _buildOfferCard(BuildContext context, String jobId) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.check_circle, color: Colors.green),
        title: const Text("Congratulations!", style: TextStyle(fontWeight: FontWeight.bold)),
        subtitle: const Text("You've been hired for a position. Tap to view."),
        onTap: () => _navigateToJobDetails(context, jobId),
      ),
    );
  }
  
  /// Builds a card for a 'Referral Request' notification.
  Widget _buildReferralCard(BuildContext context, ReferralRequestNotification req) {
    // TODO: Implement the full UI and logic for this card
    return Card(child: ListTile(title: Text("Referral Request from ${req.requesterId} for job ${req.jobId}")));
  }

  /// Builds a card for a 'Job Invitation' notification.
  Widget _buildInvitationCard(BuildContext context, JobInvitationNotification inv) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: const Icon(Icons.forward_to_inbox, color: Colors.purple),
        title: const Text("You've Been Invited!", style: TextStyle(fontWeight: FontWeight.bold)),
        // --- THE FIX: Use a FutureBuilder to fetch the sender's profile data ---
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("From:"),
            FutureBuilder<UserModel?>(
              future: context.read<FirestoreService>().getUser(inv.senderId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Text("Loading sender...");
                }
                if (!snapshot.hasData) {
                  return const Text("Sender profile not found.");
                }
                return ProfileDiv(user: snapshot.data!);
              },
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.arrow_forward_ios),
          tooltip: 'View Job Details',
          onPressed: () => _navigateToJobDetails(context, inv.jobId),
        ),
      ),
    );
  }

  // --- Navigation Helper ---

  Future<void> _navigateToJobDetails(BuildContext context, String jobId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final job = await context.read<FirestoreService>().getJob(jobId);
      if (context.mounted) {
        Navigator.pop(context); // Dismiss loading dialog
        if (job != null) {
          context.go('/job/${job.id}', extra: job);
        } else {
          UIHelper.showErrorSnackbar(context, "Job details could not be found. It may have been deleted.");
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Dismiss loading dialog
        UIHelper.showErrorSnackbar(context, "Failed to load job details: $e");
      }
    }
  }
}