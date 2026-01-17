import 'package:cloud_firestore/cloud_firestore.dart';

class PRPerformanceScoreModel {
  final String id;
  final String userId; // User UUID
  final String? taskId; // Optional task ID if linked to a task
  final String? prUrl; // GitHub PR URL
  final String scoreJson; // JSON string containing score data
  final DateTime createdAt;
  final DateTime? updatedAt;

  PRPerformanceScoreModel({
    required this.id,
    required this.userId,
    this.taskId,
    this.prUrl,
    required this.scoreJson,
    required this.createdAt,
    this.updatedAt,
  });

  factory PRPerformanceScoreModel.fromMap(Map<String, dynamic> data, String docId) {
    return PRPerformanceScoreModel(
      id: docId,
      userId: data['userId'] ?? '',
      taskId: data['taskId'] as String?,
      prUrl: data['prUrl'] as String?,
      scoreJson: data['scoreJson'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'taskId': taskId,
      'prUrl': prUrl,
      'scoreJson': scoreJson,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }
}
