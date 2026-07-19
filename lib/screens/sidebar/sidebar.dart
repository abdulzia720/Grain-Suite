  import 'package:flutter/material.dart';
  import 'package:google_fonts/google_fonts.dart';
import 'package:grain_suite/screens/reports/stock_valuation_report.dart';
  import 'package:provider/provider.dart';
  import 'package:shared_preferences/shared_preferences.dart';
  import 'dart:convert';
  import '../../config/app_colors.dart';
  import '../auth/login_screen.dart';
  import '../reports/profit_loss_report.dart';  // ✅ Import Profit & Loss Report

  // ✅ Sidebar Navigation Items
  enum SidebarItem {
    dashboard,
    sales,
    purchases,
    inventory,
    customers,
    suppliers,
    reports,
    expenses,
    payments,
    settings,
    logout,
    // ✅ Reports sub-items
    profitLoss,
    stockReport,
    productionReport,
    purchaseReport,
    salesReport,
    exportReport,
  }

  // ✅ Sidebar State Management
  class SidebarProvider extends ChangeNotifier {
    SidebarItem _currentItem = SidebarItem.dashboard;
    bool _isOpen = false;

    SidebarItem get currentItem => _currentItem;
    bool get isOpen => _isOpen;

    void setCurrentItem(SidebarItem item) {
      _currentItem = item;
      notifyListeners();
    }

    void toggleSidebar() {
      _isOpen = !_isOpen;
      notifyListeners();
    }

    void openSidebar() {
      _isOpen = true;
      notifyListeners();
    }

    void closeSidebar() {
      _isOpen = false;
      notifyListeners();
    }
  }

  class Sidebar extends StatefulWidget {
    final Widget child;
    final String userName;
    final String userRole;
    final String groupName;
    final String userLogo;
    final String userMobile;

    const Sidebar({
      super.key,
      required this.child,
      required this.userName,
      required this.userRole,
      required this.groupName,
      required this.userLogo,
      required this.userMobile,
    });

    @override
    State<Sidebar> createState() => _SidebarState();
  }

  class _SidebarState extends State<Sidebar> with SingleTickerProviderStateMixin {
    bool _isOpen = false;
    bool _reportsExpanded = false;
    late AnimationController _animationController;
    late Animation<Offset> _slideAnimation;

    @override
    void initState() {
      super.initState();
      _initAnimations();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final provider = Provider.of<SidebarProvider>(context, listen: false);
        provider.addListener(_onProviderChanged);
      });
    }

    void _onProviderChanged() {
      final provider = Provider.of<SidebarProvider>(context, listen: false);
      if (provider.isOpen != _isOpen) {
        setState(() {
          _isOpen = provider.isOpen;
        });
        if (_isOpen) {
          _animationController.forward();
        } else {
          _animationController.reverse();
        }
      }
    }

    void _initAnimations() {
      _animationController = AnimationController(
        duration: const Duration(milliseconds: 300),
        vsync: this,
      );

      _slideAnimation = Tween<Offset>(
        begin: const Offset(-1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ));
    }

    void _toggleSidebar() {
      final provider = Provider.of<SidebarProvider>(context, listen: false);
      provider.toggleSidebar();
    }

    Future<void> _navigateTo(SidebarItem item) async {
      final provider = Provider.of<SidebarProvider>(context, listen: false);
      provider.setCurrentItem(item);
      provider.closeSidebar();

      switch (item) {
        case SidebarItem.dashboard:
        // Already on dashboard
          break;
        case SidebarItem.logout:
          _showLogoutDialog();
          break;
        case SidebarItem.profitLoss:
        // ✅ Navigate to Profit & Loss Report
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProfitLossReport()),
          );
          break;
        case SidebarItem.stockReport:
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const StockValuationReport()),
          );
          break;
        case SidebarItem.productionReport:
          _showComingSoon('Production Report');
          break;
        case SidebarItem.purchaseReport:
          _showComingSoon('Purchase Report');
          break;
        case SidebarItem.salesReport:
          _showComingSoon('Sales Report');
          break;
        case SidebarItem.exportReport:
          _showComingSoon('Export Report');
          break;
        default:
          _showComingSoon(_getItemTitle(item));
          break;
      }
    }

    void _showComingSoon(String title) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title page coming soon!'),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 2),
        ),
      );
    }

    String _getItemTitle(SidebarItem item) {
      switch (item) {
        case SidebarItem.dashboard: return 'Dashboard';
        case SidebarItem.sales: return 'Sales';
        case SidebarItem.purchases: return 'Purchases';
        case SidebarItem.inventory: return 'Inventory';
        case SidebarItem.customers: return 'Customers';
        case SidebarItem.suppliers: return 'Suppliers';
        case SidebarItem.reports: return 'Reports';
        case SidebarItem.expenses: return 'Expenses';
        case SidebarItem.payments: return 'Payments';
        case SidebarItem.settings: return 'Settings';
        case SidebarItem.logout: return 'Logout';
        case SidebarItem.profitLoss: return 'Profit & Loss';
        case SidebarItem.stockReport: return 'Stock Report';
        case SidebarItem.productionReport: return 'Production Report';
        case SidebarItem.purchaseReport: return 'Purchase Report';
        case SidebarItem.salesReport: return 'Sales Report';
        case SidebarItem.exportReport: return 'Export Report';
      }
    }

    void _showLogoutDialog() {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.logout, color: AppColors.danger, size: 28),
                ),
                const SizedBox(width: 12),
                Text(
                  'Logout',
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
            content: Text(
              'Are you sure you want to logout?',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textGrey,
                height: 1.5,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textGrey,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Cancel', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  _performLogout();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                child: Text('Logout', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ],
          );
        },
      );
    }

    Future<void> _performLogout() async {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 40, width: 40, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary)),
                  SizedBox(height: 16),
                  Text('Logging out...', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textGrey)),
                ],
              ),
            ),
          ),
        ),
      );

      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        await Future.delayed(const Duration(milliseconds: 500));

        if (mounted) {
          Navigator.of(context).pop();
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
          );
        }
      } catch (e) {
        print('❌ Logout error: $e');
        if (mounted) {
          Navigator.of(context).pop();
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
          );
        }
      }
    }

    @override
    void dispose() {
      _animationController.dispose();
      super.dispose();
    }

    @override
    Widget build(BuildContext context) {
      final screenWidth = MediaQuery.of(context).size.width;
      final isMobile = screenWidth < 600;

      final double sidebarWidth;
      if (screenWidth < 380) {
        sidebarWidth = screenWidth * 0.8;
      } else if (screenWidth < 600) {
        sidebarWidth = screenWidth * 0.75;
      } else {
        sidebarWidth = 320.0;
      }

      return Consumer<SidebarProvider>(
        builder: (context, provider, child) {
          return Stack(
            children: [
              // ✅ Main Content
              widget.child,

              // ✅ Dark overlay + tap-to-close
              if (_isOpen)
                Positioned.fill(
                  child: GestureDetector(
                    onTap: _toggleSidebar,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      color: Colors.black.withOpacity(0.4),
                    ),
                  ),
                ),

              // ✅ Sidebar
              AnimatedBuilder(
                animation: _animationController,
                builder: (context, child) {
                  return SlideTransition(
                    position: _slideAnimation,
                    child: Container(
                      width: sidebarWidth,
                      height: double.infinity,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            spreadRadius: 2,
                            blurRadius: 20,
                            offset: const Offset(4, 0),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // ✅ User Profile Section
                          Container(
                            padding: EdgeInsets.all(isMobile ? 12 : 16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.white.withOpacity(0.05),
                                  Colors.white.withOpacity(0.0),
                                ],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 20),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: isMobile ? 50 : 58,
                                      height: isMobile ? 50 : 58,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withOpacity(0.15),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.4),
                                          width: 2,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: widget.userLogo.isNotEmpty
                                            ? Image.network(
                                          widget.userLogo,
                                          width: isMobile ? 50 : 58,
                                          height: isMobile ? 50 : 58,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return _buildLogoFallback(isMobile);
                                          },
                                          loadingBuilder: (context, child, progress) {
                                            if (progress == null) return child;
                                            return Center(
                                              child: SizedBox(
                                                width: 20,
                                                height: 20,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white.withOpacity(0.8),
                                                ),
                                              ),
                                            );
                                          },
                                        )
                                            : _buildLogoFallback(isMobile),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            widget.userName,
                                            style: GoogleFonts.inter(
                                              fontSize: isMobile ? 16 : 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                              letterSpacing: 0.2,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            widget.userRole,
                                            style: GoogleFonts.inter(
                                              fontSize: isMobile ? 12 : 13,
                                              color: AppColors.secondaryLight,
                                              fontWeight: FontWeight.w500,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (widget.groupName.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    widget.groupName,
                                    style: GoogleFonts.inter(
                                      fontSize: isMobile ? 11 : 12,
                                      color: Colors.white.withOpacity(0.6),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                if (widget.userMobile.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.userMobile,
                                    style: GoogleFonts.inter(
                                      fontSize: isMobile ? 11 : 12,
                                      color: Colors.white.withOpacity(0.5),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // ✅ Divider
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 32),
                            child: Divider(
                              height: 24,
                              thickness: 0.5,
                              color: Colors.white.withOpacity(0.3),
                            ),
                          ),

                          // ✅ Menu Items
                          Expanded(
                            child: SingleChildScrollView(
                              padding: EdgeInsets.symmetric(vertical: isMobile ? 4 : 8),
                              child: Column(
                                children: [
                                  _buildMenuItem(
                                    icon: Icons.dashboard,
                                    title: 'Dashboard',
                                    item: SidebarItem.dashboard,
                                  ),
                                  _buildMenuItem(
                                    icon: Icons.shopping_cart,
                                    title: 'Sales',
                                    item: SidebarItem.sales,
                                  ),
                                  _buildMenuItem(
                                    icon: Icons.inbox,
                                    title: 'Purchases',
                                    item: SidebarItem.purchases,
                                  ),
                                  _buildMenuItem(
                                    icon: Icons.inventory_2,
                                    title: 'Inventory',
                                    item: SidebarItem.inventory,
                                  ),
                                  _buildMenuItem(
                                    icon: Icons.people,
                                    title: 'Customers',
                                    item: SidebarItem.customers,
                                  ),
                                  _buildMenuItem(
                                    icon: Icons.handshake,
                                    title: 'Suppliers',
                                    item: SidebarItem.suppliers,
                                  ),
                                  _buildExpandableReports(),
                                  _buildMenuItem(
                                    icon: Icons.money_off,
                                    title: 'Expenses',
                                    item: SidebarItem.expenses,
                                  ),
                                  _buildMenuItem(
                                    icon: Icons.payment,
                                    title: 'Payments',
                                    item: SidebarItem.payments,
                                  ),

                                  // ✅ Divider before Settings
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 32),
                                    child: Divider(
                                      height: 24,
                                      thickness: 0.5,
                                      color: Colors.white.withOpacity(0.3),
                                    ),
                                  ),

                                  _buildMenuItem(
                                    icon: Icons.settings,
                                    title: 'Settings',
                                    item: SidebarItem.settings,
                                  ),

                                  // ✅ Divider before Logout
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: isMobile ? 20 : 32),
                                    child: Divider(
                                      height: 24,
                                      thickness: 0.5,
                                      color: Colors.white.withOpacity(0.3),
                                    ),
                                  ),

                                  _buildMenuItem(
                                    icon: Icons.logout,
                                    title: 'Logout',
                                    item: SidebarItem.logout,
                                    isLogout: true,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // ✅ Footer
                          Container(
                            padding: EdgeInsets.symmetric(vertical: isMobile ? 12 : 16),
                            child: Text(
                              'v1.0.0',
                              style: GoogleFonts.inter(
                                fontSize: isMobile ? 10 : 12,
                                color: Colors.white.withOpacity(0.3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      );
    }

    Widget _buildLogoFallback(bool isMobile) {
      final initial = widget.userName.isNotEmpty
          ? widget.userName.trim()[0].toUpperCase()
          : '?';
      return Center(
        child: Text(
          initial,
          style: GoogleFonts.inter(
            fontSize: isMobile ? 26 : 30,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }

    // ✅ Reports — expandable section with sub-report items
    static const List<SidebarItem> _reportItems = [
      SidebarItem.profitLoss,
      SidebarItem.stockReport,
      SidebarItem.productionReport,
      SidebarItem.purchaseReport,
      SidebarItem.salesReport,
      SidebarItem.exportReport,
    ];

    Widget _buildExpandableReports() {
      final provider = Provider.of<SidebarProvider>(context);
      final isAnyReportSelected = _reportItems.contains(provider.currentItem);

      return Column(
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _reportsExpanded = !_reportsExpanded;
              });
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                gradient: isAnyReportSelected
                    ? LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.white.withOpacity(0.12),
                    Colors.white.withOpacity(0.04),
                  ],
                )
                    : null,
                borderRadius: BorderRadius.circular(10),
                border: isAnyReportSelected
                    ? Border.all(color: Colors.white.withOpacity(0.15), width: 1)
                    : null,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.assessment,
                      color: isAnyReportSelected
                          ? AppColors.secondaryLight
                          : Colors.white.withOpacity(0.6),
                      size: 20,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        'Reports',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: isAnyReportSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isAnyReportSelected ? Colors.white : Colors.white.withOpacity(0.7),
                        ),
                      ),
                    ),
                    Icon(
                      _reportsExpanded ? Icons.expand_less : Icons.expand_more,
                      color: Colors.white.withOpacity(0.6),
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // ✅ Sub-reports
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: _reportsExpanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Column(
              children: _reportItems
                  .map((item) => _buildSubMenuItem(
                title: _getItemTitle(item),
                item: item,
              ))
                  .toList(),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      );
    }

    Widget _buildSubMenuItem({
      required String title,
      required SidebarItem item,
    }) {
      final provider = Provider.of<SidebarProvider>(context);
      final isSelected = provider.currentItem == item;

      return InkWell(
        onTap: () => _navigateTo(item),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          margin: const EdgeInsets.only(left: 12, right: 12, top: 1, bottom: 1),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white.withOpacity(0.08) : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(
              children: [
                const SizedBox(width: 36),
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? AppColors.secondaryLight
                        : Colors.white.withOpacity(0.5),
                  ),
                ),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? Colors.white : Colors.white.withOpacity(0.65),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget _buildMenuItem({
      required IconData icon,
      required String title,
      required SidebarItem item,
      bool isLogout = false,
    }) {
      final provider = Provider.of<SidebarProvider>(context);
      final isSelected = provider.currentItem == item;

      return InkWell(
        onTap: () => _navigateTo(item),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: BoxDecoration(
            gradient: isSelected
                ? LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Colors.white.withOpacity(0.12),
                Colors.white.withOpacity(0.04),
              ],
            )
                : null,
            borderRadius: BorderRadius.circular(10),
            border: isSelected
                ? Border.all(
              color: Colors.white.withOpacity(0.15),
              width: 1,
            )
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(
                  icon,
                  color: isLogout
                      ? AppColors.danger.withOpacity(0.8)
                      : isSelected
                      ? AppColors.secondaryLight
                      : Colors.white.withOpacity(0.6),
                  size: 20,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isLogout
                          ? AppColors.danger.withOpacity(0.8)
                          : isSelected
                          ? Colors.white
                          : Colors.white.withOpacity(0.7),
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 3,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryLight,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }
  }