import 'package:flutter/material.dart';
import '../models/production_model.dart';
import '../services/production_service.dart';
import '../widgets/filter_section.dart';
import '../widgets/summary_card.dart';
import '../widgets/active_filter.dart';
import '../widgets/lot_tile.dart';
import '../widgets/report_summary.dart';

class ProductionSummaryScreen extends StatefulWidget {
  const ProductionSummaryScreen({super.key});

  @override
  State<ProductionSummaryScreen> createState() =>
      _ProductionSummaryScreenState();
}

class _ProductionSummaryScreenState extends State<ProductionSummaryScreen> {
  bool _isLoading = true;
  ProductionSummary? _summary;

  // Filter values
  String _selectedProduct = 'Paddy 1509';
  String _selectedLot = 'All';
  String _fromDate = 'Start Date';
  String _toDate = 'End Date';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final data = await ProductionService.getProductionSummary();
      setState(() {
        _summary = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading data: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Production Summary'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _summary == null
          ? const Center(child: Text('No data available'))
          : Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Filter Section
                  FilterSection(
                    selectedProduct: _selectedProduct,
                    selectedLot: _selectedLot,
                    fromDate: _fromDate,
                    toDate: _toDate,
                    onApply: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Filters applied')),
                      );
                    },
                    onReset: () {
                      setState(() {
                        _selectedProduct = 'Paddy 1509';
                        _selectedLot = 'All';
                        _fromDate = 'Start Date';
                        _toDate = 'End Date';
                      });
                    },
                    onPrint: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Printing...')),
                      );
                    },
                    onExport: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Exporting...')),
                      );
                    },
                  ),

                  // Summary Cards
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: SummaryCard(
                            title: 'Total Paddy WT',
                            value: '${_summary!.totalPaddyWt} KG',
                            icon: Icons.agriculture,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SummaryCard(
                            title: 'Total Bags',
                            value: _summary!.totalBags.toString(),
                            icon: Icons.inventory,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Active Filters
                  ActiveFilter(
                    product: _selectedProduct,
                    lot: _selectedLot,
                    dateRange: 'Start - End',
                  ),
                  const SizedBox(height: 8),

                  // Lot-wise Breakdown Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'PADDY LOT-WISE BREAKDOWN',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Report Date: 11 July 2026',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Lot Tiles
                  ..._summary!.lots.map((lot) => LotTile(lotData: lot)),

                  const SizedBox(height: 8),

                  // Report Summary
                  ReportSummary(
                    totalBags: _summary!.totalBags,
                    totalPaddyWt: _summary!.totalPaddyWt,
                    avgYield: _summary!.avgYield,
                    totalStockValue: _summary!.totalStockValue,
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      // Bottom Navigation
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(Icons.dashboard, 'Dashboard', 0),
              _buildNavItem(Icons.assessment, 'Reports', 1, isSelected: true),
              _buildNavItem(Icons.payment, 'Payments', 2),
              _buildNavItem(Icons.more_horiz, 'More', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index,
      {bool isSelected = false}) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label tapped')),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.blue.shade700 : Colors.grey.shade600,
              size: 24,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isSelected ? Colors.blue.shade700 : Colors.grey.shade600,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}