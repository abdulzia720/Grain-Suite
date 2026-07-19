// lib/models/stock_valuation_model.dart

// ✅ Used for Warehouse / Company / Category dropdown options
// (all three APIs return the same simple {id, name, ...} shape)
class SimpleOption {
  final int id;
  final String name;

  SimpleOption({required this.id, required this.name});

  factory SimpleOption.fromJson(Map<String, dynamic> json) {
    return SimpleOption(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: (json['name'] ?? '').toString(),
    );
  }

  // ✅ Parses the raw `data` array straight from the API response
  static List<SimpleOption> listFromResponse(Map<String, dynamic> response) {
    final rawList = (response['data'] ?? []) as List<dynamic>;
    return rawList
        .map((e) => SimpleOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class StockValuationItem {
  final int srNo;
  final String description;
  final String lotNo;
  final String godown;
  final double mundsRaw;
  final double totalWeightRaw;
  final double costPriceRaw;
  double totalAmountRaw; // ✅ mutable: recalculated when user edits valuation
  double valuationRaw;   // ✅ mutable: user-entered valuation per mund
  final double defaultTotalAmountRaw; // ✅ NEW: original cost-based total (munds × costPrice), never changes
  final String groupName;
  final String productId;

  StockValuationItem({
    required this.srNo,
    required this.description,
    required this.lotNo,
    required this.godown,
    required this.mundsRaw,
    required this.totalWeightRaw,
    required this.costPriceRaw,
    required this.totalAmountRaw,
    required this.valuationRaw,
    required this.defaultTotalAmountRaw,
    required this.groupName,
    required this.productId,
  });

  factory StockValuationItem.fromJson(Map<String, dynamic> json) {
    final munds = _toDouble(json['munds_raw']);
    final costPrice = _toDouble(json['cost_price_mnd_raw']);

    return StockValuationItem(
      srNo: int.tryParse(json['sr_no']?.toString() ?? '') ?? 0,
      description: (json['description'] ?? 'N/A').toString(),
      lotNo: (json['lot_no'] ?? 'N/A').toString(),
      godown: (json['godown'] ?? 'N/A').toString(),
      mundsRaw: munds,
      totalWeightRaw: _toDouble(json['total_weight_raw']),
      costPriceRaw: costPrice,
      totalAmountRaw: _toDouble(json['total_amount_raw']),
      // API sends "valuation": "" by default (not yet set by any user)
      valuationRaw: _toDouble(json['valuation_raw'] ?? json['valuation']),
      // ✅ Always munds × costPrice — this is what we fall back to
      // whenever the valuation field is cleared
      defaultTotalAmountRaw: munds * costPrice,
      groupName: (json['group_name'] ?? 'Products').toString(),
      productId: (json['product_id'] ?? '').toString(),
    );
  }
}

class StockValuationSummary {
  final int totalItems;
  final double totalMundsRaw;
  final double totalWeightRaw;
  final double totalAmountRaw;

  StockValuationSummary({
    required this.totalItems,
    required this.totalMundsRaw,
    required this.totalWeightRaw,
    required this.totalAmountRaw,
  });

  factory StockValuationSummary.fromJson(Map<String, dynamic> json) {
    return StockValuationSummary(
      totalItems: int.tryParse(json['total_items']?.toString() ?? '') ?? 0,
      totalMundsRaw: _toDouble(json['total_munds_raw']),
      totalWeightRaw: _toDouble(json['total_weight_raw']),
      totalAmountRaw: _toDouble(json['total_amount_raw']),
    );
  }

  factory StockValuationSummary.empty() => StockValuationSummary(
    totalItems: 0,
    totalMundsRaw: 0,
    totalWeightRaw: 0,
    totalAmountRaw: 0,
  );
}

class StockValuationData {
  final List<StockValuationItem> items;
  final StockValuationSummary summary;

  StockValuationData({required this.items, required this.summary});

  // NOTE: `json` here is the FULL raw API response (status/message/data)
  factory StockValuationData.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] ?? {}) as Map<String, dynamic>;
    final rawItems = (data['items'] ?? []) as List<dynamic>;

    // ✅ The API mixes in "group_header" and "subtotal" marker rows
    // alongside real product rows (which have no "type" key at all).
    // We only want the real product rows for the table.
    final items = rawItems
        .cast<Map<String, dynamic>>()
        .where((e) => e['type'] == null)
        .map((e) => StockValuationItem.fromJson(e))
        .toList();

    return StockValuationData(
      items: items,
      summary: StockValuationSummary.fromJson(
        (data['summary'] ?? {}) as Map<String, dynamic>,
      ),
    );
  }
}

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}