import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectModel {
  final String id;
  final String name;
  final String description;
  final String? githubRepository; // GitHub repository name
  final String createdBy; // User UUID
  final List<String> assignedTo; // List of user UUIDs
  final DateTime createdAt;
  final DateTime? updatedAt;

  ProjectModel({
    required this.id,
    required this.name,
    required this.description,
    this.githubRepository,
    required this.createdBy,
    required this.assignedTo,
    required this.createdAt,
    this.updatedAt,
  });

  factory ProjectModel.fromMap(Map<String, dynamic> data, String docId) {
    return ProjectModel(
      id: docId,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      githubRepository: data['githubRepository'] as String?,
      createdBy: data['createdBy'] ?? '',
      assignedTo: List<String>.from(data['assignedTo'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'githubRepository': githubRepository,
      'createdBy': createdBy,
      'assignedTo': assignedTo,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Check if user has access to this project
  bool hasAccess(String userUuid) {
    return createdBy == userUuid || assignedTo.contains(userUuid);
  }
}
