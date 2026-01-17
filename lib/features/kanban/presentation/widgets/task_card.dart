import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/core/utils/status_colors.dart';
import 'package:cyberpunk/features/kanban/data/models/task_model.dart';
import 'package:cyberpunk/features/kanban/presentation/widgets/edit_task_dialog.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class TaskCard extends StatefulWidget {
  final TaskModel task;
  final bool isUpdating; // Show loading overlay when status is being updated
  final String? projectId; // Project ID for passing to edit dialog

  const TaskCard({
    super.key, 
    required this.task,
    this.isUpdating = false,
    this.projectId,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard> {
  Timer? _timer;
  Duration _elapsedTime = Duration.zero;
  bool _isRunning = false;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _elapsedTime = Duration(seconds: widget.task.timeSpent ?? 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    setState(() {
      _isRunning = !_isRunning;
    });

    if (_isRunning) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() {
          _elapsedTime += const Duration(seconds: 1);
        });
      });
    } else {
      _timer?.cancel();
    }
  }

  Future<void> _submitForReview() async {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _isScanning = true;
    });

    await Future.delayed(const Duration(seconds: 3));

    try {
      await FirebaseFirestore.instance.collection('tasks').doc(widget.task.id).update({
        'status': 'Review',
        'timeSpent': _elapsedTime.inSeconds,
        'updatedAt': FieldValue.serverTimestamp(), // Track when moved
        'statusHistory': FieldValue.arrayUnion([
          {
            'status': 'Review',
            'timestamp': Timestamp.now(), // Use Timestamp.now() for arrays
          }
        ]),
      });

      if (mounted) {
        setState(() => _isScanning = false);
      }
    } catch (e) {
      if (mounted) {
         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("SYNC ERROR")));
         setState(() => _isScanning = false);
      }
    }
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(d.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(d.inSeconds.remainder(60));
    return "${twoDigits(d.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  String _formatTimeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';
    
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(dateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    // STATUS COLOR LOGIC
    Color statusColor = StatusColors.getColor(widget.task.status);
    
    return Stack(
      children: [
        InkWell(
          onTap: () {
            showDialog(
              context: context,
              builder: (c) => EditTaskDialog(
                task: widget.task,
                projectId: widget.projectId,
              ),
            );
          },
          child: GlassmorphicContainer(
        width: 330,
        height: widget.task.status == 'In Progress' ? 220 : 165, // Adjusted height
        borderRadius: 1.0,
        blur: 20,
        alignment: Alignment.center,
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
            statusColor.withValues(alpha: 0.8), // Border glows with status color
            statusColor.withValues(alpha: 0.1),
          ],
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Title + Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      widget.task.title.toUpperCase(),
                      style: GoogleFonts.rajdhani(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Status Badge Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: statusColor.withValues(alpha: 0.5), width: 0.5),
                    ),
                    child: Text(
                      widget.task.status.toUpperCase(),
                      style: GoogleFonts.orbitron(
                        color: statusColor,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              
              Text(
                DateFormat('MMM d • HH:mm').format(widget.task.createdAt),
                style: GoogleFonts.orbitron(color: Colors.white38, fontSize: 8),
              ),
              const SizedBox(height: 8),
              
              Expanded(
                child: Text(
                  widget.task.description,
                  style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              
              // >>> TIME TRACKER UI (Only for In Progress) <<<
              if (widget.task.status == 'In Progress') ...[
                 const Divider(color: Colors.white10),
                 if (_isScanning)
                    _buildScanningBar()
                 else
                    _buildTimerControls(statusColor),
              ] else ...[
                 const Divider(color: Colors.white10),
                 _buildFooter(),
              ],
            ],
          ),
        ),
      ),
      ),
        // Loading Overlay (when status is being updated)
        if(widget.isUpdating)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(1),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: AppTheme.neonGreen,
                        strokeWidth: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'SYNCING...',
                      style: GoogleFonts.orbitron(
                        color: AppTheme.neonGreen,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTimerControls(Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Digital Clock
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.5)),
            color: Colors.black,
          ),
          child: Text(
            _formatDuration(_elapsedTime),
            style: GoogleFonts.shareTechMono(color: color, fontSize: 14),
          ),
        ),
        
        // Controls
        Row(
          children: [
            IconButton(
              icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
              color: AppTheme.neonGreen,
              onPressed: _toggleTimer,
              iconSize: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple.withValues(alpha: 0.3),
                side: const BorderSide(color: Colors.purpleAccent),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                minimumSize: const Size(0, 24),
              ),
              onPressed: _submitForReview,
              child: Text("REVIEW", style: GoogleFonts.orbitron(fontSize: 10, color: Colors.white)),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildScanningBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("AI SCANNING...", style: GoogleFonts.orbitron(color: Colors.purpleAccent, fontSize: 10)),
        const SizedBox(height: 4),
        const LinearProgressIndicator(
          backgroundColor: Colors.black,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.purpleAccent),
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Tags section
        Expanded(
          child: Row(
            children: widget.task.tags.map((tag) => Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.neonGreen.withValues(alpha: 0.1),
                border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
              ),
              child: Text(
                tag.toUpperCase(),
                style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 8),
              ),
            )).toList(),
          ),
        ),
        // Updated time and assignee
        Row(
          children: [
            // Show last updated time
            if (widget.task.updatedAt != null) ...[
              Text(
                'Updated: ${_formatTimeAgo(widget.task.updatedAt)}',
                style: GoogleFonts.orbitron(
                  color: Colors.white38,
                  fontSize: 8,
                ),
              ),
              const SizedBox(width: 8),
            ],
            // Assignee avatar
            CircleAvatar(
              radius: 12,
              backgroundColor: AppTheme.cardBackground,
              child: Text(
                widget.task.assigneeName.isNotEmpty ? widget.task.assigneeName[0].toUpperCase() : '?',
                style: GoogleFonts.orbitron(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppTheme.darkBackground,
        shape: Border.all(color: AppTheme.cyberPink),
        title: Text("PURGE DATA?", style: GoogleFonts.orbitron(color: AppTheme.cyberPink)),
        content: Text(
          "This action is irreversible. Confirm deletion of protocol?",
          style: GoogleFonts.rajdhani(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text("CANCEL", style: GoogleFonts.orbitron(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('tasks').doc(widget.task.id).delete();
              if (c.mounted) Navigator.pop(c);
            },
            child: Text("DELETE", style: GoogleFonts.orbitron(color: AppTheme.cyberPink)),
          ),
        ],
      ),
    );
  }
}
