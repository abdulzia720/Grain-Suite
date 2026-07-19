import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'sidebar.dart';
import '../dashboard/dashboard_screen.dart';
import '../../config/app_colors.dart';

// ✅ SidebarWrapper takes NO required params — it loads the logged-in
// user's name/role/group/logo/mobile itself from SharedPreferences
// ('user_data', saved at login) and wires everything into the Sidebar.
// This is what main.dart's routes call as `const SidebarWrapper()`.
class SidebarWrapper extends StatefulWidget {
  const SidebarWrapper({super.key});

  @override
  State<SidebarWrapper> createState() => _SidebarWrapperState();
}

class _SidebarWrapperState extends State<SidebarWrapper> {
  String _userName = 'User';
  String _userRole = 'User';
  String _groupName = '';
  String _userLogo = '';
  String _userMobile = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userDataStr = prefs.getString('user_data');
      if (userDataStr != null) {
        final Map<String, dynamic> userData = jsonDecode(userDataStr);
        setState(() {
          _userName = userData['full_name'] ?? 'User';
          _userRole = userData['user_type'] ?? 'User';
          _groupName = userData['group_name'] ?? '';
          // ✅ Dynamic company logo — comes straight from the login
          // response / SharedPreferences, never hardcoded.
          _userLogo = userData['logo'] ?? '';
          _userMobile = userData['user_mobile'] ?? '';
        });
      }
    } catch (e) {
      print('❌ Error loading user data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => SidebarProvider(),
      child: Sidebar(
        userName: _userName,
        userRole: _userRole,
        groupName: _groupName,
        userLogo: _userLogo,
        userMobile: _userMobile,
        child: const DashboardScreen(),
      ),
    );
  }
}