// file: lib/features/profile_management/ui/screens/base_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  void refreshData() {
    setState(() {
      _dataFuture = fetchData();
    });
  }

  // --- Abstract Methods: These MUST be implemented by subclasses ---

  Future<DocumentSnapshot?> fetchData();

  // <<< FIX: Parameter changed from Map<String, dynamic> to DocumentSnapshot >>>
  String getAppBarTitle(DocumentSnapshot doc);

  // <<< FIX: Parameter changed from Map<String, dynamic> to DocumentSnapshot >>>
  List<Widget> buildAppBarActions(BuildContext context, DocumentSnapshot doc);

  // <<< FIX: Parameter changed from Map<String, dynamic> to DocumentSnapshot >>>
  Widget buildProfileContent(BuildContext context, DocumentSnapshot doc);

  // --- Shared Build Method ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<DocumentSnapshot?>( // <<< FIX: Type changed to DocumentSnapshot?
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData || !(snapshot.data?.exists ?? false)) {
            final error = snapshot.hasError ? snapshot.error.toString() : "Profile not found.";
            return Scaffold(appBar: AppBar(title: const Text("Error")), body: Center(child: Text("Could not load profile: $error")));
          }

          // --- This is now a DocumentSnapshot ---
          final DocumentSnapshot doc = snapshot.data!;

          return RefreshIndicator(
            onRefresh: () async => refreshData(),
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  title: Text(getAppBarTitle(doc)), // Pass the snapshot
                  actions: buildAppBarActions(context, doc), // Pass the snapshot
                  pinned: true,
                  elevation: 1.0,
                  backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
                  foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
                ),
                SliverToBoxAdapter(
                  child: buildProfileContent(context, doc), // Pass the snapshot
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}