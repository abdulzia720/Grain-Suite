// lib/services/api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String BASE_URL = 'https://alliedtajar.com/grain_suite/grain_suite/routes';

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _loginKey;
  String? _mh;
  String? _token;
  String? _userId; // ✅ NEW: kept as a stable fallback identifier
  Map<String, dynamic>? _userData;

  String? get loginKey => _loginKey;
  String? get mh => _mh;
  String? get token => _token;
  String? get userId => _userId;
  Map<String, dynamic>? get userData => _userData;

  Future<void> setCredentials(String loginKey, String mh, String token, {String? userId}) async {
    _loginKey = loginKey;
    _mh = mh;
    _token = token;
    if (userId != null && userId.isNotEmpty) {
      _userId = userId;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('login_key', loginKey);
    await prefs.setString('mh', mh);
    await prefs.setString('token', token);
    if (_userId != null) {
      await prefs.setString('user_id', _userId!);
    }
  }

  Future<void> loadCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _loginKey = prefs.getString('login_key');
      _mh = prefs.getString('mh');
      _token = prefs.getString('token');
      _userId = prefs.getString('user_id'); // ✅ NEW
      final userDataStr = prefs.getString('user_data');
      if (userDataStr != null && userDataStr.isNotEmpty) {
        _userData = jsonDecode(userDataStr) as Map<String, dynamic>;
        // ✅ Fallback: if user_id wasn't saved separately yet (older sessions),
        // pull it out of the cached user_data instead.
        if ((_userId == null || _userId!.isEmpty) && _userData?['user_id'] != null) {
          _userId = _userData!['user_id'].toString();
        }
      }
    } catch (e) {
      print('❌ Error loading credentials: $e');
    }
  }

  // ✅ Login
  Future<Map<String, dynamic>> login(String username, String password,
      {String device = 'Flutter App', String simName = 'Unknown'}) async {
    try {
      final response = await http.post(
        Uri.parse('$BASE_URL/login.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
          'device': device,
          'sim_name': simName,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == true) {
          final userData = data['user_data'] ?? {};
          final userId = userData['user_id']?.toString() ?? '';

          await setCredentials(
            data['login_key'] ?? '',
            data['group_id']?.toString() ?? '',
            data['token'] ?? '',
            userId: userId, // ✅ NEW: save user_id right at login time
          );

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_data', jsonEncode(userData));
          _userData = userData;
        }
        return data;
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Dashboard Summary
  Future<Map<String, dynamic>> getDashboardSummary({
    String? sDate,
    String? eDate,
  }) async {
    try {
      if (_loginKey == null || _mh == null) {
        return {'status': false, 'message': 'Not logged in'};
      }
      final response = await http.post(
        Uri.parse('$BASE_URL/dashboard.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'login_key': _loginKey,
          'mh': _mh,
          's_date': sDate ?? '2026-01-01',
          'e_date': eDate ?? '2026-06-30',
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Payment Plans
  Future<Map<String, dynamic>> getPaymentPlans() async {
    try {
      if (_loginKey == null || _mh == null) {
        return {'status': false, 'message': 'Not logged in'};
      }
      final response = await http.post(
        Uri.parse('$BASE_URL/payment_plans.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'login_key': _loginKey,
          'mh': _mh,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Bank & Cash
  Future<Map<String, dynamic>> getBankCash() async {
    try {
      if (_loginKey == null || _mh == null) {
        return {'status': false, 'message': 'Not logged in'};
      }
      final response = await http.post(
        Uri.parse('$BASE_URL/bank_cash.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'login_key': _loginKey,
          'mh': _mh,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Credit Exposure
  Future<Map<String, dynamic>> getCreditExposure() async {
    try {
      if (_loginKey == null || _mh == null) {
        return {'status': false, 'message': 'Not logged in'};
      }
      final response = await http.post(
        Uri.parse('$BASE_URL/credit_exposure.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'login_key': _loginKey,
          'mh': _mh,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Activity Log
  Future<Map<String, dynamic>> getActivityLog({int limit = 20}) async {
    try {
      if (_loginKey == null || _mh == null) {
        return {'status': false, 'message': 'Not logged in'};
      }
      final response = await http.post(
        Uri.parse('$BASE_URL/activity_log.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'login_key': _loginKey,
          'mh': _mh,
          'limit': limit,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Fetch All Dashboard Data
  Future<Map<String, dynamic>> fetchAllDashboardData() async {
    try {
      final results = await Future.wait([
        getDashboardSummary(),
        getBankCash(),
        getPaymentPlans(),
        getActivityLog(),
        getCreditExposure(),
      ]);

      return {
        'summary': results[0],
        'bankCash': results[1],
        'paymentPlans': results[2],
        'activityLogs': results[3],
        'creditExposure': results[4],
        'status': true,
      };
    } catch (e) {
      return {'status': false, 'message': 'Error: $e'};
    }
  }

  Future<void> logout() async {
    _loginKey = null;
    _mh = null;
    _token = null;
    _userId = null;
    _userData = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('login_key');
    await prefs.remove('mh');
    await prefs.remove('token');
    await prefs.remove('user_id');
    await prefs.remove('user_data');
    await prefs.remove('saved_username');
    await prefs.remove('saved_password');
    await prefs.remove('remember_me');
    await prefs.remove('username');
    await prefs.remove('password');
  }

  // ✅ Profit & Loss Report
  Future<Map<String, dynamic>> getProfitLossReport({
    required String sDate,
    required String eDate,
  }) async {
    try {
      if (_loginKey == null || _mh == null) {
        await loadCredentials();
        if (_loginKey == null || _mh == null) {
          return {'status': false, 'message': 'Not logged in'};
        }
      }

      final response = await http.post(
        Uri.parse('$BASE_URL/profit_loss.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': _loginKey,
          'mh': _mh,
          'user_id': _userId, // ✅ NEW: fallback auth if login_key rotated elsewhere
          's_date': sDate,
          'e_date': eDate,
        }),
      ).timeout(const Duration(seconds: 30));

      print('📡 Profit & Loss Status: ${response.statusCode}');
      print('📡 Profit & Loss Response: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      print('❌ Profit & Loss Error: $e');
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ==========================================================
  // ✅ STOCK VALUATION REPORT — 4 endpoints
  // ==========================================================

  // ✅ Warehouses dropdown
  Future<Map<String, dynamic>> getWarehouses() async {
    try {
      if (_loginKey == null || _mh == null) {
        await loadCredentials();
        if (_loginKey == null || _mh == null) {
          return {'status': false, 'message': 'Not logged in'};
        }
      }

      final response = await http.post(
        Uri.parse('$BASE_URL/get_warehouses.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': _loginKey,
          'mh': _mh,
          'user_id': _userId,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Companies dropdown
  Future<Map<String, dynamic>> getCompanies({
    int stationId = 0,
    int isSubGroup = 0,
  }) async {
    try {
      if (_loginKey == null || _mh == null) {
        await loadCredentials();
        if (_loginKey == null || _mh == null) {
          return {'status': false, 'message': 'Not logged in'};
        }
      }

      final response = await http.post(
        Uri.parse('$BASE_URL/get_companies.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': _loginKey,
          'mh': _mh,
          'user_id': _userId,
          'station_id': stationId,
          'is_sub_group': isSubGroup,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Categories dropdown — depends on selected company
  Future<Map<String, dynamic>> getCategories({int companyId = 0}) async {
    try {
      if (_loginKey == null || _mh == null) {
        await loadCredentials();
        if (_loginKey == null || _mh == null) {
          return {'status': false, 'message': 'Not logged in'};
        }
      }

      final response = await http.post(
        Uri.parse('$BASE_URL/get_categories.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': _loginKey,
          'mh': _mh,
          'user_id': _userId,
          'company_id': companyId,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }

  // ✅ Main Stock Valuation data
  Future<Map<String, dynamic>> getStockValuation({
    int wId = 0,
    int companyId = 0,
    int categoryId = 0,
    int zeroProduct = 1,
  }) async {
    try {
      if (_loginKey == null || _mh == null) {
        await loadCredentials();
        if (_loginKey == null || _mh == null) {
          return {'status': false, 'message': 'Not logged in'};
        }
      }

      final response = await http.post(
        Uri.parse('$BASE_URL/stock_valuation.php'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'token': _loginKey,
          'mh': _mh,
          'user_id': _userId,
          'w_id': wId,
          'company_id': companyId,
          'category_id': categoryId,
          'zero_product': zeroProduct,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return {'status': false, 'message': 'Server error: ${response.statusCode}'};
    } catch (e) {
      return {'status': false, 'message': 'Network error: $e'};
    }
  }
}