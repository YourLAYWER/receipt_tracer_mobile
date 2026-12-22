class ReceiptSummary {
  final int id;
  final String store;
  final String? receiptDate;
  final double totalAmount;
  final String? imageName;
  final int itemCount;

  const ReceiptSummary({
    required this.id,
    required this.store,
    this.receiptDate,
    required this.totalAmount,
    this.imageName,
    required this.itemCount,
  });

  factory ReceiptSummary.fromJson(Map<String, dynamic> json) {
    return ReceiptSummary(
      id: (json['id'] as num).toInt(),
      store: json['store'] as String? ?? 'Unknown Store',
      receiptDate: json['receipt_date'] as String?,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      imageName: json['image_name'] as String?,
      itemCount: (json['item_count'] as num?)?.toInt() ?? 0,
    );
  }
}
