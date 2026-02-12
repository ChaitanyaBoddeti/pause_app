/// Aggregated stats for a single day.
class DailyStats {
  final DateTime date;
  final int resistedCount;
  final int proceededCount;
  final Map<String, int> intentBreakdown;
  final Map<String, int> perAppCounts;
  final int peakHour; // 0-23, hour with most interceptions

  const DailyStats({
    required this.date,
    this.resistedCount = 0,
    this.proceededCount = 0,
    this.intentBreakdown = const {},
    this.perAppCounts = const {},
    this.peakHour = -1,
  });

  int get totalInterceptions => resistedCount + proceededCount;

  DailyStats copyWith({
    DateTime? date,
    int? resistedCount,
    int? proceededCount,
    Map<String, int>? intentBreakdown,
    Map<String, int>? perAppCounts,
    int? peakHour,
  }) {
    return DailyStats(
      date: date ?? this.date,
      resistedCount: resistedCount ?? this.resistedCount,
      proceededCount: proceededCount ?? this.proceededCount,
      intentBreakdown: intentBreakdown ?? this.intentBreakdown,
      perAppCounts: perAppCounts ?? this.perAppCounts,
      peakHour: peakHour ?? this.peakHour,
    );
  }
}
