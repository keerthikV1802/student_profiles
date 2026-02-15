import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:new_app/screens/authentication/signup_screen.dart';
import '../../services/auth_service.dart';
import '../student_home.dart';
import '../faculty_home.dart';
import '../admin_home.dart';
import '../principal_home.dart';
import '../payment_editor_home.dart';
import '../../widgets/skeleton_loader.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _auth = AuthService();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _errorMessage;
  bool _obscurePassword = true;
  bool _rememberMe = false;

  // Animated loader
  late AnimationController _loaderController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _loadRememberMe();

    _loaderController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _loaderController, curve: Curves.easeInOut),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _loaderController, curve: const Interval(0.0, 0.3, curve: Curves.easeIn)),
    );
    _loaderController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _loaderController.reverse();
      } else if (status == AnimationStatus.dismissed) {
        _loaderController.forward();
      }
    });
  }

  @override
  void dispose() {
    _loaderController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _rememberMe = prefs.getBool('remember_me') ?? false;
      if (_rememberMe) {
        _emailController.text = prefs.getString('saved_email') ?? '';
      }
    });
  }

  Future<void> _handleLogin() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    _loaderController.forward();

    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    try {
      final user = await _auth.login(email, password);
      if (user != null) {
        // 1. Fetch user data first to check role
        final snap = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get();

        final data = snap.data();
        
        // 2. Bypass check for admin, faculty, and principal
        bool isStaff = data != null && 
            (data['role'] == 'admin' || data['role'] == 'faculty' || data['role'] == 'principal' || data['role'] == 'paymenteditor');

        if (!user.emailVerified && !isStaff) {
          // Email not verified and NOT an admin/staff
          if (mounted) {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text("Email Verification Required"),
                content: const Text("Please verify your email address to log in."),
                actions: [
                  TextButton(
                    onPressed: () async {
                       final messenger = ScaffoldMessenger.of(context);
                       Navigator.pop(context);
                       try {
                         await user.sendEmailVerification();
                         messenger.showSnackBar(
                           const SnackBar(content: Text("Verification email sent! Check Spam folder.")),
                         );
                       } catch (e) {
                         messenger.showSnackBar(
                           SnackBar(content: Text("Failed to send email: $e")),
                         );
                       }
                    },
                    child: const Text("Resend Email"),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _auth.logout();
                    },
                    child: const Text("OK"),
                  ),
                ],
              ),
            );
          }
          if (mounted) {
            _loaderController.reset();
            setState(() => _loading = false);
          }
          return; 
        }

        // 3. Proceed with Login (Remember Me & Navigation)
         final prefs = await SharedPreferences.getInstance();
         if (_rememberMe) {
           await prefs.setBool('remember_me', true);
           await prefs.setString('saved_email', email);
         } else {
           await prefs.remove('remember_me');
           await prefs.remove('saved_email');
         }

        if (data != null) {
          if (!mounted) return;
          switch (data["role"]) {
            case "student":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
              );
              break;
            case "faculty":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const FacultyDashboardScreen()),
              );
              break;
            case "admin":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const AdminHome()),
              );
              break;
            case "principal":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const PrincipalHome()),
              );
              break;
            case "paymenteditor":
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const PaymentEditorHome()),
              );
              break;
            default:
              if (mounted) setState(() => _errorMessage = "Unknown role detected.");
          }
        } else {
          if (mounted) setState(() => _errorMessage = "User data not found in Firestore.");
        }
      }
    } catch (e) {
      debugPrint("Login error caught in screen: $e");
      String error = e.toString();
      if (error.contains("user-not-found")) error = "No user found for this email.";
      else if (error.contains("wrong-password")) error = "Incorrect password.";
      else if (error.contains("invalid-email")) error = "Invalid email format.";

      if (mounted) setState(() => _errorMessage = error);
    }

    if (mounted) {
      _loaderController.reset();
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/auth_background.png',
              fit: BoxFit.cover,
            ),
          ),
          // Dark Overlay (Simplified to avoid EGL errors)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.6),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Logo/Icon Section
                      Container(
                        height: 100,
                        width: 100,
                        margin: const EdgeInsets.only(bottom: 32),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 60,
                          color: Colors.white,
                        ),
                      ),

                      // Welcome Text
                      Text(
                        'Welcome Back',
                        style: GoogleFonts.outfit(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sign in to continue',
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.8),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 48),

                      // Email Field
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: "Email",
                          labelStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
                          prefixIcon: Icon(Icons.email_outlined, color: Colors.white.withOpacity(0.8)),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.white, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.1),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Password Field
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: "Password",
                          labelStyle: TextStyle(color: Colors.white.withOpacity(0.8)),
                          prefixIcon: Icon(Icons.lock_outline, color: Colors.white.withOpacity(0.8)),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: Colors.white.withOpacity(0.8),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(color: Colors.white, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.1),
                        ),
                      ),
                      
                      // Remember Me & Forgot Password
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Checkbox(
                                value: _rememberMe,
                                activeColor: Colors.white,
                                checkColor: Colors.blueAccent,
                                side: const BorderSide(color: Colors.white),
                                onChanged: (val) {
                                  setState(() {
                                    _rememberMe = val ?? false;
                                  });
                                },
                              ),
                              const Text("Remember Me", style: TextStyle(color: Colors.white)),
                            ],
                          ),
                          TextButton(
                            onPressed: () => _showForgotPasswordDialog(),
                            child: const Text("Forgot Password?", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Error Message
                      if (_errorMessage != null)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red[200]!),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red[700], size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage!,
                                  style: TextStyle(
                                    color: Colors.red[700],
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Login Button
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _loading ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            "Login",
                            style: GoogleFonts.outfit(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Signup Link
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Don't have an account? ",
                            style: TextStyle(color: Colors.white.withOpacity(0.8)),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SignupScreen()),
                            ),
                            child: const Text(
                              "Sign up",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // ============= ANIMATED LOGIN OVERLAY =============
          if (_loading)
            AnimatedBuilder(
              animation: _loaderController,
              builder: (context, child) {
                return Container(
                  color: Colors.black.withOpacity(0.7 * _fadeAnimation.value),
                  child: Opacity(
                    opacity: _fadeAnimation.value.clamp(0.0, 1.0),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Pulsing icon
                          Transform.scale(
                            scale: _pulseAnimation.value,
                            child: Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
                              ),
                              child: const Icon(
                                Icons.school_rounded,
                                size: 44,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Animated dots loader
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 3,
                              value: null,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            "Signing you in...",
                            style: GoogleFonts.outfit(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "Please wait a moment",
                            style: GoogleFonts.outfit(
                              fontSize: 14,
                              color: Colors.white.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  void _showForgotPasswordDialog() {
    final resetEmailController = TextEditingController(text: _emailController.text);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Reset Password"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter your email to receive a password reset link."),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailController,
              decoration: const InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (resetEmailController.text.isNotEmpty) {
                 try {
                   await FirebaseAuth.instance.sendPasswordResetEmail(email: resetEmailController.text.trim());
                   if (mounted) {
                     Navigator.pop(context);
                     ScaffoldMessenger.of(context).showSnackBar(
                       const SnackBar(content: Text("Password reset email sent!")),
                     );
                   }
                 } catch (e) {
                   ScaffoldMessenger.of(context).showSnackBar(
                       SnackBar(content: Text("Error: $e")),
                   );
                 }
              }
            },
            child: const Text("Send Link"),
          ),
        ],
      ),
    );
  }
}