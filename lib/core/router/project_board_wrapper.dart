import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/features/kanban/presentation/pages/kanban_screen.dart';
import 'package:flutter/material.dart';

class ProjectBoardWrapper extends StatelessWidget {
  final String projectId;

  const ProjectBoardWrapper({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .get(),
      builder: (context, snapshot) {
        String? projectName;
        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          projectName = data?['name'] as String?;
        }
        return KanbanScreen(
          projectId: projectId,
          projectName: projectName,
        );
      },
    );
  }
}
