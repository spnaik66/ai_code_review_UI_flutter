import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';

class CreateProjectDialog extends StatefulWidget {
  const CreateProjectDialog({super.key});

  @override
  State<CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<CreateProjectDialog> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _githubRepoController = TextEditingController();
  final Set<String> _selectedUserUuids = {}; // Selected user UUIDs
  List<Map<String, String>> _allUsers = []; // List of {uuid, displayName}
  bool _isLoading = false;
  bool _isLoadingUsers = true;

  @override
  void initState() {
    super.initState();
    _loadUsers().then((_) async {
      // Auto-select current user after loading
      final currentUser = AuthService().currentUser;
      if (currentUser != null && mounted) {
        final snapshot = await FirebaseFirestore.instance
            .collection('users')
            .where('uid', isEqualTo: currentUser.uid)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty && mounted) {
          final userUuid = snapshot.docs.first.data()['uuid'] as String?;
          if (userUuid != null) {
            setState(() {
              _selectedUserUuids.add(userUuid);
            });
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _githubRepoController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    try {
      final usersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .get();

      final users = usersSnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'uuid': data['uuid'] as String,
          'displayName': data['displayName'] as String? ?? 'Unknown',
        };
      }).toList();

      setState(() {
        _allUsers = users;
        _isLoadingUsers = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingUsers = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: GlassmorphicContainer(
        width: 600,
        height: 700,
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
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "CREATE PROJECT",
                    style: GoogleFonts.orbitron(
                      color: AppTheme.neonGreen,
                      fontSize: 20,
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

              // Project Name Field
              _buildTextField(
                label: "PROJECT NAME",
                controller: _nameController,
                hint: "Enter project name",
              ),
              const SizedBox(height: 20),

              // Description Field
              _buildTextField(
                label: "DESCRIPTION",
                controller: _descriptionController,
                hint: "Enter project description",
                maxLines: 3,
              ),
              const SizedBox(height: 20),

              // GitHub Repository Field
              _buildTextField(
                label: "GITHUB REPOSITORY",
                controller: _githubRepoController,
                hint: "owner/repo (e.g., username/repository)",
              ),
              const SizedBox(height: 20),

              // Multi-User Selection
              Text(
                "ASSIGN MEMBERS",
                style: GoogleFonts.orbitron(
                  color: AppTheme.neonGreen,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),
              _buildUserSelection(),
              const SizedBox(height: 30),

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

  Widget _buildUserSelection() {
    if (_isLoadingUsers) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: CircularProgressIndicator(color: AppTheme.neonGreen),
        ),
      );
    }

    if (_allUsers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(12.0),
        child: Text(
          "No users available",
          style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 12),
        ),
      );
    }

    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      decoration: BoxDecoration(
        color: AppTheme.darkBackground.withValues(alpha: 0.5),
        border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
      ),
      child: SingleChildScrollView(
        child: Column(
          children: _allUsers.map((user) {
            final isSelected = _selectedUserUuids.contains(user['uuid']);

            return CheckboxListTile(
              title: Text(
                user['displayName'] ?? 'Unknown',
                style: GoogleFonts.rajdhani(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
              value: isSelected,
              activeColor: AppTheme.neonGreen,
              checkColor: AppTheme.darkBackground,
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedUserUuids.add(user['uuid']!);
                  } else {
                    _selectedUserUuids.remove(user['uuid']);
                  }
                });
              },
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    // Validate name
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "PROJECT NAME REQUIRED",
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
      if (currentUser == null) {
        throw Exception("User not authenticated");
      }

      // Get user UUID from Firestore users collection
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      String userUuid;
      if (userDoc.docs.isNotEmpty) {
        userUuid = userDoc.docs.first.data()['uuid'] ?? '';
      } else {
        throw Exception("User UUID not found");
      }

      // Ensure creator is in assigned list
      final assignedTo = Set<String>.from(_selectedUserUuids);
      if (!assignedTo.contains(userUuid)) {
        assignedTo.add(userUuid); // Creator is automatically assigned
      }

      // Create project in Firestore
      await FirebaseFirestore.instance.collection('projects').add({
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'githubRepository': _githubRepoController.text.trim().isNotEmpty
            ? _githubRepoController.text.trim()
            : null,
        'createdBy': userUuid,
        'assignedTo': assignedTo.toList(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Project Created",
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${e.toString()}",
              style: GoogleFonts.orbitron(color: Colors.white),
            ),
            backgroundColor: AppTheme.cyberPink,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}
