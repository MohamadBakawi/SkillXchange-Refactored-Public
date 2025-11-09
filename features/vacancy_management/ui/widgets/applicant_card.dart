// file: lib/features/vacancy_management/ui/widgets/applicant_card.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/models/user_model.dart';
import 'package:workxchange/core/providers/dropbox_auth_notifier.dart';
import 'package:workxchange/core/services/ai_service.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/features/profile_management/ui/widgets/profile_div.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

enum ApplicantListType { applicant, considered, hired }

class ApplicantCard extends StatefulWidget {
  final String userId;
  final JobModel job;
  final ApplicantListType listType;
  final List<String> referrals;
  final bool isPaid;
  final VoidCallback onMoveToConsidered;
  final VoidCallback onHire;
  final VoidCallback onRemoveHire;
  final VoidCallback onMarkPaid;

  const ApplicantCard({
    super.key,
    required this.userId,
    required this.job,
    required this.listType,
    required this.referrals,
    required this.isPaid,
    required this.onMoveToConsidered,
    required this.onHire,
    required this.onRemoveHire,
    required this.onMarkPaid,
  });

  @override
  State<ApplicantCard> createState() => _ApplicantCardState();
}

class _ApplicantCardState extends State<ApplicantCard> {
  late Future<UserModel?> _userFuture;
  bool _isLoadingAnalysis = false;
  double? _analysisScore;

  @override
  void initState() {
    super.initState();
    _userFuture = context.read<FirestoreService>().getUser(widget.userId);
  }
  
  Future<void> _handleResumeAnalysis() async {
    final dropboxNotifier = context.read<DropboxAuthNotifier>();
    if (!dropboxNotifier.isAuthenticated || dropboxNotifier.accessToken == null) {
      final bool didAuth = await dropboxNotifier.authenticate();
      if (!didAuth || !mounted) {
        UIHelper.showWarningSnackbar(context, "Dropbox connection is required to analyze resumes.");
        return;
      }
    }

    setState(() => _isLoadingAnalysis = true);
    
    try {
      final String dropboxPath = '/cv_uploads/${widget.userId}.pdf';
      final Uint8List fileBytes = await _downloadFromDropbox(dropboxNotifier.accessToken!, dropboxPath);

      final score = await context.read<AIService>().analyzeResume(
        pdfBytes: fileBytes,
        pdfFilename: '${widget.userId}.pdf',
        requiredSkills: widget.job.skills,
      );
      
      if(mounted) {
        setState(() => _analysisScore = score);
        UIHelper.showSuccessSnackbar(context, "Resume analysis complete!");
      }

    } catch (e) {
      if (mounted) UIHelper.showErrorSnackbar(context, "Analysis Failed: $e");
    } finally {
      if (mounted) setState(() => _isLoadingAnalysis = false);
    }
  }

  Future<Uint8List> _downloadFromDropbox(String token, String path) async {
      final url = Uri.parse('https://content.dropboxapi.com/2/files/download');
      final headers = {
        'Authorization': 'Bearer $token',
        'Dropbox-API-Arg': jsonEncode({'path': path}),
      };
      
      final response = await http.post(url, headers: headers);

      if (response.statusCode == 200) {
        return response.bodyBytes;
      } else if (response.statusCode == 409) {
        throw Exception("Resume file not found in Dropbox at path: $path");
      } else {
        throw Exception("Dropbox download error: ${response.statusCode} ${response.body}");
      }
  }

  /// Opens WhatsApp with a pre-filled hiring message including a job link.
  void _sendWhatsApp(String phone, String name) async {
    if (phone.isEmpty) {
      UIHelper.showWarningSnackbar(context, "User has not provided a phone number.");
      return;
    }
    
    // <<< FIX: Construct the job link and add it to the message >>>
    final String jobLink = "https://workxchange.com/search?q=${widget.job.id}";
    final message = "Congratulations $name! You have been hired for the position: ${widget.job.title}. View the job here: $jobLink";
    
    final uri = Uri.parse("https://wa.me/$phone?text=${Uri.encodeComponent(message)}");
    
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      UIHelper.showErrorSnackbar(context, "Could not open WhatsApp.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 0, 8),
        child: FutureBuilder<UserModel?>(
          future: _userFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: LinearProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data == null) {
              return ListTile(
                leading: const Icon(Icons.error_outline, color: Colors.red),
                title: Text("User not found: ${widget.userId}"),
              );
            }
            final user = snapshot.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: ProfileDiv(user: user)),
                    _buildActionButton(user),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8.0, top: 8.0),
                  child: Wrap(
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: [
                      if (widget.referrals.isNotEmpty)
                        Chip(
                          avatar: Icon(Icons.record_voice_over, size: 16, color: Colors.teal[800]),
                          label: Text("${widget.referrals.length} Referral(s)"),
                          backgroundColor: Colors.teal[100],
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ),
                      if (_analysisScore != null)
                        Chip(
                           avatar: Icon(Icons.insights, size: 16, color: _getScoreColor(_analysisScore!)),
                           label: Text("Fit Score: ${_analysisScore!.toStringAsFixed(1)}%",
                             style: const TextStyle(fontWeight: FontWeight.bold)),
                           backgroundColor: _getScoreColor(_analysisScore!).withValues(alpha:0.15),
                           side: BorderSide.none,
                           visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                )
              ],
            );
          },
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
      if (score >= 75) return Colors.green.shade700;
      if (score >= 50) return Colors.orange.shade700;
      return Colors.red.shade700;
  }

  Widget _buildActionButton(UserModel user) {
    switch (widget.listType) {
      case ApplicantListType.applicant:
        return Row(children: [
          if (_isLoadingAnalysis)
            const Padding(padding: EdgeInsets.all(12.0), child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)))
          else
            IconButton(icon: const Icon(Icons.description_outlined, color: Colors.purple), tooltip: "Analyze Resume", onPressed: _handleResumeAnalysis),
          IconButton(icon: const Icon(Icons.playlist_add_check, color: Colors.blueAccent), tooltip: "Move to Considered", onPressed: widget.onMoveToConsidered),
        ]);
      case ApplicantListType.considered:
        return IconButton(
          icon: const Icon(Icons.add_task, color: Colors.green),
          tooltip: "Hire Applicant",
          onPressed: () {
            widget.onHire();
            _sendWhatsApp(user.phoneNumber, user.name);
          },
        );
      case ApplicantListType.hired:
        return Row(children: [
          if (widget.isPaid)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Tooltip(message: "Paid", child: Icon(Icons.check_circle, color: Colors.green)),
            )
          else
             IconButton(icon: const Icon(Icons.payment, color: Colors.blueAccent), tooltip: "Mark as Paid", onPressed: widget.onMarkPaid),
          
          IconButton(icon: const Icon(Icons.person_remove, color: Colors.redAccent), tooltip: "Remove Hire", onPressed: widget.onRemoveHire),
        ]);
    }
  }
}