// lib/models/dashboard_model.dart

import 'package:flutter/material.dart';

class DashboardSummary {
  final String totalSales;
  final String outstandingReceivables;
  final String cashOutflow;
  final String cashInflow;
  final String purchases;
  final String inventory;
  final String stockQty;
  final String expenses;
  final String payables;
  final int customers;
  final int totalUsers;
  final int totalSuppliers;
  final String periodStart;
  final String periodEnd;
  final String lastUpdated;

  DashboardSummary({
    required this.totalSales,
    required this.outstandingReceivables,
    required this.cashOutflow,
    required this.cashInflow,
    required this.purchases,
    required this.inventory,
    required this.stockQty,
    required this.expenses,
    required this.payables,
    required this.customers,
    required this.totalUsers,
    required this.totalSuppliers,
    required this.periodStart,
    required this.periodEnd,
    required this.lastUpdated,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final totalSalesRaw = json['total_sales_raw'] ?? 0;
    final outstandingRaw = json['outstanding_receivables_raw'] ?? 0;
    final cashOutflowRaw = json['cash_outflow_raw'] ?? 0;
    final cashInflowRaw = json['cash_inflow_raw'] ?? 0;
    final purchasesRaw = json['purchases_raw'] ?? 0;
    final inventoryRaw = json['inventory_raw'] ?? 0;
    final stockQtyRaw = json['stock_qty_raw'] ?? 0;
    final expensesRaw = json['expenses_raw'] ?? 0;
    final payablesRaw = json['payables_raw'] ?? 0;

    return DashboardSummary(
      totalSales: _formatCurrency(totalSalesRaw),
      outstandingReceivables: _formatCurrency(outstandingRaw),
      cashOutflow: _formatCurrency(cashOutflowRaw),
      cashInflow: _formatCurrency(cashInflowRaw),
      purchases: _formatCurrency(purchasesRaw),
      inventory: _formatCurrency(inventoryRaw),
      stockQty: _formatNumber(stockQtyRaw),
      expenses: _formatCurrency(expensesRaw),
      payables: _formatCurrency(payablesRaw),
      customers: json['customers'] ?? 0,
      totalUsers: json['total_users'] ?? 0,
      totalSuppliers: json['total_suppliers'] ?? 0,
      periodStart: json['period']?['start_date'] ?? '',
      periodEnd: json['period']?['end_date'] ?? '',
      lastUpdated: json['last_updated'] ?? '',
    );
  }

  // ✅ UPDATED: Full number with comma separators (no K/M/B abbreviation)
  static String _formatCurrency(dynamic value) {
    if (value == null) return '0';
    final num = value is int ? value.toDouble() : value;
    if (num == 0) return '0';

    final isNegative = num < 0;
    final absNum = num.abs();
    final wholePart = absNum.truncate();
    final decimalPart = ((absNum - wholePart) * 100).round();

    final wholeStr = wholePart.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < wholeStr.length; i++) {
      if (i != 0 && (wholeStr.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(wholeStr[i]);
    }

    final formatted = decimalPart > 0
        ? '${buffer.toString()}.${decimalPart.toString().padLeft(2, '0')}'
        : buffer.toString();

    return isNegative ? '-$formatted' : formatted;
  }

  static String _formatNumber(dynamic value) {
    if (value == null) return '0';
    return value.toString();
  }
}

// ============================================================
// ✅ UPDATED PaymentPlan Model - Full Fields
// ============================================================
class PaymentPlan {
  final String planNumber;
  final String planDate;
  final String accountId;
  final String accountName;
  final String paymentType; // 'Receive' or 'Payment'
  final String totalAmount;
  final String paidAmount;
  final String pendingAmount;
  final double progressPercent;
  final String nextInstallmentDate;
  final String installmentAmount;
  final String status; // '6 days left', 'Overdue 10d', 'Completed'
  final int? daysLeft;
  final String planStatus; // 'active' or 'completed'

  PaymentPlan({
    required this.planNumber,
    required this.planDate,
    required this.accountId,
    required this.accountName,
    required this.paymentType,
    required this.totalAmount,
    required this.paidAmount,
    required this.pendingAmount,
    required this.progressPercent,
    required this.nextInstallmentDate,
    required this.installmentAmount,
    required this.status,
    this.daysLeft,
    required this.planStatus,
  });

  factory PaymentPlan.fromJson(Map<String, dynamic> json) {
    return PaymentPlan(
      planNumber: json['plan_number']?.toString() ?? '',
      planDate: json['plan_date']?.toString() ?? '',
      accountId: json['account_id']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? 'Unknown',
      paymentType: json['payment_type']?.toString() ?? 'Receive',
      totalAmount: json['total_amount']?.toString() ?? '0',
      paidAmount: json['paid_amount']?.toString() ?? '0',
      pendingAmount: json['pending_amount']?.toString() ?? '0',
      progressPercent: (json['progress_percent'] as num?)?.toDouble() ?? 0,
      nextInstallmentDate: json['next_installment_date']?.toString() ?? '—',
      installmentAmount: json['installment_amount']?.toString() ?? '—',
      status: json['status']?.toString() ?? 'Active',
      daysLeft: json['days_left'] as int?,
      planStatus: json['plan_status']?.toString() ?? 'active',
    );
  }

  bool get isActive => planStatus.toLowerCase() != 'completed';
  bool get isOverdue => status.toLowerCase().contains('overdue');

  String get statusLabel {
    if (planStatus.toLowerCase() == 'completed') return 'Completed';
    if (isOverdue) return 'Overdue';
    return 'Active';
  }

  Color get statusColor {
    if (planStatus.toLowerCase() == 'completed') return Colors.green;
    if (isOverdue) return Colors.red;
    return Colors.blue;
  }

  IconData get paymentIcon {
    return paymentType.toLowerCase() == 'receive'
        ? Icons.arrow_downward
        : Icons.arrow_upward;
  }

  Color get paymentColor {
    return paymentType.toLowerCase() == 'receive'
        ? Colors.green
        : Colors.orange;
  }
}

// ============================================================
// Bank Account Model
// ============================================================
class BankAccount {
  final String id;
  final String accountName;
  final String lastActivityType;
  final String lastActivityAmount;
  final String lastActivityDate;
  final String balance;

  BankAccount({
    required this.id,
    required this.accountName,
    required this.lastActivityType,
    required this.lastActivityAmount,
    required this.lastActivityDate,
    required this.balance,
  });

  factory BankAccount.fromJson(Map<String, dynamic> json) {
    return BankAccount(
      id: json['id']?.toString() ?? '',
      accountName: json['name']?.toString() ?? 'Unknown',
      lastActivityType: json['la_type']?.toString() ?? '',
      lastActivityAmount: json['la_amount']?.toString() ?? '0',
      lastActivityDate: json['la_date']?.toString() ?? '',
      balance: json['balance']?.toString() ?? '0',
    );
  }

  bool get isCash => accountName.toLowerCase().contains('cash');
  double get balanceValue => double.tryParse(balance.replaceAll(',', '')) ?? 0;
}

// ============================================================
// Credit Exposure Model
// ============================================================
class CreditExposure {
  final String areaId;
  final String areaName;
  final String outstanding;

  CreditExposure({
    required this.areaId,
    required this.areaName,
    required this.outstanding,
  });

  factory CreditExposure.fromJson(Map<String, dynamic> json) {
    return CreditExposure(
      areaId: json['area_id']?.toString() ?? '',
      areaName: json['area_name']?.toString() ?? 'Unknown',
      outstanding: json['outstanding']?.toString() ?? '0',
    );
  }

  double get outstandingValue =>
      double.tryParse(outstanding.replaceAll(',', '')) ?? 0;
}

// ============================================================
// Activity Log Model
// ============================================================
class ActivityLog {
  final String id;
  final String businessName;
  final String userName;
  final String activityDate;
  final String description;
  final String type;
  final String billType;
  final String billId;
  final String debit;
  final String credit;

  ActivityLog({
    required this.id,
    required this.businessName,
    required this.userName,
    required this.activityDate,
    required this.description,
    required this.type,
    required this.billType,
    required this.billId,
    required this.debit,
    required this.credit,
  });

  factory ActivityLog.fromJson(Map<String, dynamic> json) {
    return ActivityLog(
      id: json['id']?.toString() ?? '',
      businessName: json['business_name']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? 'Unknown',
      activityDate: json['activity_date']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      billType: json['bill_type']?.toString() ?? '',
      billId: json['bill_id']?.toString() ?? '',
      debit: json['debit']?.toString() ?? '-',
      credit: json['credit']?.toString() ?? '-',
    );
  }

  bool get isDebit => debit != '-' && debit.isNotEmpty && debit != '0';
}

// ============================================================
// Combined Dashboard Data
// ============================================================
class DashboardData {
  final String userName;
  final String groupName;
  final String userRole;
  final DashboardSummary? summary;
  final List<BankAccount> bankAccounts;
  final List<PaymentPlan> paymentPlans;
  final List<ActivityLog> activityLogs;
  final List<CreditExposure> creditExposures;
  final double totalBank;
  final double totalCash;
  final double totalBalance;

  DashboardData({
    this.userName = 'User',
    this.groupName = '',
    this.userRole = 'User',
    this.summary,
    this.bankAccounts = const [],
    this.paymentPlans = const [],
    this.activityLogs = const [],
    this.creditExposures = const [],
    this.totalBank = 0,
    this.totalCash = 0,
    this.totalBalance = 0,
  });

  factory DashboardData.fromApi({
    required Map<String, dynamic>? dashboardSummary,
    required Map<String, dynamic>? bankCash,
    required Map<String, dynamic>? paymentPlans,
    required Map<String, dynamic>? activityLogs,
    required Map<String, dynamic>? creditExposure,
    String userName = 'User',
    String groupName = '',
    String userRole = 'User',
  }) {
    // Parse Summary
    DashboardSummary? summary;
    if (dashboardSummary != null && dashboardSummary['status'] == true) {
      summary = DashboardSummary.fromJson(dashboardSummary['data'] ?? {});
    }

    // Parse Bank & Cash
    final banks = <BankAccount>[];
    if (bankCash != null && bankCash['status'] == true) {
      final bankList = bankCash['banks'] as List? ?? [];
      final cashList = bankCash['cash'] as List? ?? [];

      for (var item in bankList) {
        banks.add(BankAccount.fromJson(item));
      }
      for (var item in cashList) {
        banks.add(BankAccount.fromJson(item));
      }
    }

    // Parse Payment Plans
    final plans = <PaymentPlan>[];
    if (paymentPlans != null && paymentPlans['status'] == true) {
      final dataList = paymentPlans['data'] as List? ?? [];
      for (var item in dataList) {
        plans.add(PaymentPlan.fromJson(item));
      }
    }

    // Parse Activity Logs
    final logs = <ActivityLog>[];
    if (activityLogs != null && activityLogs['status'] == true) {
      final dataList = activityLogs['data'] as List? ?? [];
      for (var item in dataList) {
        logs.add(ActivityLog.fromJson(item));
      }
    }

    // Parse Credit Exposure
    final exposures = <CreditExposure>[];
    if (creditExposure != null && creditExposure['status'] == true) {
      final dataList = creditExposure['data'] as List? ?? [];
      for (var item in dataList) {
        exposures.add(CreditExposure.fromJson(item));
      }
    }

    // Calculate totals
    double totalBank = 0;
    double totalCash = 0;

    for (var account in banks) {
      final balance = account.balanceValue;
      if (account.isCash) {
        totalCash += balance;
      } else {
        totalBank += balance;
      }
    }

    return DashboardData(
      userName: userName,
      groupName: groupName,
      userRole: userRole,
      summary: summary,
      bankAccounts: banks,
      paymentPlans: plans,
      activityLogs: logs,
      creditExposures: exposures,
      totalBank: totalBank,
      totalCash: totalCash,
      totalBalance: totalBank + totalCash,
    );
  }
}