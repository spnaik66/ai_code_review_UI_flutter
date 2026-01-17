import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardScreen extends StatefulWidget {
  final Widget child;

  const DashboardScreen({super.key, required this.child});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isCollapsed = false;

  // Get current route index based on URL
  int _getCurrentIndex() {
    final router = GoRouter.of(context);
    final location = router.routerDelegate.currentConfiguration.uri.path;
    switch (location) {
      case '/operations':
        return 0;
      case '/analytics':
        return 1;
      case '/review-preference':
        return 2;
      default:
        // Check if it's a project route
        if (location.startsWith('/operations/project/')) {
          return 0;
        }
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackground,
      body: Stack(
         children: [
           // Background - Cyberpunk gradient (removed NetworkImage to avoid loading errors)
           Positioned.fill(
             child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.darkBackground,
                      AppTheme.cardBackground.withValues(alpha: 0.3),
                      AppTheme.darkBackground,
                    ],
                  ),
                ),
             ),
           ),
           
           Row(
             children: [
               // COLLAPSIBLE SIDEBAR
               AnimatedContainer(
                 duration: const Duration(milliseconds: 300),
                 curve: Curves.easeInOut,
                 width: _isCollapsed ? 80 : 250, // Toggle Width
                 decoration: BoxDecoration(
                   color: AppTheme.cardBackground.withValues(alpha: 0.5),
                   border: Border(right: BorderSide(color: AppTheme.neonGreen.withValues(alpha: 0.3))),
                 ),
                 child: Column(
                   children: [
                     const SizedBox(height: 20),
                     
                     // Toggle Button (Header Action)
                     Align(
                       alignment: _isCollapsed ? Alignment.center : Alignment.centerRight,
                       child: IconButton(
                         icon: Icon(
                           _isCollapsed ? Icons.keyboard_double_arrow_right : Icons.keyboard_double_arrow_left,
                           color: AppTheme.neonGreen,
                         ),
                         onPressed: () => setState(() => _isCollapsed = !_isCollapsed),
                       ),
                     ),
                     
                     const SizedBox(height: 20),
                     
                     // App Logo / Title
                     if (!_isCollapsed)
                       Padding(
                         padding: const EdgeInsets.symmetric(horizontal: 20.0),
                         child: Column(
                           crossAxisAlignment: CrossAxisAlignment.start,
                           children: [
                             Text("MOJO", style: GoogleFonts.orbitron(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2)),
                             Text("HEAD IN WALL", style: GoogleFonts.rajdhani(fontSize: 14, color: AppTheme.neonGreen, letterSpacing: 4)),
                           ],
                         ),
                       )
                     else 
                       // Collapsed Logo Icon
                       Container(
                         height: 40, width: 40,
                         decoration: BoxDecoration(
                           shape: BoxShape.circle,
                           border: Border.all(color: AppTheme.neonGreen),
                         ),
                         child: Center(child: Text("M", style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontWeight: FontWeight.bold))),
                       ),

                     const SizedBox(height: 60),
                     
                     // Nav Items
                    _buildNavItem(0, "OPERATIONS", Icons.view_kanban_outlined, '/operations'),
                    _buildNavItem(1, "ANALYTICS", Icons.analytics_outlined, '/analytics'),
                    _buildNavItem(2, "REVIEW PREFERENCE", Icons.settings_outlined, '/review-preference'),
                    
                    const Spacer(),
                    
                    // User Profile Section
                    _buildUserProfile(),
                   ],
                 ),
               ),

              // CONTENT AREA - Use child from router
               Expanded(
                child: widget.child,
               ),
             ],
           ),
         ],
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData icon, String route) {
    final isSelected = _getCurrentIndex() == index;
    
    return InkWell(
      onTap: () {
        // Navigate to route - this updates the URL
        context.go(route);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        padding: EdgeInsets.symmetric(vertical: 16, horizontal: _isCollapsed ? 0 : 20),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.neonGreen.withValues(alpha: 0.1) : Colors.transparent,
          border: isSelected ? Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.5)) : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisAlignment: _isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            Icon(icon, color: isSelected ? AppTheme.neonGreen : Colors.grey, size: 24),
            
            if (!_isCollapsed) ...[
              const SizedBox(width: 16),
              Flexible( // Flexible prevents overflow during animation
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: isSelected 
                      ? GoogleFonts.orbitron(color: Colors.white, fontSize: 14, letterSpacing: 1.5)
                      : GoogleFonts.rajdhani(color: Colors.grey, fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfile() {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('uid', isEqualTo: currentUser.uid)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || 
            snapshot.data == null || 
            snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final userData = snapshot.data!.docs.first.data() as Map<String, dynamic>;
        final displayName = userData['displayName'] as String? ?? 'User';
        final userUuid = userData['uuid'] as String? ?? '';

        // Generate avatar color based on user UUID (deterministic random)
        final avatarColor = _generateAvatarColor(userUuid);
        final initials = _getInitials(displayName);

        return Container(
          margin: EdgeInsets.all(_isCollapsed ? 8 : 12),
          padding: EdgeInsets.all(_isCollapsed ? 8 : 12),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground.withValues(alpha: 0.3),
            border: Border.all(color: AppTheme.neonGreen.withValues(alpha: 0.3)),
            borderRadius: BorderRadius.circular(4),
          ),
          child: _isCollapsed
              ? // Collapsed: Just avatar
              CircleAvatar(
                  radius: 20,
                  backgroundColor: avatarColor,
                  child: Text(
                    initials,
                    style: GoogleFonts.orbitron(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : // Expanded: Avatar + Name
              Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: avatarColor,
                      child: Text(
                        initials,
                        style: GoogleFonts.orbitron(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            displayName.toUpperCase(),
                            style: GoogleFonts.orbitron(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'ONLINE',
                            style: GoogleFonts.rajdhani(
                              color: AppTheme.neonGreen,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  // Generate deterministic color based on string (for consistent avatar color)
  Color _generateAvatarColor(String seed) {
    final colors = [
      AppTheme.neonGreen,
      AppTheme.neonBlue,
      AppTheme.cyberPink,
      const Color(0xFFFFAB40), // Orange
      const Color(0xFFE040FB), // Purple
      const Color(0xFF69F0AE), // Green Accent
    ];

    // Generate index from string hash
    int hash = 0;
    for (int i = 0; i < seed.length; i++) {
      hash = seed.codeUnitAt(i) + ((hash << 5) - hash);
    }
    final index = hash.abs() % colors.length;
    return colors[index];
  }

  // Get initials from displayName (e.g., "Agent (github)" -> "AG")
  String _getInitials(String displayName) {
    // Extract first letter from codename and first letter from username in brackets
    final parts = displayName.split('(');
    if (parts.length > 1) {
      final codename = parts[0].trim();
      final username = parts[1].replaceAll(')', '').trim();
      if (codename.isNotEmpty && username.isNotEmpty) {
        return '${codename[0].toUpperCase()}${username[0].toUpperCase()}';
      }
      if (codename.isNotEmpty) {
        return codename[0].toUpperCase();
      }
    }
    
    // Fallback: first two letters
    if (displayName.length >= 2) {
      return displayName.substring(0, 2).toUpperCase();
    }
    if (displayName.isNotEmpty) {
      return displayName[0].toUpperCase();
    }
    return 'U';
  }
}
