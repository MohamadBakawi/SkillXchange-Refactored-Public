// file: lib/features/job_discovery/ui/screens/job_list_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/models/user_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/providers/bookmark_notifier.dart';
import 'package:workxchange/core/providers/notification_state.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/features/job_discovery/ui/widgets/job_card.dart';
import 'package:workxchange/features/job_discovery/ui/widgets/user_card.dart';
import 'package:workxchange/features/profile_management/ui/widgets/profile_div.dart';


class JobListScreen extends StatefulWidget {
  const JobListScreen({super.key});

  @override
  State<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends State<JobListScreen> {
  late final FirestoreService _firestoreService;
  Future<List<dynamic>>? _dataFuture;
  String _selectedViewType = 'Job';
  bool _isInitialized = false;
  bool _isGridView = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _firestoreService = context.read<FirestoreService>();
      _loadDataForViewType();
      _isInitialized = true;
    }
  }

  void _loadDataForViewType() {
    setState(() {
      switch (_selectedViewType) {
        case 'Job':
          _dataFuture = _firestoreService.getRecentJobs();
          break;
        case 'Internship':
          _dataFuture = _firestoreService.getRecentInternships();
          break;
        case 'Employees':
          _dataFuture = _firestoreService.getRecentUsers();
          break;
        default:
          _dataFuture = _firestoreService.getRecentJobs();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AuthNotifier>().user?.uid;
    final bookmarkNotifier = context.watch<BookmarkNotifier>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('workxchange Feed'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            tooltip: _isGridView ? 'Show as List' : 'Show as Grid',
            onPressed: () {
              setState(() {
                _isGridView = !_isGridView;
              });
            },
          ),
          IconButton(icon: const Icon(Icons.grading_sharp), tooltip: 'Informatics', onPressed: () => context.go('/informatics')),
          IconButton(icon: const Icon(Icons.search), tooltip: 'Search', onPressed: () => context.go('/search')),
          IconButton(icon: const Icon(Icons.map_outlined), tooltip: 'Map View', onPressed: () => context.go('/map')),
          Consumer<NotificationState>(
            builder: (context, notificationState, child) => Badge(
              isLabelVisible: notificationState.hasNewNotifications,
              child: IconButton(icon: const Icon(Icons.notifications), tooltip: 'Alerts', onPressed: () => context.go('/alerts')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.go('/create-vacancy'),
        tooltip: 'Post a Vacancy',
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadDataForViewType(),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 80),
          children: [
            if (userId != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: FutureBuilder<UserModel?>(
                  future: _firestoreService.getUser(userId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const SizedBox(height: 60, child: Center(child: LinearProgressIndicator()));
                    }
                    if (!snapshot.hasData) {
                      return const ListTile(leading: Icon(Icons.error), title: Text("Could not load profile"));
                    }
                    return ProfileDiv(user: snapshot.data!);
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Job', label: Text('Jobs')),
                  ButtonSegment(value: 'Internship', label: Text('Internships')),
                  ButtonSegment(value: 'Employees', label: Text('People')),
                ],
                selected: {_selectedViewType},
                onSelectionChanged: (newSelection) {
                  setState(() {
                    _selectedViewType = newSelection.first;
                    _loadDataForViewType();
                  });
                },
              ),
            ),
            FutureBuilder<List<dynamic>>(
              future: _dataFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.all(32.0), child: CircularProgressIndicator()));
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error loading data: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(child: Padding(padding: const EdgeInsets.all(32.0), child: Text('No ${_selectedViewType.toLowerCase()} found.')));
                }
                final items = snapshot.data!;
                return _isGridView
                    ? _buildGridView(items, bookmarkNotifier)
                    : _buildListView(items, bookmarkNotifier);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the list view with correct constraints for all card types.
  Widget _buildListView(List<dynamic> items, BookmarkNotifier bookmarkNotifier) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (item is JobModel) {
          // This block now handles BOTH 'Jobs' and 'Internships'
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: AspectRatio(
              // NOTE: A 10/1 ratio will be very short. A common choice is 2/1 or 16/9.
              aspectRatio: 10 / 1,
              child: JobCard(
                job: item,
                onTap: () => context.go('/job/${item.id}', extra: item),
                isBookmarked: bookmarkNotifier.isBookmarked(item.id),
                onBookmarkToggle: () async {
                  try {
                    await bookmarkNotifier.toggleBookmark(item.id);
                  } catch (e) {
                    UIHelper.showErrorSnackbar(context, "Failed to update bookmark: $e");
                  }
                },
              ),
            ),
          );
        } else if (item is UserModel) {
          // This block handles 'People'
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: AspectRatio(
              aspectRatio: 2 / 1,
              child: UserCard(
                user: item,
                onTap: () => context.go('/profile/${item.id}'),
              ),
            ),
          );
        }
        return const SizedBox.shrink(); // Fallback for any other type
      },
    );
  }

  /// Builds the grid view with correct logic for all card types.
  Widget _buildGridView(List<dynamic> items, BookmarkNotifier bookmarkNotifier) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
        // A 1/1 ratio makes perfect squares. For portrait, use < 1.0 (e.g., 0.75)
        childAspectRatio: 1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        if (item is JobModel) {
          // This handles BOTH 'Jobs' and 'Internships'
          return JobCard(
            job: item,
            onTap: () => context.go('/job/${item.id}', extra: item),
            isBookmarked: bookmarkNotifier.isBookmarked(item.id),
            onBookmarkToggle: () async {
              try {
                await bookmarkNotifier.toggleBookmark(item.id);
              } catch (e) {
                UIHelper.showErrorSnackbar(context, "Failed to update bookmark: $e");
              }
            },
          );
        } else if (item is UserModel) {
          // This handles 'People'
          return UserCard(
            user: item,
            onTap: () => context.go('/profile/${item.id}'),
          );
        }
        return const SizedBox.shrink(); // Fallback
      },
    );
  }
}