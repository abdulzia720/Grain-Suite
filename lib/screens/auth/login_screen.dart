// lib/screens/auth/login_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_colors.dart';
import '../../services/api_service.dart';
import '../dashboard/dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _rememberMe = false;
  String _errorMessage = '';

  // ✅ Smooth Animations
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  // ✅ Loading Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _dotController;
  late Animation<double> _dotAnimation1;
  late Animation<double> _dotAnimation2;
  late Animation<double> _dotAnimation3;

  // ✅ API URLs
  final List<String> _apiUrls = [
    'https://alliedtajar.com/grain_suite/grain_suite/routes/login.php',
    'https://alliedtajar.com/grain_suite/api/login.php',
    'https://alliedtajar.com/grain_suite/routes/login.php',
  ];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadSavedCredentials();

    // ✅ Smooth focus listeners
    _usernameFocus.addListener(() {
      if (_usernameFocus.hasFocus) {
        _slideToField();
      }
    });
    _passwordFocus.addListener(() {
      if (_passwordFocus.hasFocus) {
        _slideToField();
      }
    });
  }

  void _slideToField() {
    // Smooth scroll when field gets focus
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        // Smooth scroll logic if needed
      }
    });
  }

  Future<void> _loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUsername = prefs.getString('saved_username');
      final savedPassword = prefs.getString('saved_password');
      final remember = prefs.getBool('remember_me') ?? false;

      if (remember && savedUsername != null && savedPassword != null) {
        setState(() {
          _usernameController.text = savedUsername;
          _passwordController.text = savedPassword;
          _rememberMe = true;
        });
      }
    } catch (e) {
      print('❌ Error loading saved credentials: $e');
    }
  }

  void _initAnimations() {
    // ✅ Fade Animation
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    // ✅ Slide Animation
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    // ✅ Scale Animation
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeOutBack,
    ));

    // ✅ Pulse Animation
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.12,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // ✅ Dot animations
    _dotController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _dotAnimation1 = Tween<double>(
      begin: 0.2,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _dotController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeInOut),
    ));
    _dotAnimation2 = Tween<double>(
      begin: 0.2,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _dotController,
      curve: const Interval(0.2, 0.7, curve: Curves.easeInOut),
    ));
    _dotAnimation3 = Tween<double>(
      begin: 0.2,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _dotController,
      curve: const Interval(0.4, 0.9, curve: Curves.easeInOut),
    ));

    // ✅ Start animations
    Future.delayed(const Duration(milliseconds: 200), () {
      _fadeController.forward();
      _slideController.forward();
      _scaleController.forward();
    });
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _fadeController.dispose();
    _slideController.dispose();
    _scaleController.dispose();
    _pulseController.dispose();
    _dotController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_usernameController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackBar('Please enter username and password', Colors.orange);
      return;
    }

    // ✅ Smooth loading transition
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    _pulseController.repeat();
    _dotController.repeat();

    bool loginSuccess = false;

    try {
      loginSuccess = await _tryLoginWithJson();
      if (loginSuccess) {
        _stopLoading();
        return;
      }
    } catch (e) {}

    if (!loginSuccess) {
      try {
        loginSuccess = await _tryLoginWithFormUrlEncoded();
        if (loginSuccess) {
          _stopLoading();
          return;
        }
      } catch (e) {}
    }

    if (!loginSuccess) {
      try {
        loginSuccess = await _tryLoginWithAlternativeParams();
        if (loginSuccess) {
          _stopLoading();
          return;
        }
      } catch (e) {}
    }

    _stopLoading();
    setState(() {
      _isLoading = false;
      _errorMessage = 'Login failed. Please check your credentials and connection.';
    });
    _showSnackBar('Login failed. Please try again.', Colors.red);
  }

  void _stopLoading() {
    _pulseController.stop();
    _dotController.stop();
    setState(() {
      _isLoading = false;
    });
  }

  Future<bool> _tryLoginWithJson() async {
    final Map<String, dynamic> requestData = {
      'username': _usernameController.text.trim(),
      'password': _passwordController.text.trim(),
      'device': 'Flutter App',
      'sim_name': 'Unknown',
    };

    for (String url in _apiUrls) {
      try {
        final response = await http.post(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(requestData),
        ).timeout(const Duration(seconds: 20));

        if (response.statusCode == 200) {
          final Map<String, dynamic> responseData = json.decode(response.body);
          if (responseData['status'] == true) {
            return await _handleLoginSuccess(responseData);
          }
        }
      } catch (e) {
        continue;
      }
    }
    return false;
  }

  Future<bool> _tryLoginWithFormUrlEncoded() async {
    final Map<String, String> requestData = {
      'username': _usernameController.text.trim(),
      'password': _passwordController.text.trim(),
      'device': 'android',
    };

    for (String url in _apiUrls) {
      try {
        final response = await http.post(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/x-www-form-urlencoded',
            'Accept': 'application/json',
          },
          body: requestData,
        ).timeout(const Duration(seconds: 20));

        if (response.statusCode == 200) {
          final Map<String, dynamic> responseData = json.decode(response.body);
          if (responseData['status'] == true) {
            return await _handleLoginSuccess(responseData);
          }
        }
      } catch (e) {
        continue;
      }
    }
    return false;
  }

  Future<bool> _tryLoginWithAlternativeParams() async {
    final Map<String, dynamic> requestData = {
      'username': _usernameController.text.trim(),
      'password': _passwordController.text.trim(),
    };

    for (String url in _apiUrls) {
      try {
        final response = await http.post(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(requestData),
        ).timeout(const Duration(seconds: 20));

        if (response.statusCode == 200) {
          final Map<String, dynamic> responseData = json.decode(response.body);
          if (responseData['status'] == true) {
            return await _handleLoginSuccess(responseData);
          }
        }
      } catch (e) {
        continue;
      }
    }
    return false;
  }

  Future<bool> _handleLoginSuccess(Map<String, dynamic> responseData) async {
    try {
      final userData = responseData['user_data'];
      final token = responseData['token'];
      final loginKey = responseData['login_key'] ?? '';
      final mh = responseData['group_id']?.toString() ?? '';

      await ApiService().setCredentials(
        loginKey,
        mh,
        token ?? '',
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(userData));
      await prefs.setString('login_key', loginKey);
      await prefs.setString('mh', mh);
      await prefs.setString('token', token ?? '');
      await prefs.setString('user_name', userData['full_name'] ?? 'User');
      await prefs.setString('group_name', userData['group_name'] ?? '');
      await prefs.setString('user_role', userData['user_type'] ?? 'User');
      await prefs.setString('user_city', userData['city'] ?? '');
      await prefs.setString('user_mobile', userData['user_mobile'] ?? '');

      await prefs.setBool('remember_me', _rememberMe);
      if (_rememberMe) {
        await prefs.setString('saved_username', _usernameController.text.trim());
        await prefs.setString('saved_password', _passwordController.text.trim());
      } else {
        await prefs.remove('saved_username');
        await prefs.remove('saved_password');
      }

      // ✅ Smooth navigation with fade
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
            const DashboardScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              const begin = Offset(0.0, 0.3);
              const end = Offset.zero;
              const curve = Curves.easeOutCubic;
              var tween = Tween(begin: begin, end: end)
                  .chain(CurveTween(curve: curve));
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: animation.drive(tween),
                  child: child,
                ),
              );
            },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _clearSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('saved_username');
    await prefs.remove('saved_password');
    await prefs.remove('remember_me');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primary,
              AppColors.primaryDark,
              AppColors.secondaryDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // ✅ Main Content with Smooth Animations
              Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.all(isMobile ? 20 : 40),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: isMobile ? 420 : 480,
                          ),
                          padding: EdgeInsets.all(isMobile ? 24 : 36),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.98),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                spreadRadius: 0,
                                blurRadius: 40,
                                offset: const Offset(0, 15),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeader(isMobile),
                              const SizedBox(height: 32),
                              if (_errorMessage.isNotEmpty)
                                _buildErrorMessage(),
                              _buildUsernameField(isMobile),
                              const SizedBox(height: 16),
                              _buildPasswordField(isMobile),
                              const SizedBox(height: 12),
                              _buildOptions(),
                              const SizedBox(height: 28),
                              _buildLoginButton(isMobile),
                              const SizedBox(height: 16),
                              _buildFooter(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // ✅ Smooth Loading Overlay
              if (_isLoading)
                Container(
                  color: Colors.black.withOpacity(0.3),
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Transform.scale(
                          scale: _pulseAnimation.value,
                          child: Container(
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 30,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TweenAnimationBuilder(
                                  duration: const Duration(seconds: 2),
                                  tween: Tween<double>(begin: 0, end: 1),
                                  builder: (context, value, child) {
                                    return Transform.rotate(
                                      angle: value * 6.2832,
                                      child: Container(
                                        width: 70,
                                        height: 70,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                          BorderRadius.circular(16),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.1),
                                              blurRadius: 10,
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                          BorderRadius.circular(16),
                                          child: Image.asset(
                                            'assets/icon/app_icon1.png',
                                            width: 70,
                                            height: 70,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error,
                                                stackTrace) {
                                              return const Center(
                                                child: Text(
                                                  '🌾',
                                                  style: TextStyle(
                                                      fontSize: 36),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Logging in',
                                  style: GoogleFonts.inter(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    _buildDot(_dotAnimation1),
                                    const SizedBox(width: 6),
                                    _buildDot(_dotAnimation2),
                                    const SizedBox(width: 6),
                                    _buildDot(_dotAnimation3),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDot(Animation<double> animation) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(animation.value),
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool isMobile) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TweenAnimationBuilder(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutBack,
            tween: Tween<double>(begin: 0.5, end: 1.0),
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: isMobile ? 90 : 110,
                  height: isMobile ? 90 : 110,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.15),
                        spreadRadius: 0,
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'assets/icon/app_icon1.png',
                      width: isMobile ? 90 : 110,
                      height: isMobile ? 90 : 110,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Text(
                            '🌾',
                            style: TextStyle(fontSize: 50),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Grain Suite ERP',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 24 : 30,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Welcome back! Please login to continue',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 13 : 15,
              color: AppColors.textGrey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.red.withOpacity(0.2),
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red.shade700,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _errorMessage,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.red.shade700,
                ),
              ),
            ),
            GestureDetector(
              onTap: () {
                setState(() {
                  _errorMessage = '';
                });
              },
              child: Icon(
                Icons.close,
                color: Colors.red.shade700,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsernameField(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Username',
          style: GoogleFonts.inter(
            fontSize: isMobile ? 13 : 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.1),
            ),
          ),
          child: TextField(
            controller: _usernameController,
            focusNode: _usernameFocus,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 14 : 15,
            ),
            textInputAction: TextInputAction.next,
            onSubmitted: (_) {
              _passwordFocus.requestFocus();
            },
            decoration: InputDecoration(
              hintText: 'Enter your username',
              hintStyle: GoogleFonts.inter(
                color: AppColors.textLight,
                fontSize: isMobile ? 13 : 14,
              ),
              prefixIcon: Icon(
                Icons.person_outline,
                color: AppColors.primary,
                size: 20,
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: isMobile ? 14 : 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Password',
          style: GoogleFonts.inter(
            fontSize: isMobile ? 13 : 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.1),
            ),
          ),
          child: TextField(
            controller: _passwordController,
            focusNode: _passwordFocus,
            obscureText: _obscurePassword,
            style: GoogleFonts.inter(
              fontSize: isMobile ? 14 : 15,
            ),
            onSubmitted: (_) => _login(),
            decoration: InputDecoration(
              hintText: 'Enter your password',
              hintStyle: GoogleFonts.inter(
                color: AppColors.textLight,
                fontSize: isMobile ? 13 : 14,
              ),
              prefixIcon: Icon(
                Icons.lock_outline,
                color: AppColors.primary,
                size: 20,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textGrey,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: isMobile ? 14 : 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptions() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: Checkbox(
                value: _rememberMe,
                onChanged: (value) {
                  setState(() {
                    _rememberMe = value ?? false;
                    if (!_rememberMe) {
                      _clearSavedCredentials();
                    }
                  });
                },
                activeColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Remember me',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textGrey,
              ),
            ),
          ],
        ),
        const SizedBox(),
      ],
    );
  }

  Widget _buildLoginButton(bool isMobile) {
    return SizedBox(
      width: double.infinity,
      height: isMobile ? 56 : 60,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _login,
        style: ElevatedButton.styleFrom(
          backgroundColor: _isLoading
              ? AppColors.primary.withOpacity(0.8)
              : AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: _isLoading ? 0 : 2,
        ),
        child: _isLoading
            ? Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Logging in...',
              style: GoogleFonts.inter(
                fontSize: isMobile ? 15 : 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        )
            : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Login',
              style: GoogleFonts.inter(
                fontSize: isMobile ? 16 : 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              Icons.arrow_forward_rounded,
              size: isMobile ? 20 : 24,
              color: Colors.white,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account?",
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textGrey,
          ),
        ),
        TextButton(
          onPressed: () {
            _showSnackBar('Contact admin to create account', AppColors.primary);
          },
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            ' Sign Up',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}