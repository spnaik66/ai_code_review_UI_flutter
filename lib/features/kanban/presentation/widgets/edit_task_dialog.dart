import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/kanban/data/models/task_model.dart';
import 'package:cyberpunk/features/kanban/presentation/widgets/github_pr_dialog.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EditTaskDialog extends StatefulWidget {
  final TaskModel task;
  final String? projectId; // Project ID for fetching repository
  
  const EditTaskDialog({super.key, required this.task, this.projectId});

  @override
  State<EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<EditTaskDialog> {
  late TextEditingController _titleController;
  late TextEditingController _descController;
  late String _priority;
  late String _status;
  late String _originalStatus; // Track original status to detect changes
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descController = TextEditingController(text: widget.task.description);
    _priority = widget.task.priority;
    _status = widget.task.status;
    _originalStatus = widget.task.status; // Store original status for comparison
  }
  
  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassmorphicContainer(
        width: 450,
        height: 600,
        borderRadius: 1.0,
        blur: 20,
        alignment: Alignment.center,
        border: 1,
        linearGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.cardBackground.withValues(alpha: 0.9),
            AppTheme.darkBackground.withValues(alpha: 0.8),
          ],
        ),
        borderGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.neonBlue.withValues(alpha: 0.8), // Neon Cyan border
            AppTheme.neonBlue.withValues(alpha: 0.3),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "EDIT TASK",
                style: GoogleFonts.orbitron(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.neonBlue,
                  letterSpacing: 2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              
              _buildInput("TITLE", _titleController),
              const SizedBox(height: 16),
              _buildInput("DESCRIPTION", _descController, maxLines: 3),
              const SizedBox(height: 16),
              
              // Priority Dropdown
              Text(
                "PRIORITY",
                style: GoogleFonts.orbitron(
                  color: AppTheme.neonBlue,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              _buildDropdown(
                ['High', 'Medium', 'Low'],
                _priority,
                (val) => setState(() => _priority = val),
              ),
              const SizedBox(height: 16),
              
              // Status Dropdown
              Text(
                "STATUS",
                style: GoogleFonts.orbitron(
                  color: AppTheme.neonBlue,
                  fontSize: 12,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              _buildDropdown(
                ['To Do', 'In Progress', 'Review', 'Done'],
                _status,
                (val) => setState(() => _status = val),
              ),
              
              const Spacer(),
              
              // Buttons Row
              Row(
                children: [
                  // Cancel Button
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: Colors.grey.withValues(alpha: 0.5)),
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                      ),
                      onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                      child: Text(
                        "CANCEL",
                        style: GoogleFonts.orbitron(
                          color: Colors.grey,
                          fontSize: 14,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Update Task Button
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppTheme.neonBlue.withValues(alpha: 0.2),
                        side: const BorderSide(color: AppTheme.neonBlue, width: 1.5),
                        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                      ),
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading 
                        ? const SizedBox(
                            width: 20, 
                            height: 20, 
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.neonBlue,
                            ),
                          )
                        : Text(
                            "UPDATE TASK",
                            style: GoogleFonts.orbitron(
                              color: AppTheme.neonBlue,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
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
  
  Widget _buildDropdown(List<String> items, String value, Function(String) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        border: Border.all(color: AppTheme.neonBlue.withValues(alpha: 0.6)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: AppTheme.cardBackground,
          style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
          icon: const Icon(Icons.arrow_drop_down, color: AppTheme.neonBlue),
          isExpanded: true,
          items: items.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
          onChanged: (val) => onChanged(val!),
        ),
      ),
    );
  }

  Widget _buildInput(String label, TextEditingController controller, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: AppTheme.neonBlue,
            fontSize: 12,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: AppTheme.cardBackground,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppTheme.neonBlue.withValues(alpha: 0.4)),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppTheme.neonBlue, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    // Validate title
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "TITLE REQUIRED",
            style: GoogleFonts.orbitron(color: Colors.white),
          ),
          backgroundColor: AppTheme.cyberPink,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    // Check if status is being changed to "Review"
    String? prId;
    if (_status == 'Review' && _status != _originalStatus) {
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

      if (!mounted) return;

      // Show dialog to get PR ID
      prId = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => GitHubPRDialog(
          taskTitle: _titleController.text.trim(),
          projectId: widget.projectId,
          githubRepository: githubRepository,
        ),
      );

      if (!mounted) return;
    }

    setState(() => _isLoading = true);

    try {
      // Prepare update data
      final updateData = <String, dynamic>{
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'priority': _priority,
        'status': _status,
        'updatedAt': FieldValue.serverTimestamp(), // Always update timestamp
      };

      // If status changed, append to statusHistory
      if (_status != _originalStatus) {
        updateData['statusHistory'] = FieldValue.arrayUnion([
          {
            'status': _status,
            'timestamp': Timestamp.now(), // Use Timestamp.now() - serverTimestamp() not supported in arrays
          }
        ]);
      }

      // Add PR ID if provided (when status changed to Review)
      if (prId != null && prId.isNotEmpty) {
        updateData['githubPullRequestUrl'] = prId;
      }

      // Update document in Firestore with audit logging
      await FirebaseFirestore.instance.collection('tasks').doc(widget.task.id).update(updateData);
      
      if (mounted) {
        // Close dialog
        Navigator.of(context).pop();
        
        // Show success SnackBar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Task Updated",
              style: GoogleFonts.orbitron(color: Colors.white),
            ),
            backgroundColor: AppTheme.neonGreen,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        
        // Show error alert dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppTheme.cardBackground,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            title: Text(
              "ERROR",
              style: GoogleFonts.orbitron(
                color: AppTheme.cyberPink,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              "Failed to update task:\n$e",
              style: GoogleFonts.rajdhani(color: Colors.white),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  "OK",
                  style: GoogleFonts.orbitron(color: AppTheme.neonBlue),
                ),
              ),
            ],
          ),
        );
      }
    }
  }
}
