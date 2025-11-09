import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:workxchange/core/models/post_model.dart';
import 'package:workxchange/core/providers/auth_notifier.dart';
import 'package:workxchange/core/providers/dropbox_auth_notifier.dart';
import 'package:workxchange/core/services/firestore_service.dart';
import 'package:workxchange/core/utils/ui_helper.dart';

// Main Screen
class InformaticsScreen extends StatefulWidget {
  const InformaticsScreen({super.key});

  @override
  State<InformaticsScreen> createState() => _InformaticsScreenState();
}

class _InformaticsScreenState extends State<InformaticsScreen> {
  Future<List<PostModel>>? _postsFuture;
  bool _isUploading = false;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _postsFuture = _fetchPosts();
  }

  Future<List<PostModel>> _fetchPosts() {
    return context.read<FirestoreService>().fetchRecentInformaticsPosts();
  }

  Future<void> _refreshPosts() async {
    setState(() {
      _postsFuture = _fetchPosts();
    });
  }

  // --- Dropbox and File Logic (kept in UI layer due to tight coupling with state) ---

  Future<void> _uploadFileToDropbox({
    required DropboxAuthNotifier dropboxNotifier,
    required Uint8List fileBytes,
    required String fileName,
    required String userId,
  }) async {
    final String userFolderPath = '/$userId';
    final String dropboxFilePath = '$userFolderPath/$fileName';

    // Simplified ensure folder exists logic
    await http.post(
      Uri.parse('https://api.dropboxapi.com/2/files/create_folder_v2'),
      headers: {
        'Authorization': 'Bearer ${dropboxNotifier.accessToken}',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'path': userFolderPath, 'autorename': false}),
    ); // We ignore errors here, like "folder already exists"

    final response = await http.post(
      Uri.parse('https://content.dropboxapi.com/2/files/upload'),
      headers: {
        'Authorization': 'Bearer ${dropboxNotifier.accessToken}',
        'Dropbox-API-Arg': jsonEncode({
          'path': dropboxFilePath, 'mode': 'add', 'autorename': true, 'mute': false
        }),
        'Content-Type': 'application/octet-stream',
      },
      body: fileBytes,
    );

    if (response.statusCode != 200) {
      if(response.statusCode == 401) await dropboxNotifier.handleTokenError();
      throw Exception('Upload failed: ${response.body}');
    }
  }

  Future<void> _handlePostCreation(DropboxAuthNotifier dropboxNotifier) async {
    final user = context.read<AuthNotifier>().user;
    if (user == null) {
      UIHelper.showErrorSnackbar(context, "You must be logged in to post.");
      return;
    }

    // 1. Get Title and Description
    final details = await _showPostDetailsDialog();
    if (details == null) return; // User cancelled

    // 2. Pick File
    FilePickerResult? result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.single.bytes == null) {

      return;
    }
    final file = result.files.single;

    setState(() => _isUploading = true);
    try {
      // 3. Upload to Dropbox
      await _uploadFileToDropbox(
        dropboxNotifier: dropboxNotifier,
        fileBytes: file.bytes!,
        fileName: file.name,
        userId: user.uid,
      );

      // 4. Create Firestore Document
      await context.read<FirestoreService>().createInformaticsPost(
        title: details['title']!,
        description: details['description']!,
        fileName: file.name,
        posterId: user.uid,
      );

      UIHelper.showSuccessSnackbar(context, "Post created successfully!");
      _refreshPosts();
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Failed to create post: $e");
    } finally {
      if(mounted) setState(() => _isUploading = false);
    }
  }

  Future<Map<String, String>?> _showPostDetailsDialog() async {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final descController = TextEditingController();
    
    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Informatics Post'),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => v!.isEmpty ? 'Title is required' : null,
            ),
            TextFormField(
              controller: descController,
              decoration: const InputDecoration(labelText: 'Description'),
              validator: (v) => v!.isEmpty ? 'Description is required' : null,
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, {
                  'title': titleController.text,
                  'description': descController.text,
                });
              }
            },
            child: const Text('Next: Select File'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dropboxNotifier = context.watch<DropboxAuthNotifier>();
    final authNotifier = context.watch<AuthNotifier>();
    final bool isCompany = false; // Placeholder, adjust as needed from user profile

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market Informatics'),
        actions: [
          IconButton(
            icon: Icon(dropboxNotifier.isAuthenticated ? Icons.cloud_done : Icons.cloud_off),
            tooltip: dropboxNotifier.isAuthenticated ? 'Dropbox Connected' : 'Connect Dropbox',
            onPressed: dropboxNotifier.isAuthenticating
              ? null
              : (dropboxNotifier.isAuthenticated ? dropboxNotifier.logout : dropboxNotifier.authenticate),
          ),
            IconButton(
    icon: const Icon(Icons.bar_chart),
    tooltip: 'View Statistics',
    onPressed: () => context.go('/informatics/stats'),
  ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshPosts,
        child: FutureBuilder<List<PostModel>>(
          future: _postsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text("Error: ${snapshot.error}"));
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text("No informatics posts found."));
            }
            final posts = snapshot.data!;
            return ListView.builder(
              itemCount: posts.length,
              itemBuilder: (context, index) {
                return PostCard(
                  post: posts[index],
                  dropboxAuthNotifier: dropboxNotifier,
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: (authNotifier.isAuthenticated && !isCompany)
        ? FloatingActionButton.extended(
            onPressed: _isUploading || !dropboxNotifier.isAuthenticated
                ? null
                : () => _handlePostCreation(dropboxNotifier),
            label: Text(_isUploading ? 'Uploading...' : 'New Post'),
            icon: _isUploading
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.add_chart_rounded),
            tooltip: !dropboxNotifier.isAuthenticated ? 'Connect to Dropbox to post' : 'Create a new informatics post',
          )
        : null,
    );
  }
}

// Post Card Widget
class PostCard extends StatelessWidget {
  final PostModel post;
  final DropboxAuthNotifier dropboxAuthNotifier;

  const PostCard({
    super.key,
    required this.post,
    required this.dropboxAuthNotifier,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text(post.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(post.description),
        trailing: post.fileName.isNotEmpty
            ? Icon(Icons.attach_file, color: Theme.of(context).primaryColor)
            : null,
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PostDetailPage(
                post: post,
                dropboxAuthNotifier: dropboxAuthNotifier,
              ),
            ),
          );
        },
      ),
    );
  }
}

// Post Detail Page
class PostDetailPage extends StatefulWidget {
  final PostModel post;
  final DropboxAuthNotifier dropboxAuthNotifier;

  const PostDetailPage({
    super.key,
    required this.post,
    required this.dropboxAuthNotifier,
  });

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  bool _isDownloading = false;

  Future<void> _downloadFile() async {
    if (!widget.dropboxAuthNotifier.isAuthenticated) {
      UIHelper.showErrorSnackbar(context, "Please connect to Dropbox to download.");
      return;
    }
    setState(() => _isDownloading = true);
    try {
      final String dropboxFilePath = '/${widget.post.posterId}/${widget.post.fileName}';
      
      // For Web, get a temporary link and launch it
      if (kIsWeb) {
        final response = await http.post(
          Uri.parse('https://api.dropboxapi.com/2/files/get_temporary_link'),
          headers: {
            'Authorization': 'Bearer ${widget.dropboxAuthNotifier.accessToken}',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'path': dropboxFilePath}),
        );
        if (response.statusCode != 200) throw Exception(response.body);
        final url = jsonDecode(response.body)['link'];
        await launchUrl(Uri.parse(url));
        UIHelper.showSuccessSnackbar(context, "Download started in your browser.");
      } else { // For Mobile
        if (await Permission.storage.request().isDenied) {
          throw Exception("Storage permission denied.");
        }
        final directory = await getApplicationDocumentsDirectory();
        final savePath = '${directory.path}/${widget.post.fileName}';
        
        final response = await http.get(
          Uri.parse('https://content.dropboxapi.com/2/files/download'),
          headers: {
            'Authorization': 'Bearer ${widget.dropboxAuthNotifier.accessToken}',
            'Dropbox-API-Arg': jsonEncode({'path': dropboxFilePath}),
          },
        );
        if (response.statusCode != 200) throw Exception(response.body);
        
        final file = File(savePath);
        await file.writeAsBytes(response.bodyBytes);
        UIHelper.showSuccessSnackbar(context, "File saved to $savePath");
      }
    } catch (e) {
      UIHelper.showErrorSnackbar(context, "Download failed: $e");
    } finally {
      if(mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isOwner = FirebaseAuth.instance.currentUser?.uid == widget.post.posterId;
    return Scaffold(
      appBar: AppBar(title: Text(widget.post.title)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.post.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text(widget.post.description),
            const Divider(height: 30),
            if (widget.post.fileName.isNotEmpty)
              ElevatedButton.icon(
                onPressed: _isDownloading ? null : _downloadFile,
                icon: _isDownloading
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.download),
                label: Text(_isDownloading ? 'Downloading...' : 'Download: ${widget.post.fileName}'),
              ),
            // TODO: Add delete functionality for the owner
          ],
        ),
      ),
    );
  }
}