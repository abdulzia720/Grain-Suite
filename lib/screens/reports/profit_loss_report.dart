import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../config/app_colors.dart';
import '../../services/api_service.dart';
import '../../models/profit_loss_model.dart';

class ProfitLossReport extends StatefulWidget {
  const ProfitLossReport({super.key});

  @override
  State<ProfitLossReport> createState() => _ProfitLossReportState();
}

class _ProfitLossReportState extends State<ProfitLossReport> {
  // ✅ Date Range (user selects these from the date pickers)
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();

  // ✅ Data (filled from real API response)
  double _totalSale = 0;
  double _discAmount = 0;
  double _toAmount = 0;
  double _netSale = 0;
  double _totalCost = 0;
  double _totalProfit = 0;
  double _grossProfit = 0;
  double _gstAmount = 0;
  double _advTaxAmount = 0;
  double _totalExpense = 0;
  double _netProfit = 0;

  List<ExpenseItemData> _expenses = [];

  String? _lastUpdated;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ✅ Load Data from API using currently selected _startDate / _endDate
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final api = ApiService();
      await api.loadCredentials();

      if (api.loginKey == null || api.mh == null) {
        setState(() {
          _errorMessage = 'Please login again';
          _isLoading = false;
        });
        return;
      }

      // ✅ Convert picked dates into API-friendly "yyyy-MM-dd" strings
      final startDateStr = DateFormat('yyyy-MM-dd').format(_startDate);
      final endDateStr = DateFormat('yyyy-MM-dd').format(_endDate);

      final response = await api.getProfitLossReport(
        sDate: startDateStr,
        eDate: endDateStr,
      );

      if (response['status'] == true) {
        final data = ProfitLossData.fromJson(response);

        setState(() {
          // Income
          _totalSale = data.income.grossSales.grossRaw;
          _discAmount = data.income.grossSales.discountRaw;
          _toAmount = data.income.grossSales.tradeOfferRaw;
          _netSale = data.income.grossSales.netSaleRaw;
          _totalCost = data.income.costOfGoodsRaw;
          _totalProfit = data.income.totalProfitRaw;
          _grossProfit = data.grossProfitRaw;

          // Tax & Expenses
          _gstAmount = data.gstRaw;
          _advTaxAmount = data.advanceTaxRaw;
          _totalExpense = data.expenses.totalExpensesRaw;
          _netProfit = data.netProfitRaw;

          // Expenses List
          _expenses = data.expenses.items;

          _lastUpdated = data.lastUpdated;

          _errorMessage = null;
        });
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Failed to load data';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    }

    setState(() {
      _isLoading = false;
    });
  }

  // ✅ Search button -> re-fetch with the currently selected date range
  Future<void> _searchData() async {
    await _loadData();
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
        // ✅ Safety: if start date pushed past end date, bump end date forward too
        if (_startDate.isAfter(_endDate)) {
          _endDate = _startDate;
        }
      });
    }
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _endDate = picked;
        // ✅ Safety: if end date pulled before start date, pull start date back too
        if (_endDate.isBefore(_startDate)) {
          _startDate = _endDate;
        }
      });
    }
  }

  // ✅ FULL amount, no K / M / B shortening. Negative shown in parentheses.
  String _formatCurrency(double value) {
    final isNegative = value < 0;
    final absValue = value.abs();
    final formatted = NumberFormat('#,##0.00').format(absValue);
    return isNegative ? '($formatted)' : formatted;
  }

  // ==========================================================
  // ✅ PRINT — builds a PDF that mirrors the web portal's
  // "Profit & Loss Statement" print page (logo, company name,
  // address, From/To dates, Income / Expenses / Summary tables)
  // then opens the native share/print sheet.
  // ==========================================================
  Future<void> _printReport() async {
    try {
      final api = ApiService();
      await api.loadCredentials();
      final userData = api.userData ?? {};

      final companyName = (userData['group_name'] ?? '').toString();
      final address = (userData['address'] ?? '').toString();
      final logoUrl = (userData['logo'] ?? '').toString();

      // ✅ Try to fetch the company logo (optional — skipped silently on failure)
      Uint8List? logoBytes;
      if (logoUrl.isNotEmpty) {
        try {
          final res = await http.get(Uri.parse(logoUrl));
          if (res.statusCode == 200) {
            logoBytes = res.bodyBytes;
          }
        } catch (_) {
          // no logo, no problem — PDF still generates fine
        }
      }

      final pdf = pw.Document();
      final fromDate = DateFormat('dd-MM-yyyy').format(_startDate);
      final toDate = DateFormat('dd-MM-yyyy').format(_endDate);
      final printedOn = DateFormat('dd-MM-yyyy').format(DateTime.now());
      final printedAt = DateFormat('hh:mm:ss a').format(DateTime.now());

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (context) => [
            // ✅ Header: Logo / Company name / Address
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 60,
                  height: 60,
                  child: logoBytes != null
                      ? pw.Image(pw.MemoryImage(logoBytes))
                      : pw.SizedBox(),
                ),
                pw.Expanded(
                  child: pw.Column(
                    children: [
                      pw.Text(
                        companyName.isNotEmpty ? companyName : 'Company',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                        textAlign: pw.TextAlign.center,
                      ),
                      if (address.isNotEmpty)
                        pw.Text(
                          address,
                          style: const pw.TextStyle(fontSize: 10),
                          textAlign: pw.TextAlign.center,
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 60),
              ],
            ),
            pw.SizedBox(height: 14),

            // ✅ From/To — Title — Date/Time row
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'From: $fromDate   To: $toDate',
                  style: const pw.TextStyle(fontSize: 9),
                ),
                pw.Text(
                  'Profit & Loss Statement',
                  style: pw.TextStyle(
                      fontSize: 13, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  'Date: $printedOn   Time: $printedAt',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Divider(),

            // ✅ INCOME table
            _pdfSectionHeader('Income'),
            pw.Table(
              border: pw.TableBorder.all(width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(2.4),
                1: pw.FlexColumnWidth(1.4),
                2: pw.FlexColumnWidth(1.4),
                3: pw.FlexColumnWidth(1.4),
                4: pw.FlexColumnWidth(1.6),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfCell('Gross Sales', bold: true),
                    _pdfCell('Gross', bold: true, align: pw.TextAlign.center),
                    _pdfCell('Disc', bold: true, align: pw.TextAlign.center),
                    _pdfCell('T.O', bold: true, align: pw.TextAlign.center),
                    _pdfCell('Net Sale', bold: true, align: pw.TextAlign.center),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _pdfCell(''),
                    _pdfCell(_formatCurrency(_totalSale), align: pw.TextAlign.center),
                    _pdfCell(_formatCurrency(_discAmount), align: pw.TextAlign.center),
                    _pdfCell(_formatCurrency(_toAmount), align: pw.TextAlign.center),
                    _pdfCell(_formatCurrency(_netSale), align: pw.TextAlign.center),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _pdfCell('Cost of Goods'),
                    _pdfCell(''),
                    _pdfCell(''),
                    _pdfCell(''),
                    _pdfCell(_formatCurrency(_totalCost), align: pw.TextAlign.center),
                  ],
                ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _pdfCell('Total Income', bold: true),
                    _pdfCell(''),
                    _pdfCell(''),
                    _pdfCell(''),
                    _pdfCell(_formatCurrency(_totalProfit),
                        bold: true, align: pw.TextAlign.center),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 14),

            // ✅ EXPENSES table
            _pdfSectionHeader('Expenses'),
            pw.Table(
              border: pw.TableBorder.all(width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(4),
                1: pw.FlexColumnWidth(1.6),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfCell('Description', bold: true),
                    _pdfCell('Amount', bold: true, align: pw.TextAlign.center),
                  ],
                ),
                ..._expenses.map(
                      (e) => pw.TableRow(children: [
                    _pdfCell(e.name),
                    _pdfCell(_formatCurrency(e.amountRaw), align: pw.TextAlign.center),
                  ]),
                ),
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _pdfCell('Total Expenses', bold: true),
                    _pdfCell(_formatCurrency(_totalExpense),
                        bold: true, align: pw.TextAlign.center),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 14),

            // ✅ SUMMARY table (Gross Profit / GST / Adv Tax / Expense / Net Profit)
            _pdfSectionHeader('Summary'),
            pw.Table(
              border: pw.TableBorder.all(width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(2.2),
                1: pw.FlexColumnWidth(1.4),
                2: pw.FlexColumnWidth(1.4),
                3: pw.FlexColumnWidth(1.4),
                4: pw.FlexColumnWidth(1.6),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    _pdfCell('Gross Profit', bold: true),
                    _pdfCell('GST', bold: true, align: pw.TextAlign.center),
                    _pdfCell('Adv.Tax', bold: true, align: pw.TextAlign.center),
                    _pdfCell('Expense', bold: true, align: pw.TextAlign.center),
                    _pdfCell('Net Profit', bold: true, align: pw.TextAlign.center),
                  ],
                ),
                pw.TableRow(
                  children: [
                    _pdfCell(_formatCurrency(_grossProfit), bold: true),
                    _pdfCell(_formatCurrency(_gstAmount), align: pw.TextAlign.center),
                    _pdfCell(_formatCurrency(_advTaxAmount), align: pw.TextAlign.center),
                    _pdfCell(_formatCurrency(_totalExpense), align: pw.TextAlign.center),
                    _pdfCell(_formatCurrency(_netProfit),
                        bold: true, align: pw.TextAlign.center),
                  ],
                ),
              ],
            ),
          ],
        ),
      );

      // ✅ Opens the native print / share / save-as-PDF sheet
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: 'Profit_Loss_Statement_${fromDate}_to_$toDate.pdf',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not generate PDF: $e')),
        );
      }
    }
  }

  pw.Widget _pdfSectionHeader(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      color: PdfColors.grey300,
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _pdfCell(String text,
      {bool bold = false, pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Profit & Loss Statement',
          style: GoogleFonts.inter(
            fontSize: isMobile ? 16 : 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppColors.primary,
            ),
            SizedBox(height: 16),
            Text(
              'Loading Data...',
              style: TextStyle(
                color: AppColors.textGrey,
                fontSize: 14,
              ),
            ),
          ],
        ),
      )
          : _errorMessage != null
          ? _buildErrorState()
          : SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 12 : 20),
        child: Column(
          children: [
            _buildSearchSection(isMobile),
            const SizedBox(height: 16),
            _buildIncomeSection(isMobile),
            const SizedBox(height: 12),
            _buildExpensesSection(isMobile),
            const SizedBox(height: 12),
            _buildGrossProfitSection(isMobile),
            const SizedBox(height: 12),
            // ✅ Last Updated (from API, falls back to now)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Text(
                  'Updated: ${_lastUpdated ?? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: Colors.red.shade400),
          const SizedBox(height: 12),
          Text(
            _errorMessage!,
            style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.red.shade700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadData,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            spreadRadius: 1,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildDateField(
                  label: 'Start Date',
                  date: _startDate,
                  onTap: _selectStartDate,
                  isMobile: isMobile,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildDateField(
                  label: 'End Date',
                  date: _endDate,
                  onTap: _selectEndDate,
                  isMobile: isMobile,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _searchData,
                  icon: const Icon(Icons.search, size: 18),
                  label: Text(
                    'Search',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _printReport,
                  icon: const Icon(Icons.print, size: 18),
                  label: Text(
                    'Print',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.primary.withOpacity(0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateField({
    required String label,
    required DateTime date,
    required VoidCallback onTap,
    required bool isMobile,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: isMobile ? 11 : 13,
            fontWeight: FontWeight.w500,
            color: AppColors.textGrey,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.primary.withOpacity(0.1),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('dd/MM/yyyy').format(date),
                  style: GoogleFonts.inter(
                    fontSize: isMobile ? 13 : 14,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // ✅ Reusable stacked "label ... value" row.
  // Label sits on the left, FULL value sits on the right, both
  // on one line with generous space — no column-squeeze, no
  // K/M shortening. Used everywhere below.
  // ==========================================================
  Widget _buildStatRow({
    required String label,
    required String value,
    bool isBold = false,
    Color? valueColor,
    Color? labelColor,
    bool indent = false,
    double labelSize = 14,
    double valueSize = 15,
  }) {
    return Padding(
      padding: EdgeInsets.only(
        left: indent ? 16 : 0,
        top: 8,
        bottom: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: labelSize,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
                color: labelColor ?? AppColors.textDark,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: valueSize,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: valueColor ?? AppColors.textDark,
            ),
            textAlign: TextAlign.right,
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, bool isMobile) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(12),
          topRight: Radius.circular(12),
        ),
      ),
      child: Text(
        title,
        style: GoogleFonts.inter(
          fontSize: isMobile ? 14 : 16,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildIncomeSection(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            spreadRadius: 1,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          _sectionHeader('Income', isMobile),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _buildStatRow(
                  label: 'Gross Sales',
                  value: _formatCurrency(_totalSale),
                  isBold: true,
                  labelSize: isMobile ? 14 : 15,
                  valueSize: isMobile ? 15 : 16,
                ),
                _buildStatRow(
                  label: 'Discount',
                  value: _formatCurrency(_discAmount),
                  valueColor: AppColors.warning,
                  indent: true,
                  labelSize: isMobile ? 13 : 14,
                  valueSize: isMobile ? 14 : 15,
                ),
                _buildStatRow(
                  label: 'Trade Offer',
                  value: _formatCurrency(_toAmount),
                  valueColor: AppColors.warning,
                  indent: true,
                  labelSize: isMobile ? 13 : 14,
                  valueSize: isMobile ? 14 : 15,
                ),
                _buildStatRow(
                  label: 'Net Sale',
                  value: _formatCurrency(_netSale),
                  valueColor: AppColors.success,
                  isBold: true,
                  indent: true,
                  labelSize: isMobile ? 13 : 14,
                  valueSize: isMobile ? 14 : 15,
                ),
                const Divider(height: 20),
                _buildStatRow(
                  label: 'Cost of Goods',
                  value: _formatCurrency(_totalCost),
                  valueColor: AppColors.danger,
                  isBold: true,
                  labelSize: isMobile ? 14 : 15,
                  valueSize: isMobile ? 15 : 16,
                ),
                const Divider(height: 20),
                _buildStatRow(
                  label: 'Total Profit',
                  value: _formatCurrency(_totalProfit),
                  valueColor: AppColors.success,
                  isBold: true,
                  labelSize: isMobile ? 15 : 16,
                  valueSize: isMobile ? 16 : 18,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildExpensesSection(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            spreadRadius: 1,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          _sectionHeader('Expenses', isMobile),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                if (_expenses.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text('No expenses found'),
                  )
                else
                  ..._expenses.map((expense) => _buildStatRow(
                    label: expense.name,
                    value: _formatCurrency(expense.amountRaw),
                    valueColor: expense.amountRaw < 0
                        ? AppColors.danger
                        : AppColors.textDark,
                    labelSize: isMobile ? 13 : 14,
                    valueSize: isMobile ? 14 : 15,
                  )),
                const Divider(height: 20),
                _buildStatRow(
                  label: 'Total Expenses',
                  value: _formatCurrency(_totalExpense),
                  valueColor: AppColors.danger,
                  isBold: true,
                  labelSize: isMobile ? 15 : 16,
                  valueSize: isMobile ? 16 : 18,
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildGrossProfitSection(bool isMobile) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.06),
            spreadRadius: 1,
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        children: [
          _sectionHeader('Summary', isMobile),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(
              children: [
                _buildStatRow(
                  label: 'Gross Profit',
                  value: _formatCurrency(_grossProfit),
                  valueColor:
                  _grossProfit < 0 ? AppColors.danger : AppColors.success,
                  isBold: true,
                  labelSize: isMobile ? 14 : 15,
                  valueSize: isMobile ? 15 : 16,
                ),
                _buildStatRow(
                  label: 'GST',
                  value: _formatCurrency(_gstAmount),
                  valueColor: AppColors.warning,
                  labelSize: isMobile ? 13 : 14,
                  valueSize: isMobile ? 14 : 15,
                ),
                _buildStatRow(
                  label: 'Advance Tax',
                  value: _formatCurrency(_advTaxAmount),
                  valueColor: AppColors.warning,
                  labelSize: isMobile ? 13 : 14,
                  valueSize: isMobile ? 14 : 15,
                ),
                _buildStatRow(
                  label: 'Total Expense',
                  value: _formatCurrency(_totalExpense),
                  valueColor: AppColors.danger,
                  labelSize: isMobile ? 13 : 14,
                  valueSize: isMobile ? 14 : 15,
                ),
                const Divider(height: 20),
                // ✅ Net Profit — highlighted full-width box
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                      vertical: 12, horizontal: 14),
                  decoration: BoxDecoration(
                    color: (_netProfit < 0
                        ? AppColors.danger
                        : AppColors.success)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Net Profit',
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 15 : 16,
                          fontWeight: FontWeight.w700,
                          color: _netProfit < 0
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                      ),
                      Text(
                        _formatCurrency(_netProfit),
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 16 : 18,
                          fontWeight: FontWeight.w700,
                          color: _netProfit < 0
                              ? AppColors.danger
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}