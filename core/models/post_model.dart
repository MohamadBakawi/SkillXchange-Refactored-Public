import 'package:cloud_firestore/cloud_firestore.dart';

class PostModel {
  final String id;
  final String posterId;
  final String title;
  final String description;
  final String fileName;
  final Timestamp createdAt;

  PostModel({
    required this.id,
    required this.posterId,
    required this.title,
    required this.description,
    required this.fileName,
    required this.createdAt,
  });

  factory PostModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>? ?? {};
    return PostModel(
      id: doc.id,
      posterId: data['poster'] ?? '',
      title: data['title'] ?? 'No Title',
      description: data['description'] ?? 'No Description',
      fileName: data['fileName'] ?? '',
      createdAt: data['timestamp'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'poster': posterId,
      'title': title,
      'description': description,
      'fileName': fileName,
      'timestamp': createdAt,
    };
  }
}