import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:cyberpunk/features/review_preference/presentation/widgets/create_review_item_dialog.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';

class ReviewPreferenceScreen extends StatefulWidget {
  const ReviewPreferenceScreen({super.key});

  @override
  State<ReviewPreferenceScreen> createState() => _ReviewPreferenceScreenState();
}

class _ReviewPreferenceScreenState extends State<ReviewPreferenceScreen> {
  bool _isLoading = false;
  bool _codeReviewEnabled = false;
  bool _performanceReviewEnabled = false;
  List<Map<String, dynamic>> _codeReviewItems = [];
  List<Map<String, dynamic>> _performanceReviewItems = [];
  Set<String> _selectedCodeReviewIds = {}; // Selected code review item IDs
  Set<String> _selectedPerformanceReviewIds = {}; // Selected performance review item IDs

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) return;

    try {
      // Get user UUID
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userDoc.docs.isEmpty) return;

      final userUuid = userDoc.docs.first.data()['uuid'] as String?;
      if (userUuid == null) return;

      // Load review preferences
      final prefsDoc = await FirebaseFirestore.instance
          .collection('reviewPreferences')
          .doc(userUuid)
          .get();

      if (prefsDoc.exists && mounted) {
        final data = prefsDoc.data();
        if (data != null) {
          setState(() {
            _codeReviewEnabled = data['codeReviewEnabled'] as bool? ?? false;
            _performanceReviewEnabled = data['performanceReviewEnabled'] as bool? ?? false;
            // Load selected items
            _selectedCodeReviewIds = Set<String>.from(
              (data['selectedCodeReviewIds'] as List<dynamic>?)?.map((e) => e.toString()) ?? []
            );
            _selectedPerformanceReviewIds = Set<String>.from(
              (data['selectedPerformanceReviewIds'] as List<dynamic>?)?.map((e) => e.toString()) ?? []
            );
          });
        }
      }

      // Load review items
      _loadReviewItems(userUuid);
    } catch (e) {
      // Handle error silently or show snackbar
    }
  }

  Future<void> _loadReviewItems(String userUuid) async {
    try {
      // Load code review items
      final codeReviewSnapshot = await FirebaseFirestore.instance
          .collection('reviewItems')
          .where('userUuid', isEqualTo: userUuid)
          .where('type', isEqualTo: 'codeReview')
          .get();

      // Load performance review items
      final performanceReviewSnapshot = await FirebaseFirestore.instance
          .collection('reviewItems')
          .where('userUuid', isEqualTo: userUuid)
          .where('type', isEqualTo: 'performanceReview')
          .get();

      if (mounted) {
        setState(() {
          _codeReviewItems = codeReviewSnapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'title': data['title'] ?? '',
              'description': data['description'] ?? '',
            };
          }).toList();

          _performanceReviewItems = performanceReviewSnapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'id': doc.id,
              'title': data['title'] ?? '',
              'description': data['description'] ?? '',
            };
          }).toList();
        });
      }
    } catch (e) {
      // Handle error
    }
  }

  Future<void> _savePreferences() async {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) return;

    setState(() => _isLoading = true);

    try {
      // Get user UUID
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .get();

      if (userDoc.docs.isEmpty) {
        throw Exception("User UUID not found");
      }

      final userUuid = userDoc.docs.first.data()['uuid'] as String?;
      if (userUuid == null) {
        throw Exception("User UUID not found");
      }

      // Save review preferences
      await FirebaseFirestore.instance
          .collection('reviewPreferences')
          .doc(userUuid)
          .set({
        'codeReviewEnabled': _codeReviewEnabled,
        'performanceReviewEnabled': _performanceReviewEnabled,
        'selectedCodeReviewIds': _selectedCodeReviewIds.toList(),
        'selectedPerformanceReviewIds': _selectedPerformanceReviewIds.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Preferences Saved",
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

  Future<void> _showCreateDialog(String type, String userUuid) async {
    final result = await showDialog(
      context: context,
      builder: (context) => CreateReviewItemDialog(reviewType: type),
    );

    if (result != null && mounted) {
      // Save to Firestore
      try {
        await FirebaseFirestore.instance.collection('reviewItems').add({
          'userUuid': userUuid,
          'type': type,
          'title': result['title'],
          'description': result['description'],
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Reload items
        _loadReviewItems(userUuid);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Error creating item: ${e.toString()}",
                style: GoogleFonts.orbitron(color: Colors.white),
              ),
              backgroundColor: AppTheme.cyberPink,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthService().currentUser;
    
    return FutureBuilder<String?>(
      future: currentUser != null
          ? FirebaseFirestore.instance
              .collection('users')
              .where('uid', isEqualTo: currentUser.uid)
              .limit(1)
              .get()
              .then((snapshot) => snapshot.docs.isNotEmpty
                  ? snapshot.docs.first.data()['uuid'] as String?
                  : null)
          : Future.value(null),
      builder: (context, snapshot) {
        final currentUserUuid = snapshot.data;
        
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            title: Text(
              "REVIEW PREFERENCES",
              style: AppTheme.darkTheme.textTheme.displayLarge,
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            centerTitle: true,
          ),
          body: Container(
            color: Colors.transparent,
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                const SizedBox(height: 20),
                
                // Code Review Section
                if (currentUserUuid != null)
                  _buildReviewTypeSection(
                    title: "CODE REVIEW",
                    enabled: _codeReviewEnabled,
                    items: _codeReviewItems,
                    selectedIds: _selectedCodeReviewIds,
                    onToggle: (value) => setState(() => _codeReviewEnabled = value),
                    onSelectionChanged: (selectedIds) => setState(() => _selectedCodeReviewIds = selectedIds),
                    onCreate: () => _showCreateDialog('codeReview', currentUserUuid),
                    type: 'codeReview',
                  ),

                if (currentUserUuid != null) const SizedBox(height: 30),

                // Performance Review Section
                if (currentUserUuid != null)
                  _buildReviewTypeSection(
                    title: "PERFORMANCE REVIEW",
                    enabled: _performanceReviewEnabled,
                    items: _performanceReviewItems,
                    selectedIds: _selectedPerformanceReviewIds,
                    onToggle: (value) => setState(() => _performanceReviewEnabled = value),
                    onSelectionChanged: (selectedIds) => setState(() => _selectedPerformanceReviewIds = selectedIds),
                    onCreate: () => _showCreateDialog('performanceReview', currentUserUuid),
                    type: 'performanceReview',
                  ),

                const SizedBox(height: 40),

                // Save Button
                Center(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _savePreferences,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonGreen.withValues(alpha: 0.2),
                      side: const BorderSide(color: AppTheme.neonGreen),
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 18),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: AppTheme.neonGreen,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            "SAVE PREFERENCES",
                            style: GoogleFonts.orbitron(
                              color: AppTheme.neonGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                  ),
                ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }


  Widget _buildReviewTypeSection({
    required String title,
    required bool enabled,
    required List<Map<String, dynamic>> items,
    required Set<String> selectedIds,
    required ValueChanged<bool> onToggle,
    required ValueChanged<Set<String>> onSelectionChanged,
    required VoidCallback onCreate,
    required String type,
  }) {
    // Calculate dynamic height based on items
    final baseHeight = enabled ? (items.isEmpty ? 200.0 : 300.0) : 120.0;
    final itemsHeight = items.length * 70.0;
    final totalHeight = enabled ? (baseHeight + itemsHeight) : 120.0;
    
    return GlassmorphicContainer(
      width: double.infinity,
      height: totalHeight.clamp(120.0, 600.0).toDouble(), // Min 120, max 600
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
          AppTheme.cyberPink.withValues(alpha: 0.5),
          AppTheme.cyberPink.withValues(alpha: 0.1),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: GoogleFonts.orbitron(
                    color: AppTheme.cyberPink,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                Switch(
                  value: enabled,
                  onChanged: onToggle,
                  activeColor: AppTheme.cyberPink,
                ),
              ],
            ),
            if (enabled) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add, color: AppTheme.cyberPink),
                label: Text(
                  "CREATE",
                  style: GoogleFonts.orbitron(
                    color: AppTheme.cyberPink,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.cyberPink.withValues(alpha: 0.2),
                  side: const BorderSide(color: AppTheme.cyberPink),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
              if (items.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "SELECT ITEMS",
                      style: GoogleFonts.orbitron(
                        color: Colors.white70,
                        fontSize: 10,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Text(
                      "${selectedIds.length} SELECTED",
                      style: GoogleFonts.orbitron(
                        color: AppTheme.cyberPink,
                        fontSize: 10,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: (items.length * 70.0).clamp(0.0, 400.0),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final itemId = item['id'] as String;
                      final isSelected = selectedIds.contains(itemId);
                      
                      return InkWell(
                        onTap: () {
                          final newSelection = Set<String>.from(selectedIds);
                          if (isSelected) {
                            newSelection.remove(itemId);
                          } else {
                            newSelection.add(itemId);
                          }
                          onSelectionChanged(newSelection);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.cyberPink.withValues(alpha: 0.2)
                                : AppTheme.darkBackground.withValues(alpha: 0.5),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.cyberPink
                                  : AppTheme.cyberPink.withValues(alpha: 0.3),
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Checkbox(
                                value: isSelected,
                                onChanged: (value) {
                                  final newSelection = Set<String>.from(selectedIds);
                                  if (value == true) {
                                    newSelection.add(itemId);
                                  } else {
                                    newSelection.remove(itemId);
                                  }
                                  onSelectionChanged(newSelection);
                                },
                                activeColor: AppTheme.cyberPink,
                                checkColor: AppTheme.darkBackground,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['title'] ?? '',
                                      style: GoogleFonts.orbitron(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['description'] ?? '',
                                      style: GoogleFonts.rajdhani(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
