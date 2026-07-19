// lib/models/profit_loss_model.dart

class ProfitLossData {
  final IncomeData income;
  final ExpensesData expenses;
  final double grossProfitRaw;
  final double gstRaw;
  final double advanceTaxRaw;
  final double netProfitRaw;
  final String? startDate;
  final String? endDate;
  final String? lastUpdated;

  ProfitLossData({
    required this.income,
    required this.expenses,
    required this.grossProfitRaw,
    required this.gstRaw,
    required this.advanceTaxRaw,
    required this.netProfitRaw,
    this.startDate,
    this.endDate,
    this.lastUpdated,
  });

  // NOTE: `json` here is the FULL raw API response
  // (the one with status / message / data), same object
  // that gets passed straight from getProfitLossReport().
  factory ProfitLossData.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] ?? {}) as Map<String, dynamic>;
    final period = (data['period'] ?? {}) as Map<String, dynamic>;

    return ProfitLossData(
      income: IncomeData.fromJson(
        (data['income'] ?? {}) as Map<String, dynamic>,
      ),
      expenses: ExpensesData.fromJson(
        (data['expenses'] ?? {}) as Map<String, dynamic>,
      ),
      grossProfitRaw: _toDouble(data['gross_profit_raw']),
      gstRaw: _toDouble(data['gst_raw']),
      advanceTaxRaw: _toDouble(data['advance_tax_raw']),
      netProfitRaw: _toDouble(data['net_profit_raw']),
      startDate: period['start_date']?.toString(),
      endDate: period['end_date']?.toString(),
      lastUpdated: data['last_updated']?.toString(),
    );
  }
}

class IncomeData {
  final GrossSalesData grossSales;
  final double costOfGoodsRaw;
  final double totalProfitRaw;

  IncomeData({
    required this.grossSales,
    required this.costOfGoodsRaw,
    required this.totalProfitRaw,
  });

  factory IncomeData.fromJson(Map<String, dynamic> json) {
    return IncomeData(
      grossSales: GrossSalesData.fromJson(
        (json['gross_sales'] ?? {}) as Map<String, dynamic>,
      ),
      costOfGoodsRaw: _toDouble(json['cost_of_goods_raw']),
      totalProfitRaw: _toDouble(json['total_profit_raw']),
    );
  }
}

class GrossSalesData {
  final double grossRaw;
  final double discountRaw;
  final double tradeOfferRaw;
  final double netSaleRaw;

  GrossSalesData({
    required this.grossRaw,
    required this.discountRaw,
    required this.tradeOfferRaw,
    required this.netSaleRaw,
  });

  factory GrossSalesData.fromJson(Map<String, dynamic> json) {
    return GrossSalesData(
      grossRaw: _toDouble(json['gross_raw']),
      discountRaw: _toDouble(json['discount_raw']),
      tradeOfferRaw: _toDouble(json['trade_offer_raw']),
      netSaleRaw: _toDouble(json['net_sale_raw']),
    );
  }
}

class ExpensesData {
  final List<ExpenseItemData> items;
  final double totalExpensesRaw;

  ExpensesData({
    required this.items,
    required this.totalExpensesRaw,
  });

  factory ExpensesData.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] ?? []) as List<dynamic>;
    return ExpensesData(
      items: rawItems
          .map((e) => ExpenseItemData.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalExpensesRaw: _toDouble(json['total_expenses_raw']),
    );
  }
}

class ExpenseItemData {
  final String name;
  final double amountRaw;

  ExpenseItemData({required this.name, required this.amountRaw});

  factory ExpenseItemData.fromJson(Map<String, dynamic> json) {
    return ExpenseItemData(
      name: (json['name'] ?? 'Unknown').toString(),
      amountRaw: _toDouble(json['amount_raw']),
    );
  }
}

// ✅ Safe helper: handles int, double, String, or null from API
double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? 0.0;
  return 0.0;
}