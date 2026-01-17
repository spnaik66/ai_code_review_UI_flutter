import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/analytics/presentation/pages/analytics_screen.dart';
import 'package:cyberpunk/features/kanban/presentation/pages/kanban_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;
  bool _isCollapsed = false;

  final List<Widget> _pages = [
    const KanbanScreen(),
    const AnalyticsScreen(),
  ];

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
                     _buildNavItem(0, "OPERATIONS", Icons.view_kanban_outlined),
                     _buildNavItem(1, "ANALYTICS", Icons.analytics_outlined),
                   ],
                 ),
               ),

               // CONTENT AREA
               Expanded(
                 child: IndexedStack(
                   index: _currentIndex,
                   children: _pages,
                 ),
               ),
             ],
           ),
         ],
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData icon) {
    final isSelected = _currentIndex == index;
    
    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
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
}
