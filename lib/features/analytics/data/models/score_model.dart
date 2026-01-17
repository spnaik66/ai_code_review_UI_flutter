class ScoreModel {
  final double? overallScore;
  final String? reason;
  final Metrics? metrics;
  final DerivedMetrics? derivedMetrics;
  final double? qualityScore;
  final String? qualityExplanation;
  final double? impactScore;
  final String? impactExplanation;

  ScoreModel({
    this.overallScore,
    this.reason,
    this.metrics,
    this.derivedMetrics,
    this.qualityScore,
    this.qualityExplanation,
    this.impactScore,
    this.impactExplanation,
  });

  factory ScoreModel.fromJson(Map<String, dynamic> json) {
    return ScoreModel(
      overallScore: _parseDouble(json['overallScore']),
      reason: json['reason'] as String?,
      metrics: json['metrics'] != null
          ? Metrics.fromJson(json['metrics'] as Map<String, dynamic>)
          : null,
      derivedMetrics: json['derivedMetrics'] != null
          ? DerivedMetrics.fromJson(json['derivedMetrics'] as Map<String, dynamic>)
          : null,
      qualityScore: _parseDouble(json['qualityScore']),
      qualityExplanation: json['qualityExplanation'] as String?,
      impactScore: _parseDouble(json['impactScore']),
      impactExplanation: json['impactExplanation'] as String?,
    );
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value);
    }
    return null;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'overallScore': overallScore,
      'reason': reason,
      'metrics': metrics?.toJson(),
      'derivedMetrics': derivedMetrics?.toJson(),
      'qualityScore': qualityScore,
      'qualityExplanation': qualityExplanation,
      'impactScore': impactScore,
      'impactExplanation': impactExplanation,
    };
  }
}

class Metrics {
  final double? quality;
  final double? impact;

  Metrics({
    this.quality,
    this.impact,
  });

  factory Metrics.fromJson(Map<String, dynamic> json) {
    return Metrics(
      quality: ScoreModel._parseDouble(json['quality']),
      impact: ScoreModel._parseDouble(json['impact']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'quality': quality,
      'impact': impact,
    };
  }
}

class DerivedMetrics {
  final int? la; // Lines Added
  final int? ld; // Lines Deleted
  final int? cc; // Cyclomatic Complexity
  final int? tc; // Test Count
  final int? le; // Legacy Events
  final int? si; // Security Issues
  final int? sc; // Story Count
  final int? sp; // Story Points
  final int? bf; // Bugs Fixed
  final int? pi; // Performance Issues

  DerivedMetrics({
    this.la,
    this.ld,
    this.cc,
    this.tc,
    this.le,
    this.si,
    this.sc,
    this.sp,
    this.bf,
    this.pi,
  });

  factory DerivedMetrics.fromJson(Map<String, dynamic> json) {
    return DerivedMetrics(
      la: ScoreModel._parseInt(json['LA'] ?? json['la']),
      ld: ScoreModel._parseInt(json['LD'] ?? json['ld']),
      cc: ScoreModel._parseInt(json['CC'] ?? json['cc']),
      tc: ScoreModel._parseInt(json['TC'] ?? json['tc']),
      le: ScoreModel._parseInt(json['LE'] ?? json['le']),
      si: ScoreModel._parseInt(json['SI'] ?? json['si']),
      sc: ScoreModel._parseInt(json['SC'] ?? json['sc']),
      sp: ScoreModel._parseInt(json['SP'] ?? json['sp']),
      bf: ScoreModel._parseInt(json['BF'] ?? json['bf']),
      pi: ScoreModel._parseInt(json['PI'] ?? json['pi']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'LA': la,
      'LD': ld,
      'CC': cc,
      'TC': tc,
      'LE': le,
      'SI': si,
      'SC': sc,
      'SP': sp,
      'BF': bf,
      'PI': pi,
    };
  }
}
