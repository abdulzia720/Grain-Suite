import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../config/app_colors.dart';
import '../../models/dashboard_model.dart';
import '../../services/api_service.dart';
import 'widgets/summary_card.dart';
import 'widgets/payment_plans_card.dart';
import 'widgets/credit_exposure_card.dart';
import 'widgets/activity_log_card.dart';
import 'widgets/bank_cash_card.dart';
import 'widgets/welcome_header.dart';
import 'widgets/shimmer_loading.dart';
import '../auth/login_screen.dart';
import '../sidebar/sidebar.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  bool _isLoading = true;
  bool _isRefreshing = false;
  int _refreshCount = 0;

  // ✅ Data
  DashboardData? _dashboardData;
  DashboardSummary? _summary;
  List<PaymentPlan> _paymentPlans = [];
  List<BankAccount> _bankAccounts = [];
  List<CreditExposure> _creditExposures = [];
  List<ActivityLog> _activityLogs = [];

  // ✅ User Data
  String _userName = 'User';
  String _groupName = '';
  String _userRole = '';
  String _userLogo = '';
  String _userMobile = '';

  // ✅ Date Range
  String _startDate = '2026-01-01';
  String _endDate = '2026-07-31';

  String? _errorMessage;

  // ✅ FIX: Track orientation so we can force a clean rebuild of the
  // scrollable content tree when it changes. Flutter's incremental
  // relayout sometimes leaves stale RenderObjects painted on top of
  // the new layout when a shrinkWrap GridView/ListView combo is kept
  // alive (AutomaticKeepAliveClientMixin) and rotated — this shows up
  // as the "ghost" activity-log text bleeding through the summary
  // cards. Giving the subtree a fresh Key on orientation change forces
  // Flutter to tear down and rebuild it instead of patching it, which
  // eliminates the stale paint.
  Orientation? _lastOrientation;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  // ✅ Open Sidebar - Using Provider
  void _toggleSidebar() {
    final provider = Provider.of<SidebarProvider>(context, listen: false);
    provider.toggleSidebar();
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_startDate) ?? DateTime(2026, 1, 1),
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
      final newStartDate = picked.toString().split(' ')[0];
      final endDateObj = DateTime.tryParse(_endDate) ?? DateTime(2026, 7, 31);

      if (picked.isAfter(endDateObj)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Start date cannot be after end date'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      setState(() {
        _startDate = newStartDate;
      });
    }
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_endDate) ?? DateTime(2026, 7, 31),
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
      final newEndDate = picked.toString().split(' ')[0];
      final startDateObj = DateTime.tryParse(_startDate) ?? DateTime(2026, 1, 1);

      if (picked.isBefore(startDateObj)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('End date cannot be before start date'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }

      setState(() {
        _endDate = newEndDate;
        _isLoading = true;
        _dashboardData = null;
      });

      await _loadDashboardData(forceReload: true);
    }
  }

  Future<void> _loadUserData() async {
    try {
      await ApiService().loadCredentials();
      final userData = ApiService().userData;
      if (userData != null) {
        setState(() {
          _userName = userData['full_name'] ?? 'User';
          _groupName = userData['group_name'] ?? '';
          _userRole = userData['user_type'] ?? 'User';
          _userLogo = userData['logo'] ?? '';
          _userMobile = userData['user_mobile'] ?? '';
        });
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
    }
  }

  Future<void> _loadDashboardData({bool forceReload = false}) async {
    if (!forceReload && _dashboardData != null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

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

      final results = await Future.wait([
        api.getDashboardSummary(sDate: _startDate, eDate: _endDate),
        api.getBankCash(),
        api.getPaymentPlans(),
        api.getActivityLog(limit: 15),
        api.getCreditExposure(),
      ]);

      if (results[0] != null && results[0]['status'] == true) {
        final data = results[0]['data'] ?? {};
        _summary = DashboardSummary.fromJson(data);
        final period = data['period'] ?? {};
        if (period['start_date'] != null) _startDate = period['start_date'];
        if (period['end_date'] != null) _endDate = period['end_date'];
      }

      if (results[1] != null && results[1]['status'] == true) {
        final banks = results[1]['banks'] as List? ?? [];
        final cash = results[1]['cash'] as List? ?? [];
        _bankAccounts = [];
        for (var item in banks) _bankAccounts.add(BankAccount.fromJson(item));
        for (var item in cash) _bankAccounts.add(BankAccount.fromJson(item));
      }

      if (results[2] != null && results[2]['status'] == true) {
        final data = results[2]['data'] as List? ?? [];
        _paymentPlans = data.map((e) => PaymentPlan.fromJson(e)).toList();
      }

      if (results[3] != null && results[3]['status'] == true) {
        final data = results[3]['data'] as List? ?? [];
        _activityLogs = data.map((e) => ActivityLog.fromJson(e)).toList();
      }

      if (results[4] != null && results[4]['status'] == true) {
        final data = results[4]['data'] as List? ?? [];
        _creditExposures = data.map((e) => CreditExposure.fromJson(e)).toList();
      }

      _dashboardData = DashboardData(
        userName: _userName,
        groupName: _groupName,
        userRole: _userRole,
        summary: _summary,
        bankAccounts: _bankAccounts,
        paymentPlans: _paymentPlans,
        activityLogs: _activityLogs,
        creditExposures: _creditExposures,
        totalBank: _bankAccounts
            .where((a) => !a.isCash)
            .fold(0, (sum, a) => sum + a.balanceValue),
        totalCash: _bankAccounts
            .where((a) => a.isCash)
            .fold(0, (sum, a) => sum + a.balanceValue),
      );

    } catch (e) {
      print('❌ Error loading dashboard: $e');
      _errorMessage = 'Network error. Please check your connection.';
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _refreshDashboard() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      _refreshCount++;
      _dashboardData = null;
    });

    await _loadDashboardData(forceReload: true);

    setState(() {
      _isRefreshing = false;
    });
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
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.logout, color: Colors.red, size: 28),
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
                backgroundColor: Colors.red,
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
      await ApiService().logout();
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
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      // ✅ FIX: OrientationBuilder detects the rotation and lets us key
      // the body so Flutter fully rebuilds it instead of trying to
      // incrementally relayout the old RenderObject tree (which was
      // causing the old Activity Log items to visually "bleed through"
      // the Summary Cards after rotating).
      body: OrientationBuilder(
        builder: (context, orientation) {
          final screenWidth = MediaQuery.of(context).size.width;
          final isMobile = screenWidth < 600;

          // Orientation actually changed since last build -> force a
          // brand-new subtree via a fresh Key below.
          final orientationChanged = _lastOrientation != null &&
              _lastOrientation != orientation;
          _lastOrientation = orientation;

          return _buildScaffoldBody(
            isMobile: isMobile,
            // Key changes whenever orientation flips, forcing a clean
            // teardown/rebuild of everything under it.
            bodyKey: ValueKey('body_${orientation.name}'),
            forcedRebuild: orientationChanged,
          );
        },
      ),
      appBar: _buildAppBar(
        MediaQuery.of(context).size.width < 600,
      ),
    );
  }

  Widget _buildScaffoldBody({
    required bool isMobile,
    required Key bodyKey,
    bool forcedRebuild = false,
  }) {
    return Container(
      key: bodyKey,
      decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
      child: _errorMessage != null
          ? _buildErrorState()
          : RefreshIndicator(
        onRefresh: _refreshDashboard,
        color: AppColors.primary,
        backgroundColor: Colors.white,
        child: _isLoading
            ? _buildShimmerLoading(isMobile)
            : _buildContent(isMobile),
      ),
    );
  }

  Widget _buildShimmerLoading(bool isMobile) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(isMobile ? 10 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: isMobile ? 120 : 140,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(isMobile ? 14 : 18),
            ),
            child: ShimmerLoading(
              child: Container(
                padding: EdgeInsets.all(isMobile ? 16 : 24),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(isMobile ? 14 : 18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isMobile ? 2 : 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: isMobile ? 1.5 : 2.0,
            children: List.generate(
              isMobile ? 4 : 8,
                  (index) => Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                ),
                child: ShimmerLoading(
                  child: Container(
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: isMobile ? 200 : 250,
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
            ),
            child: ShimmerLoading(
              child: Container(
                padding: EdgeInsets.all(isMobile ? 12 : 18),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Container(
                  height: isMobile ? 150 : 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                  ),
                  child: ShimmerLoading(
                    child: Container(
                      padding: EdgeInsets.all(isMobile ? 14 : 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                      ),
                    ),
                  ),
                ),
              ),
              if (!isMobile) ...[
                const SizedBox(width: 14),
                Expanded(
                  flex: 3,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                    ),
                    child: ShimmerLoading(
                      child: Container(
                        padding: EdgeInsets.all(isMobile ? 14 : 16),
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(isMobile ? 12 : 16),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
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
            onPressed: () => _loadDashboardData(forceReload: true),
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

  PreferredSizeWidget _buildAppBar(bool isMobile) {
    return AppBar(
      elevation: 0,
      backgroundColor: AppColors.primary,
      title: Row(
        children: [
          // ✅ Menu Button - Opens Sidebar
          GestureDetector(
            onTap: _toggleSidebar, // ✅ Fixed: Now uses toggleSidebar
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.menu, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: _userLogo.isNotEmpty
                ? Image.network(
              _userLogo,
              width: 32,
              height: 32,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text('🌾', style: TextStyle(fontSize: 18)),
                  ),
                );
              },
            )
                : Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: Text('🌾', style: TextStyle(fontSize: 18)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isMobile ? 'Grain ERP' : 'Grain Suite ERP',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: isMobile ? 14 : 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              if (_groupName.isNotEmpty)
                Text(
                  _groupName,
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: isMobile ? 8 : 10,
                    fontWeight: FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
          const Spacer(),
          if (_isRefreshing)
            const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 6),
          child: PopupMenuButton<String>(
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            offset: const Offset(0, 45),
            onSelected: (value) {
              if (value == 'logout') _showLogoutDialog();
            },
            itemBuilder: (context) {
              return <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  enabled: false,
                  child: Row(
                    children: [
                      Icon(Icons.person, color: AppColors.primary, size: 16),
                      SizedBox(width: 8),
                      Text('User Info'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem<String>(
                  enabled: false,
                  child: Row(
                    children: [
                      const Icon(Icons.business, color: AppColors.textGrey, size: 14),
                      const SizedBox(width: 8),
                      Text(
                        _groupName.isNotEmpty ? _groupName : 'No Group',
                        style: GoogleFonts.inter(fontSize: 12, color: AppColors.textDark),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Colors.red, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Logout',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ];
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.person_outline, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    _userName.length > 8 ? '${_userName.substring(0, 8)}...' : _userName,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: isMobile ? 10 : 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: Colors.white, size: 16),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(bool isMobile) {
    return SingleChildScrollView(
      // ✅ FIX: key tied to isMobile so switching orientation (which
      // flips isMobile at the 600px breakpoint) forces this whole
      // scroll view + its children to be rebuilt from scratch rather
      // than patched — this is what stops old ActivityLogCard rows
      // from visually bleeding through the SummaryCard grid.
      key: ValueKey('content_$isMobile'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(isMobile ? 10 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WelcomeHeader(
            refreshCount: _refreshCount,
            isMobile: isMobile,
            isRefreshing: _isRefreshing,
            userName: _userName,
            groupName: _groupName,
            userRole: _userRole,
            startDate: _startDate,
            endDate: _endDate,
            onStartDateTap: _selectStartDate,
            onEndDateTap: _selectEndDate,
          ),
          const SizedBox(height: 12),

          if (_summary != null) _buildSummaryGrid(isMobile),
          const SizedBox(height: 12),

          if (_summary != null && _summary!.lastUpdated.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.access_time, size: 12, color: Colors.grey[500]),
                  const SizedBox(width: 4),
                  Text(
                    'Updated: ${_summary!.lastUpdated}',
                    style: GoogleFonts.inter(fontSize: 10, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          PaymentPlansCard(
            plans: _paymentPlans,
            isMobile: isMobile,
            onRefresh: _refreshDashboard,
          ),
          const SizedBox(height: 12),

          _buildBottomSection(isMobile),
        ],
      ),
    );
  }

  Widget _buildSummaryGrid(bool isMobile) {
    final data = _summary!;
    final crossAxisCount = isMobile ? 2 : 4;

    final cards = [
      SummaryCard(
        title: 'Total Sales',
        value: data.totalSales,
        icon: FontAwesomeIcons.chartLine,
        color: AppColors.secondary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Outstanding',
        value: data.outstandingReceivables,
        icon: FontAwesomeIcons.handHoldingUsd,
        color: AppColors.secondary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Cash Outflow',
        value: data.cashOutflow,
        icon: FontAwesomeIcons.arrowTrendDown,
        color: AppColors.primary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Cash Inflow',
        value: data.cashInflow,
        icon: FontAwesomeIcons.arrowTrendUp,
        color: AppColors.primary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Purchases',
        value: data.purchases,
        icon: FontAwesomeIcons.cartShopping,
        color: AppColors.secondary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Inventory',
        value: data.inventory,
        icon: FontAwesomeIcons.boxesStacked,
        color: AppColors.primary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Stock Qty',
        value: data.stockQty,
        icon: FontAwesomeIcons.cubes,
        color: AppColors.secondary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Expenses',
        value: data.expenses,
        icon: FontAwesomeIcons.moneyBillWave,
        color: AppColors.primary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Payables',
        value: data.payables,
        icon: FontAwesomeIcons.fileInvoiceDollar,
        color: AppColors.secondary,
        isMobile: isMobile,
      ),
      SummaryCard(
        title: 'Customers',
        value: data.customers.toString(),
        icon: FontAwesomeIcons.users,
        color: AppColors.primary,
        isMobile: isMobile,
      ),
    ];

    return GridView.count(
      // ✅ FIX: key tied to isMobile forces the grid to fully rebuild
      // on orientation change instead of trying to reuse old tiles.
      key: ValueKey('summary_grid_$isMobile'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      // ✅ UPDATED: increased ratio (shorter cells) to match the
      // summary_card.dart content, which is now compact and no longer
      // stretches — this removes the leftover empty space below the
      // amount.
      childAspectRatio: isMobile ? 1.9 : 2.3,
      children: cards,
    );
  }

  Widget _buildBottomSection(bool isMobile) {
    if (isMobile) {
      return Column(
        key: const ValueKey('bottom_section_mobile'),
        children: [
          CreditExposureCard(
            isMobile: true,
            exposures: _creditExposures,
          ),
          const SizedBox(height: 10),
          BankCashCard(
            isMobile: true,
            accounts: _bankAccounts,
          ),
          const SizedBox(height: 10),
          ActivityLogCard(
            isMobile: true,
            logs: _activityLogs,
          ),
        ],
      );
    }
    return Row(
      key: const ValueKey('bottom_section_desktop'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Column(
            children: [
              CreditExposureCard(
                isMobile: false,
                exposures: _creditExposures,
              ),
              const SizedBox(height: 14),
              BankCashCard(
                isMobile: false,
                accounts: _bankAccounts,
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 3,
          child: ActivityLogCard(
            isMobile: false,
            logs: _activityLogs,
          ),
        ),
      ],
    );
  }
}