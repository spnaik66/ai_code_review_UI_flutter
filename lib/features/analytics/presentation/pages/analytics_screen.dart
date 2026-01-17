import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/kanban/data/models/task_model.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:glassmorphism/glassmorphism.dart';
import 'package:google_fonts/google_fonts.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int _touchedIndex = -1;
  int _touchedBarIndex = -1;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('tasks').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.neonGreen));
        }

        final tasks = snapshot.data!.docs.map((doc) {
          return TaskModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        }).toList();

        // Calculate Metrics
        final totalTasks = tasks.length;
        final todoCount = tasks.where((t) => t.status == 'To Do').length;
        final progressCount = tasks.where((t) => t.status == 'In Progress').length;
        final reviewCount = tasks.where((t) => t.status == 'Review').length;
        final doneCount = tasks.where((t) => t.status == 'Done').length;
        
        final highPriCount = tasks.where((t) => t.priority == 'High').length;
        final medPriCount = tasks.where((t) => t.priority == 'Medium').length;
        final lowPriCount = tasks.where((t) => t.priority == 'Low').length;

        // Velocity approximation (Tasks done)
        final velocity = doneCount;

        return SingleChildScrollView(
          padding: const EdgeInsets.only(top: 100, left: 20, right: 20, bottom: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("LIVE DATA STREAM", style: AppTheme.darkTheme.textTheme.displayMedium),
              const SizedBox(height: 20),
              
              // Summary / Velocity Card
              _buildVelocityCard(velocity, totalTasks),
              const SizedBox(height: 30),

              // PIE CHART: STATUS
              Text("PROJECT STATUS", style: GoogleFonts.orbitron(color: AppTheme.neonBlue, fontSize: 16)),
              const SizedBox(height: 10),
              _buildGlassChartContainer(
                height: 300,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: PieChart(
                        PieChartData(
                          pieTouchData: PieTouchData(
                            touchCallback: (FlTouchEvent event, pieTouchResponse) {
                              setState(() {
                                if (!event.isInterestedForInteractions ||
                                    pieTouchResponse == null ||
                                    pieTouchResponse.touchedSection == null) {
                                  _touchedIndex = -1;
                                  return;
                                }
                                _touchedIndex = pieTouchResponse.touchedSection!.touchedSectionIndex;
                              });
                            },
                          ),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                          sections: [
                            _buildPieSection(todoCount, 'To Do', Colors.cyanAccent, 0),
                            _buildPieSection(progressCount, 'In Progress', Colors.purpleAccent, 1),
                            _buildPieSection(reviewCount, 'Review', Colors.amberAccent, 2),
                            _buildPieSection(doneCount, 'Done', AppTheme.neonGreen, 3),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLegendItem("TO DO", Colors.cyanAccent),
                          _buildLegendItem("IN PROGRESS", Colors.purpleAccent),
                          _buildLegendItem("REVIEW", Colors.amberAccent),
                          _buildLegendItem("DONE", AppTheme.neonGreen),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // BAR CHART: PRIORITY
              Text("PRIORITY BREAKDOWN", style: GoogleFonts.orbitron(color: AppTheme.cyberPink, fontSize: 16)),
              const SizedBox(height: 10),
              _buildGlassChartContainer(
                height: 250,
                child: BarChart(
                  BarChartData(
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppTheme.cardBackground,
                        tooltipBorder: const BorderSide(color: AppTheme.neonGreen),
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          String label;
                          switch (group.x.toInt()) {
                            case 0: label = 'HIGH'; break;
                            case 1: label = 'MED'; break;
                            case 2: label = 'LOW'; break;
                            default: label = '';
                          }
                          return BarTooltipItem(
                            '$label\n',
                            const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            children: [
                              TextSpan(text: (rod.toY - 1).toInt().toString(), style: const TextStyle(color: AppTheme.neonGreen)),
                            ],
                          );
                        },
                      ),
                      touchCallback: (FlTouchEvent event, barTouchResponse) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              barTouchResponse == null ||
                              barTouchResponse.spot == null) {
                            _touchedBarIndex = -1;
                            return;
                          }
                          _touchedBarIndex = barTouchResponse.spot!.touchedBarGroupIndex;
                        });
                      },
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            const style = TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10);
                            switch (value.toInt()) {
                              case 0: return const Text('HIGH', style: style);
                              case 1: return const Text('MED', style: style);
                              case 2: return const Text('LOW', style: style);
                              default: return const Text('');
                            }
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      _buildBarGroup(0, highPriCount.toDouble(), AppTheme.cyberPink),
                      _buildBarGroup(1, medPriCount.toDouble(), Colors.amber),
                      _buildBarGroup(2, lowPriCount.toDouble(), Colors.cyan),
                    ],
                    gridData: FlGridData(show: false),
                  ),
                ),
              ),
              const SizedBox(height: 80), // Bottom padding
            ],
          ),
        );
      },
    );
  }

  PieChartSectionData _buildPieSection(int count, String title, Color color, int index) {
    final isTouched = index == _touchedIndex;
    final double radius = isTouched ? 60 : 50;
    final double fontSize = isTouched ? 14 : 10;
    final value = count.toDouble();

    return PieChartSectionData(
      color: color,
      value: value == 0 ? 0.001 : value, // Prevent 0-size crash/invisibility if desired, or handle simpler
      title: value > 0 ? '${value.toInt()}' : '', // Hide 0
      radius: radius,
      titleStyle: GoogleFonts.orbitron(
        fontSize: fontSize,
        fontWeight: FontWeight.bold,
        color: AppTheme.darkBackground,
      ),
      badgeWidget: isTouched && value > 0 ? _buildBadge(title, color) : null,
      badgePositionPercentageOffset: 1.3,
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.darkBackground,
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 10)),
    );
  }

  BarChartGroupData _buildBarGroup(int x, double y, Color color) {
    final isTouched = _touchedBarIndex == x;
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y + 1.0, // Small offset so 0 is visible as a flat line or handle 0 logic
          color: isTouched ? color.withValues(alpha: 1.0) : color.withValues(alpha: 0.7),
          width: 22,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: 20, // Max scale assumption - for dynamic scaling, find max Y first
            color: AppTheme.cardBackground.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }

  Widget _buildGlassChartContainer({required Widget child, required double height}) {
    return GlassmorphicContainer(
      width: double.infinity,
      height: height,
      borderRadius: 20,
      blur: 20,
      alignment: Alignment.center,
      border: 1,
      linearGradient: LinearGradient(
        colors: [
           AppTheme.cardBackground.withValues(alpha: 0.6),
           AppTheme.cardBackground.withValues(alpha: 0.3),
        ],
      ),
      borderGradient: LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.2),
          Colors.white.withValues(alpha: 0.05),
        ],
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _buildVelocityCard(int doneCount, int total) {
    return GlassmorphicContainer(
      width: double.infinity,
      height: 100,
      borderRadius: 20,
      blur: 20,
      alignment: Alignment.center,
      border: 1,
      linearGradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
           AppTheme.neonGreen.withValues(alpha: 0.2),
           AppTheme.cardBackground.withValues(alpha: 0.5),
        ],
      ),
      borderGradient: LinearGradient(
        colors: [
          AppTheme.neonGreen.withValues(alpha: 0.8),
          AppTheme.neonGreen.withValues(alpha: 0.1),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.speed, color: AppTheme.neonGreen, size: 40),
          const SizedBox(width: 20),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "TOTAL VELOCITY",
                style: GoogleFonts.orbitron(color: AppTheme.neonGreen, fontSize: 12),
              ),
              Text(
                "$doneCount / $total MISSIONS",
                style: GoogleFonts.rajdhani(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 12, height: 12, color: color),
          const SizedBox(width: 8),
          Text(label, style: GoogleFonts.rajdhani(color: Colors.white, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
