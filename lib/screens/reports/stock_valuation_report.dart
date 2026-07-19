// lib/screens/reports/stock_valuation_report.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:grain_suite/models/stock_report_model.dart';
import 'package:grain_suite/screens/dashboard/widgets/custom_app_bar.dart';
import 'package:grain_suite/screens/sidebar/sidebar.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../services/api_service.dart';

class StockValuationReport extends StatefulWidget {
  const StockValuationReport({super.key});

  @override
  State<StockValuationReport> createState() => _StockValuationReportState();
}

class _StockValuationReportState extends State<StockValuationReport> {
  // ✅ Dropdown option lists — loaded from the API (each already includes "All")
  List<SimpleOption> _warehouses = [SimpleOption(id: 0, name: 'All')];
  List<SimpleOption> _companies = [SimpleOption(id: 0, name: 'All')];
  List<SimpleOption> _categories = [SimpleOption(id: 0, name: 'All')];

  int _selectedWarehouseId = 0;
  int _selectedCompanyId = 0;
  int _selectedCategoryId = 0;

  // ✅ Zero-stock items are always hidden (zero_product = 1), matching the portal's default

  List<StockValuationItem> _filteredData = [];
  StockValuationSummary _summary = StockValuationSummary.empty();

  final Map<int, double> _valuationMap = {};
  final Map<int, double> _totalAmountMap = {};
  final Map<int, TextEditingController> _controllers = {};

  bool _isLoadingFilters = true;
  bool _isLoadingData = false;
  String? _errorMessage;

  // ✅ Column widths defined once so header/body/footer/table-width all stay in sync
  static const double _wSr = 40;
  static const double _wDesc = 120;
  static const double _wLot = 100;
  static const double _wGodown = 150;
  static const double _wMunds = 70;
  static const double _wTotalWt = 70;
  static const double _wCostPrice = 100;
  static const double _wValuation = 120;
  static const double _wTotalAmt = 130;
  static const double _hPad = 12;

  static const double _tableContentWidth = _wSr +
      _wDesc +
      _wLot +
      _wGodown +
      _wMunds +
      _wTotalWt +
      _wCostPrice +
      _wValuation +
      _wTotalAmt +
      (_hPad * 2);

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  // ✅ Load dropdown options first, then load the table with default filters
  Future<void> _initScreen() async {
    await _loadFilterOptions();
    await _loadData();
  }

  Future<void> _loadFilterOptions() async {
    setState(() => _isLoadingFilters = true);

    try {
      final api = ApiService();
      await api.loadCredentials();

      if (api.loginKey == null || api.mh == null) {
        setState(() {
          _errorMessage = 'Please login again';
          _isLoadingFilters = false;
        });
        return;
      }

      final results = await Future.wait([
        api.getWarehouses(),
        api.getCompanies(),
        api.getCategories(companyId: 0),
      ]);

      final warehouseRes = results[0];
      final companyRes = results[1];
      final categoryRes = results[2];

      setState(() {
        if (warehouseRes['status'] == true) {
          _warehouses = SimpleOption.listFromResponse(warehouseRes);
        }
        if (companyRes['status'] == true) {
          _companies = SimpleOption.listFromResponse(companyRes);
        }
        if (categoryRes['status'] == true) {
          _categories = SimpleOption.listFromResponse(categoryRes);
        }
        _isLoadingFilters = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load filters: $e';
        _isLoadingFilters = false;
      });
    }
  }

  // ✅ Company changed -> categories depend on company, so refetch them
  Future<void> _onCompanyChanged(int? companyId) async {
    if (companyId == null) return;
    setState(() {
      _selectedCompanyId = companyId;
      _selectedCategoryId = 0; // reset category since the list is about to change
    });

    try {
      final api = ApiService();
      final res = await api.getCategories(companyId: companyId);
      if (res['status'] == true) {
        setState(() {
          _categories = SimpleOption.listFromResponse(res);
        });
      }
    } catch (_) {
      // keep old categories on failure — non-critical
    }
  }

  // ✅ Fetch the actual stock valuation table from the API
  Future<void> _loadData() async {
    setState(() {
      _isLoadingData = true;
      _errorMessage = null;
    });

    try {
      final api = ApiService();
      await api.loadCredentials();

      if (api.loginKey == null || api.mh == null) {
        setState(() {
          _errorMessage = 'Please login again';
          _isLoadingData = false;
        });
        return;
      }

      final response = await api.getStockValuation(
        wId: _selectedWarehouseId,
        companyId: _selectedCompanyId,
        categoryId: _selectedCategoryId,
        zeroProduct: 1,
      );

      if (response['status'] == true) {
        final data = StockValuationData.fromJson(response);

        // ✅ Dispose old controllers before replacing the list
        for (var c in _controllers.values) {
          c.dispose();
        }
        _controllers.clear();
        _valuationMap.clear();
        _totalAmountMap.clear();

        for (var i = 0; i < data.items.length; i++) {
          final item = data.items[i];
          _valuationMap[i] = item.valuationRaw;
          _totalAmountMap[i] = item.totalAmountRaw;
          _controllers[i] = TextEditingController(
            text: item.valuationRaw == 0
                ? ''
                : item.valuationRaw.toStringAsFixed(2),
          );
        }

        setState(() {
          _filteredData = data.items;
          _summary = data.summary;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Failed to load data';
          _filteredData = [];
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Network error. Please check your connection.';
      });
    }

    setState(() {
      _isLoadingData = false;
    });
  }

  Future<void> _applyFilters() async {
    await _loadData();
  }

  Future<void> _resetFilters() async {
    setState(() {
      _selectedWarehouseId = 0;
      _selectedCompanyId = 0;
      _selectedCategoryId = 0;
    });
    // company reset to "All" -> categories should show the full list again
    try {
      final api = ApiService();
      final res = await api.getCategories(companyId: 0);
      if (res['status'] == true) {
        setState(() {
          _categories = SimpleOption.listFromResponse(res);
        });
      }
    } catch (_) {}
    await _loadData();
  }

  void _updateValuation(int index, double value) {
    setState(() {
      _valuationMap[index] = value;
      final munds = _filteredData[index].mundsRaw;
      final newTotal = value * munds;
      _totalAmountMap[index] = newTotal;
      _filteredData[index].valuationRaw = value;
      _filteredData[index].totalAmountRaw = newTotal;
    });
  }

  // ✅ Called when the Valuation field is cleared to empty — reverts
  // Total Amount back to the original cost-price-based value
  // (munds × cost price), NOT zero.
  void _resetToDefaultValuation(int index) {
    setState(() {
      final defaultTotal = _filteredData[index].defaultTotalAmountRaw;
      _valuationMap[index] = 0;
      _totalAmountMap[index] = defaultTotal;
      _filteredData[index].valuationRaw = 0;
      _filteredData[index].totalAmountRaw = defaultTotal;
    });
  }

  double _getTotalAmount() {
    double total = 0;
    for (int i = 0; i < _filteredData.length; i++) {
      total += _totalAmountMap[i] ?? _filteredData[i].totalAmountRaw;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    const int nodp = 2;

    return Scaffold(
      backgroundColor: AppColors.backgroundGrey,
      appBar: CustomAppBar(
        title: 'Stock Valuation',
        showBackButton: true,
        onBackPressed: () {
          final provider = Provider.of<SidebarProvider>(context, listen: false);
          provider.setCurrentItem(SidebarItem.stockReport);
          Navigator.pop(context);
          // ✅ Re-open the sidebar drawer on the screen we're returning to,
          // so the user lands back in the menu instead of a bare dashboard.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            provider.openSidebar();
          });
        },
      ),
      body: _isLoadingFilters
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 16),
            Text('Loading filters...', style: TextStyle(color: AppColors.textGrey)),
          ],
        ),
      )
          : Column(
        children: [
          // ✅ Filters Section
          Container(
            padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 16, vertical: isMobile ? 10 : 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildFilterDropdown(
                        label: 'Warehouse',
                        value: _selectedWarehouseId,
                        options: _warehouses,
                        onChanged: (value) {
                          setState(() => _selectedWarehouseId = value!);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFilterDropdown(
                        label: 'Company',
                        value: _selectedCompanyId,
                        options: _companies,
                        onChanged: _onCompanyChanged,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildFilterDropdown(
                        label: 'Category',
                        value: _selectedCategoryId,
                        options: _categories,
                        onChanged: (value) {
                          setState(() => _selectedCategoryId = value!);
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: isMobile ? 120 : 150,
                      child: ElevatedButton(
                        onPressed: _isLoadingData ? null : _applyFilters,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          'Search',
                          style: GoogleFonts.inter(fontSize: isMobile ? 13 : 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: isMobile ? 120 : 150,
                      child: OutlinedButton(
                        onPressed: _isLoadingData ? null : _resetFilters,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          side: const BorderSide(color: AppColors.primary),
                        ),
                        child: Text(
                          'Reset',
                          style: GoogleFonts.inter(fontSize: isMobile ? 13 : 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ✅ Table Section
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _isLoadingData
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : _errorMessage != null
                    ? _buildErrorState()
                    : _filteredData.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 60, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'No records found',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                )
                    : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: _tableContentWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 10),
                          decoration: const BoxDecoration(color: AppColors.primary),
                          child: Row(
                            children: [
                              _buildHeader('Sr#', width: _wSr),
                              _buildHeader('Description', width: _wDesc),
                              _buildHeader('Lot#', width: _wLot),
                              _buildHeader('Godown', width: _wGodown),
                              _buildHeader('Munds', width: _wMunds, alignRight: true),
                              _buildHeader('Total Wt', width: _wTotalWt, alignRight: true),
                              _buildHeader('Cost Price', width: _wCostPrice, alignRight: true),
                              _buildHeader('Valuation', width: _wValuation, alignRight: true),
                              _buildHeader('Total Amt', width: _wTotalAmt, alignRight: true),
                            ],
                          ),
                        ),

                        // Body
                        Expanded(
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: _filteredData.length,
                            itemBuilder: (context, index) {
                              final item = _filteredData[index];
                              final isEven = index % 2 == 0;

                              double totalAmount = _totalAmountMap[index] ?? item.totalAmountRaw;

                              return Container(
                                decoration: BoxDecoration(
                                  color: isEven ? Colors.white : Colors.grey.shade50,
                                  border: Border(
                                    bottom: BorderSide(color: Colors.grey.shade200, width: 0.5),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 6),
                                  child: Row(
                                    children: [
                                      _buildCell(item.srNo.toString(), width: _wSr),
                                      _buildCell(item.description, width: _wDesc),
                                      _buildCell(item.lotNo, width: _wLot),
                                      _buildCell(item.godown, width: _wGodown),
                                      _buildCell(item.mundsRaw.toStringAsFixed(2), width: _wMunds, alignRight: true),
                                      _buildCell(item.totalWeightRaw.toStringAsFixed(0), width: _wTotalWt, alignRight: true),
                                      _buildCell(item.costPriceRaw.toStringAsFixed(nodp), width: _wCostPrice, alignRight: true),
                                      // Valuation Input
                                      SizedBox(
                                        width: _wValuation,
                                        child: Padding(
                                          padding: const EdgeInsets.only(right: 8),
                                          child: TextField(
                                            controller: _controllers[index],
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor: Colors.grey.shade50,
                                              border: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(6),
                                                borderSide: BorderSide.none,
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius: BorderRadius.circular(6),
                                                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                                              ),
                                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                              isDense: true,
                                            ),
                                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              color: AppColors.textDark,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            textAlign: TextAlign.center,
                                            onChanged: (value) {
                                              if (value.isEmpty) {
                                                // ✅ Field cleared -> revert to the
                                                // original cost-price-based total
                                                // (matches the portal's behavior)
                                                _resetToDefaultValuation(index);
                                              } else {
                                                final newValuation = double.tryParse(value) ?? 0;
                                                _updateValuation(index, newValuation);
                                              }
                                            },
                                          ),
                                        ),
                                      ),
                                      _buildCell(
                                        totalAmount.toStringAsFixed(nodp),
                                        width: _wTotalAmt,
                                        alignRight: true,
                                        textColor: totalAmount < 0 ? AppColors.danger : AppColors.primary,
                                        isBold: true,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        // Grand Total Row
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.08),
                            border: Border(top: BorderSide(color: AppColors.primary, width: 2)),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: _hPad, vertical: 10),
                          child: Row(
                            children: [
                              const SizedBox(width: _wSr),
                              const SizedBox(width: _wDesc),
                              const SizedBox(width: _wLot),
                              const SizedBox(width: _wGodown),
                              const SizedBox(width: _wMunds),
                              const SizedBox(width: _wTotalWt),
                              const SizedBox(width: _wCostPrice),
                              SizedBox(
                                width: _wValuation,
                                child: Text(
                                  'Total:',
                                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                              SizedBox(
                                width: _wTotalAmt,
                                child: Text(
                                  _getTotalAmount().toStringAsFixed(nodp),
                                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                                  textAlign: TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ✅ Footer - Clean Summary
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.list_alt, size: 18, color: Colors.white.withOpacity(0.7)),
                    const SizedBox(width: 8),
                    Text(
                      '${_filteredData.length} Records',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: Colors.white.withOpacity(0.9)),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.attach_money, size: 18, color: AppColors.secondaryLight),
                      const SizedBox(width: 4),
                      Text(
                        _getTotalAmount().toStringAsFixed(nodp),
                        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.secondaryLight),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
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
            style: GoogleFonts.inter(fontSize: 15, color: Colors.red.shade700),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadData,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ✅ Dropdown driven by API options (id-based, not name-based)
  Widget _buildFilterDropdown({
    required String label,
    required int value,
    required List<SimpleOption> options,
    required ValueChanged<int?> onChanged,
  }) {
    // ✅ Safety: if the currently selected id isn't in the list (e.g. right
    // after a company change reset categories), fall back to 0 ("All")
    final validValue = options.any((o) => o.id == value) ? value : 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: validValue,
          isExpanded: true,
          hint: Text(label, style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600)),
          style: GoogleFonts.inter(fontSize: 12, color: AppColors.textDark, fontWeight: FontWeight.w500),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(8),
          items: options.map((option) {
            return DropdownMenuItem<int>(
              value: option.id,
              child: Text(option.name, style: GoogleFonts.inter(fontSize: 12), overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildHeader(String text, {required double width, bool alignRight = false}) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        style: GoogleFonts.inter(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.3),
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
      ),
    );
  }

  Widget _buildCell(
      String text, {
        required double width,
        bool alignRight = false,
        Color? textColor,
        bool isBold = false,
      }) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
          color: textColor ?? AppColors.textDark,
        ),
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}