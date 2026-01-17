import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddTaskDialog extends StatefulWidget {
  final String? projectId;

  const AddTaskDialog({super.key, this.projectId});

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _priority = 'Medium';
  bool _isLoading = false;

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
        height: 520,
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
                "NEW TASK",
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
                style: GoogleFonts.orbitron(color: AppTheme.neonBlue, fontSize: 12, letterSpacing: 1),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  border: Border.all(color: AppTheme.neonBlue.withValues(alpha: 0.6)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _priority,
                    dropdownColor: AppTheme.cardBackground,
                    style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 16),
                    icon: const Icon(Icons.arrow_drop_down, color: AppTheme.neonBlue),
                    isExpanded: true,
                    items: ['High', 'Medium', 'Low'].map((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => _priority = val!),
                  ),
                ),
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
                  // Create Task Button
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
                            "CREATE TASK",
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

    setState(() => _isLoading = true);

    try {
      // Get current user UUID from Firestore
      final currentUser = AuthService().currentUser;
      String? userUuid;
      
      if (currentUser != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .where('uid', isEqualTo: currentUser.uid)
            .limit(1)
            .get();

        if (userDoc.docs.isNotEmpty) {
          userUuid = userDoc.docs.first.data()['uuid'] as String?;
        }
      }

      // Add document to Firestore with audit logging
      final taskData = <String, dynamic>{
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'priority': _priority,
        'status': 'To Do',
        'createdAt': FieldValue.serverTimestamp(), // Use server timestamp
        'updatedAt': FieldValue.serverTimestamp(), // Initialize as same as createdAt
        'statusHistory': [
          {
            'status': 'To Do',
            'timestamp': Timestamp.now(), // Use Timestamp.now() - serverTimestamp() not supported in arrays
          }
        ], // Initialize with first status entry
        'tags': [], // Empty list for now
        'assigneeName': 'Unassigned', // Default assignee name
      };

      // Add userId if available
      if (userUuid != null) {
        taskData['userId'] = userUuid;
      }

      // Add projectId if provided
      if (widget.projectId != null) {
        taskData['projectId'] = widget.projectId;
      }

      await FirebaseFirestore.instance.collection('tasks').add(taskData);
      
      if (mounted) {
        // Close dialog
        Navigator.of(context).pop();
        
        // Show success SnackBar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Task Uploaded",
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
              "Failed to create task:\n$e",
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
