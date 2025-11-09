// file: lib/features/job_discovery/ui/screens/advanced_search_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workxchange/core/models/job_model.dart';
import 'package:workxchange/core/models/user_model.dart';

import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';
import 'package:workxchange/features/job_discovery/ui/widgets/job_card.dart';
import 'package:workxchange/features/job_discovery/ui/widgets/user_card.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  bool _isSearchingUsers = false;
  bool _isLoading = false;
  List<JobModel> _jobResults = [];
  List<UserModel> _userResults = [];

  // All your TextEditingControllers
  final _titleController = TextEditingController();
  final _skillController = TextEditingController();
  // ... add all other controllers ...

  Future<void> _performSearch() async {
    setState(() => _isLoading = true);
    _jobResults = [];
    _userResults = [];

    try {
      final firestoreService = context.read<FirestoreService>();
      if (_isSearchingUsers) {
        final filters = {'skills': _skillController.text.trim()}; // Example
        _userResults = await firestoreService.searchUsers(filters);
      } else {
        final filters = {'title': _titleController.text.trim()}; // Example
        _jobResults = await firestoreService.searchJobs(filters);
      }
    } catch (e) {
      if (mounted) UIHelper.showErrorSnackbar(context, "Search failed: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // AI search, dialogs, etc. would go here.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Advanced Search"),
        actions: [
          // AI Assist Button
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            onPressed: () { /* TODO: Implement AI Dialog */ },
          ),
        ],
      ),
      body: Column(
        children: [
          // --- Search Form Area ---
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Toggle for Job/User Search
                SwitchListTile(
                  title: Text(_isSearchingUsers ? "Searching for Users" : "Searching for Jobs"),
                  value: _isSearchingUsers,
                  onChanged: (value) => setState(() => _isSearchingUsers = value),
                ),
                // Conditionally show form fields
                if (_isSearchingUsers)
                  TextFormField(controller: _skillController, decoration: const InputDecoration(labelText: 'User Skills'))
                else
                  TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Job Title')),
                
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _performSearch,
                  child: const Text("Search"),
                )
              ],
            ),
          ),

          // --- Results Area ---
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _jobResults.isEmpty && _userResults.isEmpty
                    ? const Center(child: Text("No results found."))
                    : ListView.builder(
                        itemCount: _isSearchingUsers ? _userResults.length : _jobResults.length,
                        itemBuilder: (context, index) {
                          if (_isSearchingUsers) {
                            return UserCard(user: _userResults[index]);
                          } else {
                            return JobCard(job: _jobResults[index]);
                          }
                        },
                      ),
          ),
        ],
      ),
    );
  }
}