// file: lib/features/job_discovery/ui/screens/job_details_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/company_model.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/models/user_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/providers/bookmark_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/features/job_discovery/ui/widgets/must_have_skills.dart';
import 'package:workxchange/features/profile_management/ui/widgets/profile_div.dart';

/// Displays the detailed information for a single job posting.
class JobDetailsScreen extends StatefulWidget {
  final JobModel job;

  const JobDetailsScreen({super.key, required this.job});

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen> {
  bool _isLoadingApplication = false;
  final TextEditingController _coverLetterController = TextEditingController();
  late Future<dynamic> _posterProfileFuture;
  bool _justApplied = false;
  bool _isArchiving = false;

  @override
  void initState() {
    super.initState();
    _posterProfileFuture = _fetchPosterProfile();
  }

  @override
  void dispose() {
    _coverLetterController.dispose();
    super.dispose();
  }

  Future<dynamic> _fetchPosterProfile() async {
    return await context.read<FirestoreService>().getUser(widget.job.posterUID);
  }

  Future<void> _submitApplication() async {
    final userId = context.read<AuthNotifier>().user?.uid;
    if (userId == null) {
      UIHelper.showErrorSnackbar(context, "You must be logged in to apply.");
      return;
    }

    setState(() => _isLoadingApplication = true);
    try {
      await context.read<FirestoreService>().submitApplication(
            jobId: widget.job.id,
            sourceCollection: widget.job.sourceCollection,
            applicantId: userId,
            jobPosterId: widget.job.posterUID,
            coverLetter: _coverLetterController.text.trim(),
          );
      if (mounted) {
        UIHelper.showSuccessSnackbar(context, "Application submitted successfully!");
        _coverLetterController.clear();
        setState(() {
          _justApplied = true;
        });
      }
    } catch (e) {
      if (mounted) {
        UIHelper.showErrorSnackbar(context, "Failed to submit application: $e");
      }
    } finally {
      if (mounted) setState(() => _isLoadingApplication = false);
    }
  }

  Future<void> _handleArchiveJob() async {
    final confirmed = await UIHelper.showConfirmationDialog(
      context,
      title: "Archive Job?",
      content: "This will move the job to your history and it will no longer be public. This action cannot be undone.",
      isDestructive: true,
    );

    if (!confirmed || !mounted) return;

    setState(() => _isArchiving = true);
    try {
      final success = await context.read<FirestoreService>().archiveJob(
        widget.job.id,
        widget.job.sourceCollection,
        finalStatus: "Archived by Owner",
      );
      if (mounted) {
        if (success) {
          UIHelper.showSuccessSnackbar(context, "Job archived successfully.");
          context.pop();
        } else {
          UIHelper.showErrorSnackbar(context, "Failed to archive job.");
        }
      }
    } catch (e) {
      if (mounted) UIHelper.showErrorSnackbar(context, "An error occurred: $e");
    } finally {
      if (mounted) setState(() => _isArchiving = false);
    }
  }

  Future<void> _showReferralDialog() async {
    final service = context.read<FirestoreService>();
    final authNotifier = context.read<AuthNotifier>();
    
    if (authNotifier.user == null) {
      UIHelper.showErrorSnackbar(context, "You must be logged in.");
      return;
    }

    final currentUser = await service.getUser(authNotifier.user!.uid);

    if (currentUser == null || currentUser.workedAt.isEmpty) {
      UIHelper.showWarningSnackbar(context, "You have no prior work connections to request referrals from.");
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Request a Referral"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: currentUser.workedAt.length,
            itemBuilder: (context, index) {
              final posterId = currentUser.workedAt[index];
              return FutureBuilder<UserModel?>(
                future: service.getUser(posterId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const ListTile(title: Text("Loading..."));
                  final poster = snapshot.data!;
                  return ListTile(
                    title: Text(poster.name),
                    subtitle: Text(poster.profession),
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      try {
                        await service.requestReferral(
                          jobId: widget.job.id,
                          applicantId: currentUser.id,
                          referrerId: poster.id,
                        );
                        UIHelper.showSuccessSnackbar(context, "Referral request sent to ${poster.name}!");
                      } catch (e) {
                        UIHelper.showErrorSnackbar(context, "Failed to send request: $e");
                      }
                    },
                  );
                },
              );
            },
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text("Cancel"))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthNotifier>().user?.uid;
    final isPoster = currentUserId == widget.job.posterUID;
    final hasAlreadyApplied = (currentUserId != null && widget.job.applications.containsKey(currentUserId)) || _justApplied;
    final isHired = currentUserId != null && widget.job.hires.contains(currentUserId);
    final isInactive = widget.job.sourceCollection == 'jobHistory';

    final bookmarkNotifier = context.watch<BookmarkNotifier>();
    final isBookmarked = bookmarkNotifier.isBookmarked(widget.job.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.job.title, style: const TextStyle(fontSize: 18)),
        actions: [
          if (!isPoster && !isInactive)
            IconButton(
              icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
              color: Theme.of(context).primaryColor,
              tooltip: isBookmarked ? 'Remove Bookmark' : 'Bookmark Job',
              onPressed: () async {
                  try {
                    await bookmarkNotifier.toggleBookmark(widget.job.id);
                  } catch (e) {
                      UIHelper.showErrorSnackbar(context, "Failed to update bookmark: $e");
                  }
              },
            ),
          if (isPoster && !isInactive)
            IconButton(
              icon: const Icon(Icons.people_outline),
              tooltip: "View Applicants",
              onPressed: () => context.go(
                '/job/${widget.job.id}/applicants',
                extra: widget.job,
              ),
            ),
          if (isPoster && !isInactive)
            IconButton(
              icon: _isArchiving ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white)) : const Icon(Icons.archive_outlined),
              tooltip: "Archive Job",
              onPressed: _isArchiving ? null : _handleArchiveJob,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 150),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.job.companyName, style: Theme.of(context).textTheme.headlineSmall),
            Text(widget.job.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            FutureBuilder<dynamic>(
              future: _posterProfileFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 60, child: Center(child: CircularProgressIndicator()));
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return const ListTile(
                    leading: Icon(Icons.error_outline, color: Colors.red),
                    title: Text("Could not load poster's profile"),
                  );
                }
                
                final profileData = snapshot.data;
                if (profileData is UserModel) {
                  return ProfileDiv(user: profileData);
                } else if (profileData is CompanyModel) {
                  return ProfileDiv(company: profileData);
                }
                return const SizedBox.shrink();
              },
            ),
            const Divider(height: 32),
            MustHaveSkills(skills: widget.job.skills, isPosterViewing: isPoster),
            const SizedBox(height: 24),
            _buildDetailSection("Description", [widget.job.description]),
            _buildDetailSection("Responsibilities", widget.job.responsibilities),
            _buildDetailSection("Requirements", widget.job.requirements),
            _buildDetailSection("Benefits", widget.job.benefits),
          ],
        ),
      ),
      bottomSheet: !isPoster && !isInactive
          ? (hasAlreadyApplied ? _buildAlreadyAppliedSheet(isHired) : _buildApplicationBottomSheet())
          : null,
    );
  }

  Widget _buildAlreadyAppliedSheet(bool isHired) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 24, 16, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(isHired ? Icons.workspace_premium : Icons.check_circle, color: Colors.green),
          const SizedBox(width: 12),
          Text(isHired ? "You've been Hired!" : "Application Submitted", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const Spacer(),
          if (!isHired)
            TextButton(
              onPressed: _showReferralDialog,
              child: const Text("Get Referrals"),
            ),
        ],
      ),
    );
  }

  Widget _buildApplicationBottomSheet() {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _coverLetterController,
            decoration: const InputDecoration(
              labelText: 'Cover Letter (Optional)',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            maxLines: 3,
            minLines: 1,
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _isLoadingApplication ? null : _submitApplication,
            child: _isLoadingApplication
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white))
                : const Text("Submit Application"),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailSection(String title, List<String> items) {
    if (items.isEmpty || (items.length == 1 && items.first.isEmpty)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 4.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("• ", style: TextStyle(fontSize: 16)),
                Expanded(child: Text(item, style: Theme.of(context).textTheme.bodyLarge)),
              ],
            ),
          )),
        ],
      ),
    );
  }
}