import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';

class CreateReviewItemDialog extends StatefulWidget {
  final String reviewType; // 'codeReview' or 'performanceReview'

  const CreateReviewItemDialog({super.key, required this.reviewType});

  @override
  State<CreateReviewItemDialog> createState() => _CreateReviewItemDialogState();
}

class _CreateReviewItemDialogState extends State<CreateReviewItemDialog> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reviewTypeLabel = widget.reviewType == 'codeReview' 
        ? 'CODE REVIEW' 
        : 'PERFORMANCE REVIEW';

    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassmorphicContainer(
        width: 500,
        height: 450,
        borderRadius: 1.0,
        blur: 20,
        alignment: Alignment.center,
        border: 1,
        linearGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.cardBackground.withValues(alpha: 0.9),
            AppTheme.cardBackground.withValues(alpha: 0.7),
          ],
        ),
        borderGradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.neonGreen.withValues(alpha: 0.8),
            AppTheme.neonGreen.withValues(alpha: 0.2),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "CREATE $reviewTypeLabel",
                    style: GoogleFonts.orbitron(
                      color: AppTheme.neonGreen,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.neonGreen),
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Title Field
              _buildTextField(
                label: "TITLE",
                controller: _titleController,
                hint: "Enter review item title",
              ),
              const SizedBox(height: 20),

              // Description Field
              _buildTextField(
                label: "DESCRIPTION",
                controller: _descriptionController,
                hint: "Enter review item description",
                maxLines: 4,
              ),
              const SizedBox(height: 40),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      "CANCEL",
                      style: GoogleFonts.orbitron(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonGreen.withValues(alpha: 0.2),
                      side: const BorderSide(color: AppTheme.neonGreen),
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: AppTheme.neonGreen,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            "CREATE",
                            style: GoogleFonts.orbitron(
                              color: AppTheme.neonGreen,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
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

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.orbitron(
            color: AppTheme.neonGreen,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: GoogleFonts.rajdhani(color: Colors.white),
          cursorColor: AppTheme.neonGreen,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.rajdhani(color: Colors.white30),
            filled: true,
            fillColor: AppTheme.darkBackground.withValues(alpha: 0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppTheme.neonGreen),
            ),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ],
    );
  }

  void _submit() {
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

    // Return the data to parent
    Navigator.of(context).pop({
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'type': widget.reviewType,
    });
  }
}
