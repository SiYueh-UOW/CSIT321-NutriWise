enum ReportMetric { calories, protein, omega3, omega6, water }

extension ReportMetricInfo on ReportMetric {
  String get label => switch (this) {
        ReportMetric.calories => 'Calories',
        ReportMetric.protein => 'Protein',
        ReportMetric.omega3 => 'Omega-3',
        ReportMetric.omega6 => 'Omega-6',
        ReportMetric.water => 'Water',
      };

  String get unit => switch (this) {
        ReportMetric.calories => 'kcal',
        ReportMetric.protein => 'g',
        ReportMetric.omega3 => 'g',
        ReportMetric.omega6 => 'g',
        ReportMetric.water => 'ml',
      };

  String format(double v) {
    final isOmega = this == ReportMetric.omega3 || this == ReportMetric.omega6;
    return isOmega ? v.toStringAsFixed(1) : v.toStringAsFixed(0);
  }
}
