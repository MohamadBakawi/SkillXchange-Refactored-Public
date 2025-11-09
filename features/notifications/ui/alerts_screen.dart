// file: lib/features/profile_management/ui/screens/base_profile_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


/// An abstract base class to handle the shared structure and logic of profile pages.
/// Subclasses (UserProfileScreen, CompanyProfileScreen) will provide the specific content.
abstract class BaseProfileScreen extends StatefulWidget {
  final String documentId;

  const BaseProfileScreen({super.key, required this.documentId});
}

abstract class BaseProfileScreenState<T extends BaseProfileScreen> extends State<T> {
  late Future<DocumentSnapshot?> _dataFuture;
  final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;
  bool get isOwner => currentUserId == widget.documentId;

  @override
  void initState() {
    super.initState();
    _dataFuture = fetchData();
  }

  /// Triggers a re-fetch of the profile data from Firestore.
  void refreshData() {
    setState(() {
      _dataFuture = fetchData();
    });
  }

  // --- Abstract Methods: These MUST be implemented by subclasses ---

  /// The specific Firestore query to fetch the profile document.
  Future<DocumentSnapshot?> fetchData();

  /// The title to be displayed in the AppBar based on the fetched data.
  String getAppBarTitle(Map<String, dynamic> data);

  /// The list of action widgets for the AppBar (e.g., Edit, Logout, Report).
  List<Widget> buildAppBarActions(BuildContext context, Map<String, dynamic> data);

  /// The main content widget for the profile body, built with the fetched data.
  Widget buildProfileContent(BuildContext context, Map<String, dynamic> data);

  // --- Shared Build Method: The common UI structure ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The main UI structure is defined here once.
      body: FutureBuilder<DocumentSnapshot?>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || !(snapshot.data?.exists ?? false)) {
            final error = snapshot.hasError ? snapshot.error.toString() : "Profile not found.";
            return Scaffold(
              appBar: AppBar(title: const Text("Error")),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text("Error: $error"),
                ),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          return RefreshIndicator(
            onRefresh: () async => refreshData(),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  title: Text(getAppBarTitle(data)),
                  actions: buildAppBarActions(context, data),
                  pinned: true,
                  elevation: 1.0,
                  backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
                  foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
                ),
                // The unique content provided by the subclass is rendered here.
                SliverToBoxAdapter(
                  child: buildProfileContent(context, data),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}