import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/kanban/data/models/task_model.dart';
import 'package:cyberpunk/features/kanban/presentation/widgets/add_task_dialog.dart';
import 'package:cyberpunk/features/kanban/presentation/widgets/github_pr_dialog.dart';
import 'package:cyberpunk/features/kanban/presentation/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:drag_and_drop_lists/drag_and_drop_lists.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cyberpunk/core/utils/status_colors.dart';

class KanbanScreen extends StatefulWidget {
  final String? projectId;
  final String? projectName;

  const KanbanScreen({super.key, this.projectId, this.projectName});

  @override
  State<KanbanScreen> createState() => _KanbanScreenState();
}

class _KanbanScreenState extends State<KanbanScreen> {
  // Columns
  final List<String> _statuses = ['To Do', 'In Progress', 'Review', 'Done'];
  
  // Track tasks currently being updated (for loading indicators)
  final Set<String> _updatingTaskIds = {};

  @override
  Widget build(BuildContext context) {
    // Build query - filter by projectId if provided
    Query query = FirebaseFirestore.instance.collection('tasks');
    if (widget.projectId != null) {
      query = query.where('projectId', isEqualTo: widget.projectId);
    }
    query = query.orderBy('createdAt', descending: true);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.projectName?.toUpperCase() ?? "MOJO HEAD",
          style: AppTheme.darkTheme.textTheme.displayLarge,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_box_outlined, color: AppTheme.neonGreen),
            onPressed: () => showDialog(
              context: context, 
              builder: (c) => AddTaskDialog(projectId: widget.projectId)
            ),
          )
        ],
      ),
      body: Container(
        color: Colors.transparent, // Transparent to show Dashboard background
        child: SafeArea(
          child: StreamBuilder<QuerySnapshot>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: SelectableText( // Use SelectableText so user can copy error
                    "SYSTEM FAILURE: \n${snapshot.error}",
                    style: const TextStyle(color: Colors.red, fontFamily: 'Courier'),
                    textAlign: TextAlign.center,
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen));
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                 return _buildEmptyState();
              }

              // Filter tasks into columns
              final allTasks = snapshot.data!.docs.map((doc) {
                return TaskModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
              }).toList();

              return Padding(
                padding: const EdgeInsets.only(bottom: 80), // Space for BottomNav
                child: DragAndDropLists(
                  children: _buildLists(allTasks),
                  onItemReorder: (int oldItemIndex, int oldListIndex, int newItemIndex, int newListIndex) {
                     _onItemReorder(context, allTasks, oldItemIndex, oldListIndex, newItemIndex, newListIndex);
                  },
                  onListReorder: (a, b) {}, // Disable column reordering
                  axis: Axis.horizontal,
                  listWidth: 350,
                  listDraggingWidth: 350,
                  listPadding: const EdgeInsets.symmetric(horizontal: 10),
                  listDecoration: BoxDecoration(
                    color: AppTheme.cardBackground.withValues(alpha: 0.3),
                    border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.2)),
                    borderRadius: BorderRadius.zero,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }


  List<DragAndDropList> _buildLists(List<TaskModel> allTasks) {
    return _statuses.map((status) {
      final tasksInStatus = allTasks.where((t) => t.status == status).toList();
      Color statusColor = StatusColors.getColor(status);

      return DragAndDropList(
        canDrag: false,
        header: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: statusColor, width: 2)), // 2px colored underline
          ),
          child: Row(
            children: [
               Icon(Icons.circle, size: 8, color: statusColor),
               const SizedBox(width: 10),
               Text(
                status.toUpperCase(),
                style: GoogleFonts.orbitron(
                  color: statusColor, // Colored Text
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "${tasksInStatus.length}",
                   style: GoogleFonts.rajdhani(color: Colors.white),
                ),
              )
            ],
          ),
        ),
        children: tasksInStatus.map((task) {
          return DragAndDropItem(
            canDrag: true,
            child: TaskCard(
              task: task,
              isUpdating: _updatingTaskIds.contains(task.id),
              projectId: widget.projectId,
            ),
          );
        }).toList(),
      );
    }).toList();
  }

  void _onItemReorder(
      BuildContext context,
      List<TaskModel> allTasks,
      int oldItemIndex, 
      int oldListIndex, 
      int newItemIndex, 
      int newListIndex
  ) {
    // STEP 1: Check if moved within same column (no status change)
    if (oldListIndex == newListIndex) {
      // Just reordering within same column - no Firestore update needed
      return;
    }
    
    // STEP 2: Identify the task being moved
    final oldStatus = _statuses[oldListIndex];
    final tasksInOldCol = allTasks.where((t) => t.status == oldStatus).toList();
    
    // Safety check: ensure index is valid
    if (oldItemIndex >= tasksInOldCol.length) {
      return;
    }
    
    final taskToMove = tasksInOldCol[oldItemIndex];
    final newStatus = _statuses[newListIndex];

    // Capture ScaffoldMessenger before async operation (avoid BuildContext across async gap)
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    // STEP 3: If moving to Review, show GitHub PR dialog first
    if (newStatus == 'Review') {
      _showPRDialogAndUpdate(context, taskToMove, newStatus, scaffoldMessenger);
    } else {
      // STEP 4: For other status changes, update directly
      _updateTaskStatus(taskToMove.id, newStatus, scaffoldMessenger, null);
    }
  }

  void _showPRDialogAndUpdate(
    BuildContext context,
    TaskModel task,
    String newStatus,
    ScaffoldMessengerState scaffoldMessenger,
  ) async {
    // Ensure context is still valid
    if (!mounted) return;

    // Fetch project's GitHub repository if projectId is available
    String? githubRepository;
    if (widget.projectId != null) {
      try {
        final projectDoc = await FirebaseFirestore.instance
            .collection('projects')
            .doc(widget.projectId)
            .get();
        
        if (projectDoc.exists) {
          final projectData = projectDoc.data();
          githubRepository = projectData?['githubRepository'] as String?;
        }
      } catch (e) {
        // If error fetching project, continue without repository
      }
    }

    // Ensure context is still valid after async operation
    if (!mounted) return;

    // Show dialog to get PR ID
    final prId = await showDialog<String>(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (dialogContext) => GitHubPRDialog(
        taskTitle: task.title,
        projectId: widget.projectId,
        githubRepository: githubRepository,
      ),
    );

    // Update task status with PR ID (prId can be null if skipped)
    if (mounted) {
      _updateTaskStatus(task.id, newStatus, scaffoldMessenger, prId);
    }
  }

  void _updateTaskStatus(
    String taskId,
    String newStatus,
    ScaffoldMessengerState scaffoldMessenger,
    String? prId,
  ) {
    // Mark as updating
    setState(() {
      _updatingTaskIds.add(taskId);
    });

    // Prepare update data
    final updateData = <String, dynamic>{
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
      'statusHistory': FieldValue.arrayUnion([
        {
          'status': newStatus,
          'timestamp': Timestamp.now(),
        }
      ]),
    };

    // Add PR ID if provided (and not empty)
    if (prId != null && prId.isNotEmpty) {
      updateData['githubPullRequestUrl'] = prId; // Store PR ID in the existing field
    }

    // Update Firestore with audit logging (async)
    FirebaseFirestore.instance
        .collection('tasks')
        .doc(taskId)
        .update(updateData)
        .then((_) {
          // Success - remove loading indicator
          if (mounted) {
            setState(() {
              _updatingTaskIds.remove(taskId);
            });
          }
        })
        .catchError((error) {
          // Error - show feedback and remove loading
          if (mounted) {
            setState(() {
              _updatingTaskIds.remove(taskId);
            });
            
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Failed to update task status: ${error.toString()}',
                  style: GoogleFonts.rajdhani(color: Colors.white),
                ),
                backgroundColor: AppTheme.cyberPink.withValues(alpha: 0.9),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        });
  }
  

  Widget _buildEmptyState() {
    return Center(
      child: GlassmorphicContainer(
        width: 300,
        height: 200,
        borderRadius: 20,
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
            const Icon(Icons.dashboard_customize, size: 48, color: AppTheme.neonGreen),
            const SizedBox(height: 16),
            Text(
              "NO ACTIVE MISSIONS",
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Initialize new task to begin.",
              style: GoogleFonts.rajdhani(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
