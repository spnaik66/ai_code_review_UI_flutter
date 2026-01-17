import 'dart:async';
import 'dart:convert';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

// GitHub token constant

const String _githubToken = "";
const String _apiBaseUrl =
    'http://localhost:8080/api/v1/code_review_ai/pr_review';

class GitHubPRDialog extends StatefulWidget {
  final String taskTitle;
  final String? projectId;
  final String? githubRepository;

  const GitHubPRDialog({
    super.key,
    required this.taskTitle,
    this.projectId,
    this.githubRepository,
  });

  @override
  State<GitHubPRDialog> createState() => _GitHubPRDialogState();
}

class _GitHubPRDialogState extends State<GitHubPRDialog> {
  final _prIdController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _prIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassmorphicContainer(
        width: 500,
        height: 400,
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "GITHUB PULL REQUEST",
                          style: GoogleFonts.orbitron(
                            color: AppTheme.neonGreen,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Task: ${widget.taskTitle}",
                          style: GoogleFonts.rajdhani(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.githubRepository != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            "Repo: ${widget.githubRepository}",
                            style: GoogleFonts.rajdhani(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.neonGreen),
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).pop(null),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // PR ID Field
              _buildTextField(
                label: "PULL REQUEST ID",
                controller: _prIdController,
                hint: "Enter PR number (e.g., 8)",
                keyboardType: TextInputType.number,
              ),

              // Error message
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.cyberPink.withValues(alpha: 0.2),
                    border: Border.all(color: AppTheme.cyberPink),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppTheme.cyberPink,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.rajdhani(
                            color: AppTheme.cyberPink,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const Spacer(),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).pop(null),
                    child: Text(
                      "SKIP",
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
                      backgroundColor: AppTheme.neonGreen.withValues(
                        alpha: 0.2,
                      ),
                      side: const BorderSide(color: AppTheme.neonGreen),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 30,
                        vertical: 15,
                      ),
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
                            "SUBMIT",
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
    TextInputType? keyboardType,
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
          keyboardType: keyboardType,
          style: GoogleFonts.rajdhani(color: Colors.white),
          cursorColor: AppTheme.neonGreen,
          enabled: !_isLoading,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.rajdhani(color: Colors.white30),
            filled: true,
            fillColor: AppTheme.darkBackground.withValues(alpha: 0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(
                color: AppTheme.neonGreen.withValues(alpha: 0.3),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(
                color: AppTheme.neonGreen.withValues(alpha: 0.3),
              ),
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

  Future<void> _submit() async {
    final prIdText = _prIdController.text.trim();

    // Validate PR ID
    if (prIdText.isEmpty) {
      setState(() {
        _errorMessage = "Please enter a Pull Request ID";
      });
      return;
    }

    final prId = int.tryParse(prIdText);
    if (prId == null) {
      setState(() {
        _errorMessage = "PR ID must be a valid number";
      });
      return;
    }

    // Validate repository
    if (widget.githubRepository == null || widget.githubRepository!.isEmpty) {
      setState(() {
        _errorMessage = "GitHub repository not found for this project";
      });
      return;
    }

    // Get current user uid
    final currentUser = AuthService().currentUser;
    if (currentUser == null) {
      setState(() {
        _errorMessage = "User not authenticated";
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Try to call API, but ignore errors and continue
    try {
      // Prepare API request body
      final requestBody = {
        'repo': widget.githubRepository,
        'prId': prId,
        'githubToken': _githubToken,
        'userId': currentUser.uid,
      };

      // Make API call (ignore errors)
      try {
        await http
            .post(
              Uri.parse(_apiBaseUrl),
              headers: {'Content-Type': 'application/json'},
              body: json.encode(requestBody),
            )
            .timeout(
              const Duration(seconds: 100),
              onTimeout: () {
                throw TimeoutException('Request timed out after 30 seconds');
              },
            );
        // API call succeeded, but we continue regardless
      } catch (apiError) {
        // Ignore API errors and continue with task update
        // API error is silently ignored
      }
    } catch (e) {
      // Ignore any other errors and continue
    }

    // Always return PR ID regardless of API success/failure
    if (mounted) {
      Navigator.of(context).pop(prIdText);
    }
  }
}
