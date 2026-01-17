import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String status; // 'To Do', 'In Progress', 'Review', 'Done'
  final String priority; // 'High', 'Medium', 'Low'
  final List<String> tags;
  final String assigneeName;
  final DateTime createdAt;
  final DateTime? updatedAt; // Last update timestamp
  final List<Map<String, dynamic>> statusHistory; // Audit trail of status changes
  final int? timeSpent; // In seconds
  final String? githubPullRequestUrl; // GitHub PR URL when moved to Review
  final String? scoreJson; // JSON string containing score data
  final String? userId; // User UUID who owns this task

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.tags,
    required this.assigneeName,
    required this.createdAt,
    this.updatedAt,
    required this.statusHistory,
    this.timeSpent,
    this.githubPullRequestUrl,
    this.scoreJson,
    this.userId,
  });

  factory TaskModel.fromMap(Map<String, dynamic> data, String docId) {
    // Parse statusHistory
    List<Map<String, dynamic>> history = [];
    if (data['statusHistory'] != null) {
      final rawHistory = data['statusHistory'] as List<dynamic>;
      history = rawHistory.map((item) {
        final map = item as Map<String, dynamic>;
        return {
          'status': map['status'] ?? '',
          'timestamp': (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
        };
      }).toList();
    }

    return TaskModel(
      id: docId,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      status: data['status'] ?? 'To Do',
      priority: data['priority'] ?? 'Medium',
      tags: List<String>.from(data['tags'] ?? []),
      assigneeName: data['assigneeName'] ?? 'Unassigned',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      statusHistory: history,
      timeSpent: data['timeSpent'],
      githubPullRequestUrl: data['githubPullRequestUrl'] as String?,
      scoreJson: data['scoreJson'] as String?,
      userId: data['userId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    // Convert statusHistory back to Firestore format
    final historyForFirestore = statusHistory.map((item) {
      return {
        'status': item['status'],
        'timestamp': item['timestamp'] is DateTime 
            ? Timestamp.fromDate(item['timestamp'] as DateTime)
            : item['timestamp'],
      };
    }).toList();

    return {
      'title': title,
      'description': description,
      'status': status,
      'priority': priority,
      'tags': tags,
      'assigneeName': assigneeName,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'statusHistory': historyForFirestore,
      'timeSpent': timeSpent ?? 0,
      'githubPullRequestUrl': githubPullRequestUrl,
      'scoreJson': scoreJson,
      'userId': userId,
    };
  }
}
