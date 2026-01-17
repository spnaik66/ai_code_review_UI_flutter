import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:cyberpunk/features/kanban/data/models/project_model.dart';
import 'package:cyberpunk/features/kanban/presentation/widgets/create_project_dialog.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class ProjectsListScreen extends StatefulWidget {
  const ProjectsListScreen({super.key});

  @override
  State<ProjectsListScreen> createState() => _ProjectsListScreenState();
}

class _ProjectsListScreenState extends State<ProjectsListScreen> {
  bool _hasShownDialog = false;

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.neonGreen),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          "PROJECTS",
          style: AppTheme.darkTheme.textTheme.displayLarge,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        color: Colors.transparent,
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('uid', isEqualTo: currentUser.uid)
                .limit(1)
                .snapshots(),
            builder: (context, userSnapshot) {
              if (!userSnapshot.hasData ||
                  userSnapshot.data == null ||
                  userSnapshot.data!.docs.isEmpty) {
                return _buildEmptyState(context, showCreate: false);
              }

              final userData =
                  userSnapshot.data!.docs.first.data() as Map<String, dynamic>;
              final userUuid = userData['uuid'] as String?;
              if (userUuid == null) {
                return _buildEmptyState(context, showCreate: false);
              }

              // Stream projects where user is creator or assigned
              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('projects')
                    .where('assignedTo', arrayContains: userUuid)
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: SelectableText(
                        "SYSTEM FAILURE: \n${snapshot.error}",
                        style: const TextStyle(
                          color: Colors.red,
                          fontFamily: 'Courier',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.neonGreen,
                      ),
                    );
                  }

                  final projects =
                      snapshot.data?.docs.map((doc) {
                        return ProjectModel.fromMap(
                          doc.data() as Map<String, dynamic>,
                          doc.id,
                        );
                      }).toList() ??
                      [];

                  // Automatically show create dialog if no projects and haven't shown yet
                  if (projects.isEmpty && !_hasShownDialog) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && !_hasShownDialog) {
                        setState(() {
                          _hasShownDialog = true;
                        });
                        showDialog(
                          context: context,
                          barrierDismissible:
                              false, // Prevent dismissing without creating
                          builder: (c) => const CreateProjectDialog(),
                        );
                      }
                    });
                  }

                  // Show empty state if no projects, otherwise show grid
                  if (projects.isEmpty) {
                    return _buildEmptyState(context, showCreate: true);
                  }

                  // Reset dialog flag if projects exist
                  if (projects.isNotEmpty && _hasShownDialog) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {
                          _hasShownDialog = false;
                        });
                      }
                    });
                  }

                  return _buildProjectsGrid(context, projects);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProjectsGrid(BuildContext context, List<ProjectModel> projects) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 20,
          mainAxisSpacing: 20,
          childAspectRatio: 1.2,
        ),
        itemCount: projects.length + 1, // +1 for create card
        itemBuilder: (context, index) {
          if (index == 0) {
            // Create Project Card (first item)
            return _buildCreateProjectCard(context);
          }
          // Project Tile
          final project = projects[index - 1];
          return _buildProjectTile(context, project);
        },
      ),
    );
  }

  Widget _buildCreateProjectCard(BuildContext context) {
    return InkWell(
      onTap: () => showDialog(
        context: context,
        builder: (c) => const CreateProjectDialog(),
      ),
      child: GlassmorphicContainer(
        width: double.infinity,
        height: double.infinity,
        borderRadius: 1.0,
        blur: 20,
        alignment: Alignment.center,
        border: 2,
        linearGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.cardBackground.withValues(alpha: 0.6),
            AppTheme.cardBackground.withValues(alpha: 0.4),
          ],
        ),
        borderGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.neonGreen.withValues(alpha: 0.6),
            AppTheme.neonGreen.withValues(alpha: 0.2),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, size: 48, color: AppTheme.neonGreen),
            const SizedBox(height: 16),
            Text(
              "CREATE PROJECT",
              style: GoogleFonts.orbitron(
                color: AppTheme.neonGreen,
                fontSize: 14,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectTile(BuildContext context, ProjectModel project) {
    return InkWell(
      onTap: () {
        // Navigate to project board
        context.go('/operations/project/${project.id}');
      },
      child: GlassmorphicContainer(
        width: double.infinity,
        height: double.infinity,
        borderRadius: 1.0,
        blur: 20,
        alignment: Alignment.topLeft,
        border: 1,
        linearGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.cardBackground.withValues(alpha: 0.8),
            AppTheme.cardBackground.withValues(alpha: 0.5),
          ],
        ),
        borderGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.neonBlue.withValues(alpha: 0.5),
            AppTheme.neonBlue.withValues(alpha: 0.1),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      project.name.toUpperCase(),
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: AppTheme.neonGreen,
                    size: 16,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Text(
                  project.description.isEmpty
                      ? "No description"
                      : project.description,
                  style: GoogleFonts.rajdhani(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    color: AppTheme.neonGreen,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "${project.assignedTo.length} MEMBER${project.assignedTo.length != 1 ? 'S' : ''}",
                    style: GoogleFonts.orbitron(
                      color: AppTheme.neonGreen,
                      fontSize: 8,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, {required bool showCreate}) {
    return Center(
      child: GlassmorphicContainer(
        width: 400,
        height: 300,
        borderRadius: 1.0,
        blur: 20,
        alignment: Alignment.center,
        border: 1,
        linearGradient: LinearGradient(
          colors: [
            AppTheme.cardBackground.withValues(alpha: 0.8),
            AppTheme.cardBackground.withValues(alpha: 0.5),
          ],
        ),
        borderGradient: LinearGradient(
          colors: [
            AppTheme.neonGreen.withValues(alpha: 0.5),
            AppTheme.neonGreen.withValues(alpha: 0.1),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_outlined, size: 64, color: AppTheme.neonGreen),
            const SizedBox(height: 24),
            Text(
              "NO PROJECTS",
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              showCreate
                  ? "Create your first project to begin."
                  : "Unable to load projects.",
              style: GoogleFonts.rajdhani(color: Colors.white70),
            ),
            if (showCreate) ...[
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => showDialog(
                  context: context,
                  builder: (c) => const CreateProjectDialog(),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonGreen.withValues(alpha: 0.2),
                  side: const BorderSide(color: AppTheme.neonGreen),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                ),
                child: Text(
                  "CREATE PROJECT",
                  style: GoogleFonts.orbitron(
                    color: AppTheme.neonGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
