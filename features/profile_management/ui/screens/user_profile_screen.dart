import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/models/user_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/features/job_discovery/ui/widgets/job_card.dart';


class UserProfileScreen extends StatefulWidget {
  final String userId;
  const UserProfileScreen({super.key, required this.userId});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final FirestoreService _firestoreService;
  late final Future<UserModel?> _userFuture;
  late final Future<List<JobModel>> _jobsFuture;
  
  // Example logic for reviewability
  final List<String> _completedJobIds = ['job_id_1', 'job_id_2'];

  @override
  void initState() {
    super.initState();
    _firestoreService = context.read<FirestoreService>();
    _userFuture = _firestoreService.getUser(widget.userId);

  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthNotifier>().user?.uid;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: FutureBuilder<UserModel?>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('Could not load user profile.'));
          }

          final user = snapshot.data!;
          return NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
            
            
              ),
            ],
            body: _buildUserJobsList(currentUserId),
          );
        },
      ),
    );
  }

  Widget _buildUserJobsList(String? currentUserId) {
    return FutureBuilder<List<JobModel>>(
      future: _jobsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('This user has not posted any jobs.'));
        }

        final jobs = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          itemCount: jobs.length,
          itemBuilder: (context, index) {
            final job = jobs[index];
            
            // This is your logic to determine if a review button should be shown
            final bool canReview = (currentUserId != widget.userId) && _completedJobIds.contains(job.id);
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: AspectRatio(
                aspectRatio: 16 / 9, // Use a wider aspect ratio for lists
                child: JobCard(
                  job: job,
                  onTap: () { /* Navigate to job details */ },
                  
                  // <<< FIXED >>> Use `customActionWidget` instead of `trailing`
        
        
              ),
            ));
          },
        );
      },
    );
  }
}