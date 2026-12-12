class ReportSummary {
  final int receiptsCount;
  final double totalSpent;
  final double totalDiscounts;
  final Map<String, double> byStore;
  final Map<String, double> byCategory;
  final Map<String, double> byMonth;

  const ReportSummary({
    required this.receiptsCount,
    required this.totalSpent,
    required this.totalDiscounts,
    required this.byStore,
    required this.byCategory,
    required this.byMonth,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    Map<String, double> parseDoubleMap(dynamic raw) {
      if (raw is! Map<String, dynamic>) return {};
      return raw.map(
            (key, value) => MapEntry(key, (value as num).toDouble()),
      );
    }

    return ReportSummary(
      receiptsCount: (json['receipts_count'] as num?)?.toInt() ?? 0,
      totalSpent: (json['total_spent'] as num?)?.toDouble() ?? 0.0,
      totalDiscounts: (json['total_discounts'] as num?)?.toDouble() ?? 0.0,
      byStore: parseDoubleMap(json['by_store']),
      byCategory: parseDoubleMap(json['by_category']),
      byMonth: parseDoubleMap(json['by_month']),
    );
  }
}
