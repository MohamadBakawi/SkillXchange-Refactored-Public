// file: lib/features/vacancy_management/ui/applicants_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/features/vacancy_management/ui/widgets/applicant_card.dart';

class ApplicantsScreen extends StatefulWidget {
  final JobModel job;
  const ApplicantsScreen({super.key, required this.job});

  @override
  State<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends State<ApplicantsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late List<String> _applicantIds;
  late List<String> _consideredIds;
  late List<String> _hiredIds;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadIdsFromJobModel();
  }

  /// Populates the local ID lists from the job model passed to the widget.
  void _loadIdsFromJobModel() {
    _applicantIds = widget.job.applications.keys.toList();
    _consideredIds = List.from(widget.job.consideredApplicants);
    _hiredIds = List.from(widget.job.hires);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Handles moving an applicant from the "New" list to the "Considered" list.
  Future<void> _handleMoveToConsidered(String applicantId) async {
    try {
      await context.read<FirestoreService>().moveApplicantToConsidered(
        jobId: widget.job.id,
        sourceCollection: widget.job.sourceCollection,
        applicantId: applicantId,
      );
      // Update UI state optimistically
      setState(() {
        _applicantIds.remove(applicantId);
        _consideredIds.add(applicantId);
      });
      UIHelper.showSuccessSnackbar(context, "Moved to 'Considered'");
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Failed to move: $e");
    }
  }

  /// Handles hiring an applicant from the "Considered" list.
  Future<void> _handleHire(String applicantId) async {
    try {
      await context.read<FirestoreService>().hireApplicant(
        jobId: widget.job.id,
        sourceCollection: widget.job.sourceCollection,
        applicantId: applicantId,
        posterId: widget.job.posterUID,
      );
      setState(() {
        _consideredIds.remove(applicantId);
        _hiredIds.add(applicantId);
      });
      UIHelper.showSuccessSnackbar(context, "Applicant Hired!");
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Failed to hire: $e");
    }
  }

  /// Handles removing a hired user, moving them back to the "Considered" list.
  Future<void> _handleRemoveHire(String hireeId) async {
    try {
      await context.read<FirestoreService>().removeHire(
        jobId: widget.job.id,
        sourceCollection: widget.job.sourceCollection,
        hireeId: hireeId,
        posterId: widget.job.posterUID,
      );
      setState(() {
        _hiredIds.remove(hireeId);
        if (!_consideredIds.contains(hireeId)) {
          _consideredIds.add(hireeId);
        }
      });
      UIHelper.showWarningSnackbar(context, "Hire Removed");
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Failed to remove hire: $e");
    }
  }
  
  /// Shows a dialog to enter the payment amount and records it in Firestore.
  Future<void> _handleMarkPaid(String hireeId) async {
    final amountController = TextEditingController();
    final amount = await showDialog<double>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text("Mark as Paid"),
              content: TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: "Amount Paid", prefixIcon: Icon(Icons.attach_money)),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text("Cancel")),
                ElevatedButton(
                    onPressed: () {
                      final parsedAmount = double.tryParse(amountController.text);
                      if (parsedAmount != null && parsedAmount > 0) {
                        Navigator.of(ctx).pop(parsedAmount);
                      } else {
                        // Optionally show an error inside the dialog
                      }
                    },
                    child: const Text("Confirm")),
              ],
            ));

    if (amount == null || !mounted) return;
    
    try {
        await context.read<FirestoreService>().markAsPaid(
            jobId: widget.job.id,
            sourceCollection: widget.job.sourceCollection,
            hireeId: hireeId,
            amount: amount,
        );
        UIHelper.showSuccessSnackbar(context, "Payment recorded successfully.");
        // Note: This won't visually update the card's 'paid' status in this screen's state.
        // A full refresh of the job data would be needed. For now, the action is completed.
    } catch (e) {
        UIHelper.showErrorSnackbar(context, "Failed to record payment: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Applicants for ${widget.job.title}", overflow: TextOverflow.ellipsis),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: "New (${_applicantIds.length})"),
            Tab(text: "Considered (${_consideredIds.length})"),
            Tab(text: "Hired (${_hiredIds.length})"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildApplicantList(_applicantIds, ApplicantListType.applicant),
          _buildApplicantList(_consideredIds, ApplicantListType.considered),
          _buildApplicantList(_hiredIds, ApplicantListType.hired),
        ],
      ),
    );
  }

  /// Builds a list view of ApplicantCard widgets for a given list of user IDs.
  Widget _buildApplicantList(List<String> userIds, ApplicantListType listType) {
    if (userIds.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            "No users in this list.",
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: userIds.length,
      itemBuilder: (context, index) {
        final userId = userIds[index];
        final applicationData = widget.job.applications[userId] as Map<String, dynamic>? ?? {};
        final referrals = (applicationData['referrals'] as List?)?.whereType<String>().toList() ?? [];
        final isPaid = widget.job.payments.any((p) => p['userId'] == userId);
        
        return ApplicantCard(
          key: ValueKey("$listType-$userId"), // Unique key for state management
          userId: userId,
          job: widget.job,
          listType: listType,
          referrals: referrals,
          isPaid: isPaid,
          onMoveToConsidered: () => _handleMoveToConsidered(userId),
          onHire: () => _handleHire(userId),
          onRemoveHire: () => _handleRemoveHire(userId),
          onMarkPaid: () => _handleMarkPaid(userId),
        );
      },
    );
  }
}