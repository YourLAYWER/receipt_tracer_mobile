class ReceiptItem {
  final String name;
  final double price;
  final bool isDiscount;
  final String category;

  const ReceiptItem({
    required this.name,
    required this.price,
    this.isDiscount = false,
    this.category = 'Uncategorized',
  });

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      isDiscount: json['is_discount'] as bool? ?? false,
      category: json['category'] as String? ?? 'Uncategorized',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'price': price,
      'is_discount': isDiscount,
      'category': category,
    };
  }

  ReceiptItem copyWith({
    String? name,
    double? price,
    bool? isDiscount,
    String? category,
  }) {
    return ReceiptItem(
      name: name ?? this.name,
      price: price ?? this.price,
      isDiscount: isDiscount ?? this.isDiscount,
      category: category ?? this.category,
    );
  }
}

class ScanResult {
  final String store;
  final String? date;
  final List<ReceiptItem> items;
  final double? receiptTotal;
  final double calculatedTotal;
  final bool totalsMatch;

  const ScanResult({
    required this.store,
    this.date,
    required this.items,
    this.receiptTotal,
    required this.calculatedTotal,
    required this.totalsMatch,
  });

  factory ScanResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return ScanResult(
      store: json['store'] as String? ?? 'Unknown',
      date: json['date'] as String?,
      items: rawItems
          .map((e) => ReceiptItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      receiptTotal: (json['receipt_total'] as num?)?.toDouble(),
      calculatedTotal: (json['calculated_total'] as num).toDouble(),
      totalsMatch: json['totals_match'] as bool? ?? false,
    );
  }

  /// Recalculates totals locally when the user edits, adds, or deletes an item.
  ScanResult copyWithItems(List<ReceiptItem> updatedItems) {
    final newCalc = double.parse(
      updatedItems
          .fold<double>(0.0, (sum, item) => sum + item.price)
          .toStringAsFixed(2),
    );
    return ScanResult(
      store: store,
      date: date,
      items: updatedItems,
      receiptTotal: receiptTotal,
      calculatedTotal: newCalc,
      totalsMatch: receiptTotal != null && receiptTotal == newCalc,
    );
  }
}

class SaveReceiptPayload {
  final String store;
  final String? date;
  final String imageName;
  final List<ReceiptItem> items;

  const SaveReceiptPayload({
    required this.store,
    this.date,
    required this.imageName,
    required this.items,
  });

  Map<String, dynamic> toJson() {
    return {
      'store': store,
      'date': date,
      'image_name': imageName,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }
}
