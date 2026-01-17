import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cyberpunk/core/theme/app_theme.dart';
import 'package:cyberpunk/features/analytics/data/models/pr_performance_score_model.dart';
import 'package:cyberpunk/features/analytics/data/models/score_model.dart';
import 'package:cyberpunk/features/auth/data/auth_service.dart';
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
  String? _currentUserUid;
  bool _isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadUserUid();
  }

  Future<void> _loadUserUid() async {
    final currentUser = AuthService().currentUser;
    if (currentUser == null) {
      setState(() => _isLoadingUser = false);
      return;
    }

    // userId in prPerformanceScores equals uid from Firebase Auth
    setState(() {
      _currentUserUid = currentUser.uid;
      _isLoadingUser = false;
    });
  }

  List<ScoreModel> _parseScores(List<PRPerformanceScoreModel> prScores) {
    if (prScores.isEmpty) return [];

    final scores = <ScoreModel>[];
    for (final prScore in prScores) {
      if (prScore.scoreJson.isNotEmpty) {
        try {
          // Use tryParse for better performance
          final jsonMap =
              jsonDecode(prScore.scoreJson) as Map<String, dynamic>?;
          if (jsonMap != null) {
            scores.add(ScoreModel.fromJson(jsonMap));
          }
        } catch (e) {
          // Skip invalid JSON silently
          continue;
        }
      }
    }
    return scores;
  }

  Map<String, dynamic> _calculateAverages(List<ScoreModel> scores) {
    if (scores.isEmpty) {
      return {
        'overallScore': 0.0,
        'quality': 0.0,
        'impact': 0.0,
        'qualityScore': 0.0,
        'impactScore': 0.0,
        'la': 0.0,
        'ld': 0.0,
        'cc': 0.0,
        'tc': 0.0,
        'sp': 0.0,
        'totalChurn': 0.0,
      };
    }

    double sumOverall = 0, sumQuality = 0, sumImpact = 0;
    double sumQualityScore = 0, sumImpactScore = 0;
    int sumLA = 0, sumLD = 0, sumCC = 0, sumTC = 0, sumSP = 0;
    int countOverall = 0, countQuality = 0, countImpact = 0;
    int countQualityScore = 0, countImpactScore = 0;
    int countLA = 0, countLD = 0, countCC = 0, countTC = 0, countSP = 0;

    for (final score in scores) {
      if (score.overallScore != null) {
        sumOverall += score.overallScore!;
        countOverall++;
      }
      if (score.metrics?.quality != null) {
        sumQuality += score.metrics!.quality!;
        countQuality++;
      }
      if (score.metrics?.impact != null) {
        sumImpact += score.metrics!.impact!;
        countImpact++;
      }
      if (score.qualityScore != null) {
        sumQualityScore += score.qualityScore!;
        countQualityScore++;
      }
      if (score.impactScore != null) {
        sumImpactScore += score.impactScore!;
        countImpactScore++;
      }
      if (score.derivedMetrics?.la != null) {
        sumLA += score.derivedMetrics!.la!;
        countLA++;
      }
      if (score.derivedMetrics?.ld != null) {
        sumLD += score.derivedMetrics!.ld!;
        countLD++;
      }
      if (score.derivedMetrics?.cc != null) {
        sumCC += score.derivedMetrics!.cc!;
        countCC++;
      }
      if (score.derivedMetrics?.tc != null) {
        sumTC += score.derivedMetrics!.tc!;
        countTC++;
      }
      if (score.derivedMetrics?.sp != null) {
        sumSP += score.derivedMetrics!.sp!;
        countSP++;
      }
    }

    return {
      'overallScore': countOverall > 0 ? sumOverall / countOverall : 0.0,
      'quality': countQuality > 0 ? sumQuality / countQuality : 0.0,
      'impact': countImpact > 0 ? sumImpact / countImpact : 0.0,
      'qualityScore': countQualityScore > 0
          ? sumQualityScore / countQualityScore
          : 0.0,
      'impactScore': countImpactScore > 0
          ? sumImpactScore / countImpactScore
          : 0.0,
      'la': countLA > 0 ? sumLA / countLA : 0.0,
      'ld': countLD > 0 ? sumLD / countLD : 0.0,
      'cc': countCC > 0 ? sumCC / countCC : 0.0,
      'tc': countTC > 0 ? sumTC / countTC : 0.0,
      'sp': countSP > 0 ? sumSP / countSP : 0.0,
      'totalChurn':
          (sumLA + sumLD) /
          (countLA > 0 || countLD > 0 ? (countLA + countLD) : 1),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUser) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.neonGreen),
      );
    }

    if (_currentUserUid == null) {
      return Center(
        child: Text(
          "USER NOT FOUND",
          style: GoogleFonts.orbitron(color: Colors.white70),
        ),
      );
    }

    // Use FutureBuilder for initial load, then StreamBuilder for updates
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance
          .collection('prPerformanceScores')
          .where('userId', isEqualTo: _currentUserUid)
          .limit(100) // Limit to prevent loading too many documents
          .get()
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('Request timed out after 10 seconds');
            },
          ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.neonGreen),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.cyberPink,
                  size: 64,
                ),
                const SizedBox(height: 20),
                Text(
                  "ERROR LOADING DATA",
                  style: GoogleFonts.orbitron(
                    color: AppTheme.cyberPink,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  snapshot.error.toString(),
                  style: GoogleFonts.rajdhani(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: Text(
                    "RETRY",
                    style: GoogleFonts.orbitron(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    size: 64,
                    color: Colors.white54,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "NO SCORE DATA AVAILABLE",
                    style: GoogleFonts.orbitron(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "No performance scores found for your user.\nScore data will appear when PRs are reviewed.",
                    style: GoogleFonts.rajdhani(
                      color: Colors.white54,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Parse scores asynchronously to avoid blocking UI
        final prScores = snapshot.data!.docs
            .map(
              (doc) => PRPerformanceScoreModel.fromMap(
                doc.data() as Map<String, dynamic>,
                doc.id,
              ),
            )
            .toList();

        final scores = _parseScores(prScores);

        if (scores.isEmpty) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    size: 64,
                    color: Colors.white54,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "NO SCORE DATA AVAILABLE",
                    style: GoogleFonts.orbitron(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Found ${prScores.length} score(s), but unable to parse the data.",
                    style: GoogleFonts.rajdhani(
                      color: Colors.white54,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        final averages = _calculateAverages(scores);

        return SingleChildScrollView(
          padding: const EdgeInsets.only(
            top: 100,
            left: 20,
            right: 20,
            bottom: 40,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "CODE REVIEW ANALYTICS",
                style: AppTheme.darkTheme.textTheme.displayMedium,
              ),
              const SizedBox(height: 20),

              // Header: Overall Score Gauge + Reason
              _buildOverallScoreHeader(
                averages['overallScore'] as double,
                scores.isNotEmpty ? scores.first.reason : null,
              ),
              const SizedBox(height: 30),

              // Left Panel: Radar Chart (Quality vs Impact)
              Text(
                "QUALITY vs IMPACT",
                style: GoogleFonts.orbitron(
                  color: AppTheme.neonBlue,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _buildRadarChart(
                averages['quality'] as double,
                averages['impact'] as double,
              ),
              const SizedBox(height: 30),

              // Donut Chart: Lines Added vs Deleted
              Text(
                "CODE CHURN",
                style: GoogleFonts.orbitron(
                  color: AppTheme.cyberPink,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _buildDonutChart(
                averages['la'] as double,
                averages['ld'] as double,
                averages['totalChurn'] as double,
              ),
              const SizedBox(height: 30),

              // Key Metrics Row
              Row(
                children: [
                  Expanded(
                    child: _buildComplexityGauge(averages['cc'] as double),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildTestCoverageAlert(averages['tc'] as double),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildStoryPointsBadge(averages['sp'] as double),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // Impact Score Bar Chart
              Text(
                "IMPACT SCORE",
                style: GoogleFonts.orbitron(
                  color: AppTheme.neonGreen,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _buildImpactScoreBar(averages['impactScore'] as double),
              const SizedBox(height: 30),

              // Quality Score Bar Chart
              Text(
                "QUALITY SCORE",
                style: GoogleFonts.orbitron(
                  color: AppTheme.cyberPink,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              _buildQualityScoreBar(averages['qualityScore'] as double),
              const SizedBox(height: 30),

              // Detailed Metrics Grid
              Text(
                "DETAILED METRICS",
                style: GoogleFonts.orbitron(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              _buildMetricsGrid(scores),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverallScoreHeader(double overallScore, String? reason) {
    final percentage = (overallScore / 10.0 * 100).clamp(0.0, 100.0);
    return GlassmorphicContainer(
      width: double.infinity,
      height: 180,
      borderRadius: 20,
      blur: 20,
      alignment: Alignment.center,
      border: 1,
      linearGradient: LinearGradient(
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
        children: [
          Expanded(
            flex: 2,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "OVERALL SCORE",
                  style: GoogleFonts.orbitron(
                    color: AppTheme.neonGreen,
                    fontSize: 12,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CircularProgressIndicator(
                        value: percentage / 100,
                        strokeWidth: 10,
                        backgroundColor: AppTheme.cardBackground,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppTheme.neonGreen,
                        ),
                      ),
                    ),
                    Text(
                      overallScore.toStringAsFixed(1),
                      style: GoogleFonts.orbitron(
                        color: AppTheme.neonGreen,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "SUMMARY",
                    style: GoogleFonts.orbitron(
                      color: Colors.white70,
                      fontSize: 10,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    reason ?? "No summary available",
                    style: GoogleFonts.rajdhani(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRadarChart(double quality, double impact) {
    return _buildGlassChartContainer(
      height: 300,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: 10.0,
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  switch (value.toInt()) {
                    case 0:
                      return const Text(
                        'QUALITY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    case 1:
                      return const Text(
                        'IMPACT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    default:
                      return const Text('');
                  }
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (double value, TitleMeta meta) {
                  return Text(
                    value.toInt().toString(),
                    style: GoogleFonts.orbitron(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  );
                },
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 2,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: Colors.white.withValues(alpha: 0.1),
                strokeWidth: 1,
              );
            },
          ),
          barGroups: [
            BarChartGroupData(
              x: 0,
              barRods: [
                BarChartRodData(
                  toY: quality,
                  color: AppTheme.cyberPink,
                  width: 40,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
            BarChartGroupData(
              x: 1,
              barRods: [
                BarChartRodData(
                  toY: impact,
                  color: AppTheme.neonBlue,
                  width: 40,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDonutChart(double la, double ld, double totalChurn) {
    final total = la + ld;
    if (total == 0) {
      return _buildGlassChartContainer(
        height: 250,
        child: Center(
          child: Text(
            "NO CODE CHURN DATA",
            style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 12),
          ),
        ),
      );
    }

    return _buildGlassChartContainer(
      height: 250,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 60,
                sections: [
                  PieChartSectionData(
                    value: la,
                    color: AppTheme.neonGreen,
                    title: la.toStringAsFixed(0),
                    radius: 50,
                    titleStyle: GoogleFonts.orbitron(
                      color: AppTheme.darkBackground,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  PieChartSectionData(
                    value: ld,
                    color: AppTheme.cyberPink,
                    title: ld.toStringAsFixed(0),
                    radius: 50,
                    titleStyle: GoogleFonts.orbitron(
                      color: AppTheme.darkBackground,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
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
                _buildLegendItem("ADDED", AppTheme.neonGreen),
                _buildLegendItem("DELETED", AppTheme.cyberPink),
                const SizedBox(height: 20),
                Text(
                  "TOTAL CHURN",
                  style: GoogleFonts.orbitron(
                    color: Colors.white70,
                    fontSize: 10,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  totalChurn.toStringAsFixed(0),
                  style: GoogleFonts.orbitron(
                    color: AppTheme.neonBlue,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComplexityGauge(double cc) {
    Color color;
    String status;
    if (cc < 10) {
      color = AppTheme.neonGreen;
      status = "LOW";
    } else if (cc < 20) {
      color = Colors.amber;
      status = "MEDIUM";
    } else {
      color = AppTheme.cyberPink;
      status = "HIGH";
    }

    return _buildGlassChartContainer(
      height: 140,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "COMPLEXITY",
            style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 10),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (cc / 30).clamp(0.0, 1.0),
            backgroundColor: AppTheme.cardBackground,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
          const SizedBox(height: 8),
          Text(
            "CC: ${cc.toStringAsFixed(1)}",
            style: GoogleFonts.orbitron(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(status, style: GoogleFonts.rajdhani(color: color, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTestCoverageAlert(double tc) {
    return _buildGlassChartContainer(
      height: 140,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            tc == 0 ? Icons.warning_amber_rounded : Icons.check_circle,
            color: tc == 0 ? Colors.amber : AppTheme.neonGreen,
            size: 40,
          ),
          const SizedBox(height: 8),
          Text(
            "TEST COUNT",
            style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 10),
          ),
          const SizedBox(height: 4),
          Text(
            tc == 0 ? "NO TESTS" : tc.toStringAsFixed(0),
            style: GoogleFonts.orbitron(
              color: tc == 0 ? Colors.amber : AppTheme.neonGreen,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryPointsBadge(double sp) {
    return _buildGlassChartContainer(
      height: 140,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "STORY POINTS",
            style: GoogleFonts.orbitron(color: Colors.white70, fontSize: 10),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.cyberPink.withValues(alpha: 0.2),
              border: Border.all(color: AppTheme.cyberPink),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              sp.toStringAsFixed(0),
              style: GoogleFonts.orbitron(
                color: AppTheme.cyberPink,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _getStoryPointSize(sp),
            style: GoogleFonts.rajdhani(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _getStoryPointSize(double sp) {
    if (sp < 3) return "SMALL";
    if (sp < 5) return "MEDIUM";
    if (sp < 8) return "LARGE";
    return "XLARGE";
  }

  Widget _buildImpactScoreBar(double impactScore) {
    return _buildGlassChartContainer(
      height: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${impactScore.toStringAsFixed(1)} / 100",
            style: GoogleFonts.orbitron(
              color: AppTheme.neonGreen,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: impactScore / 100,
              backgroundColor: AppTheme.cardBackground,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.neonGreen),
              minHeight: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQualityScoreBar(double qualityScore) {
    return _buildGlassChartContainer(
      height: 150,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${qualityScore.toStringAsFixed(1)} / 100",
            style: GoogleFonts.orbitron(
              color: AppTheme.cyberPink,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: qualityScore / 100,
              backgroundColor: AppTheme.cardBackground,
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.cyberPink),
              minHeight: 30,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(List<ScoreModel> scores) {
    // Calculate averages for all derived metrics
    int sumLE = 0, sumSI = 0, sumSC = 0, sumBF = 0, sumPI = 0;
    int countLE = 0, countSI = 0, countSC = 0, countBF = 0, countPI = 0;

    for (final score in scores) {
      if (score.derivedMetrics?.le != null) {
        sumLE += score.derivedMetrics!.le!;
        countLE++;
      }
      if (score.derivedMetrics?.si != null) {
        sumSI += score.derivedMetrics!.si!;
        countSI++;
      }
      if (score.derivedMetrics?.sc != null) {
        sumSC += score.derivedMetrics!.sc!;
        countSC++;
      }
      if (score.derivedMetrics?.bf != null) {
        sumBF += score.derivedMetrics!.bf!;
        countBF++;
      }
      if (score.derivedMetrics?.pi != null) {
        sumPI += score.derivedMetrics!.pi!;
        countPI++;
      }
    }

    final avgLE = countLE > 0 ? sumLE / countLE : 0.0;
    final avgSI = countSI > 0 ? sumSI / countSI : 0.0;
    final avgSC = countSC > 0 ? sumSC / countSC : 0.0;
    final avgBF = countBF > 0 ? sumBF / countBF : 0.0;
    final avgPI = countPI > 0 ? sumPI / countPI : 0.0;

    return _buildGlassChartContainer(
      height: 300,
      child: GridView.count(
        crossAxisCount: 3,
        crossAxisSpacing: 15,
        mainAxisSpacing: 15,
        children: [
          _buildMetricTile("LE", avgLE, "Legacy Events"),
          _buildMetricTile("SI", avgSI, "Security Issues"),
          _buildMetricTile("SC", avgSC, "Story Count"),
          _buildMetricTile("BF", avgBF, "Bugs Fixed"),
          _buildMetricTile("PI", avgPI, "Performance Issues"),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String label, double value, String description) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.darkBackground.withValues(alpha: 0.5),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: GoogleFonts.orbitron(
              color: Colors.white70,
              fontSize: 10,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value.toStringAsFixed(0),
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: GoogleFonts.rajdhani(color: Colors.white54, fontSize: 8),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildGlassChartContainer({
    required Widget child,
    required double height,
  }) {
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

  Widget _buildLegendItem(String label, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(width: 12, height: 12, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: GoogleFonts.rajdhani(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
