import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import 'menu_screen.dart';
import 'act_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passController = TextEditingController();
  final _nameController = TextEditingController();

  bool _isLogin = true;
  bool _isLoading = false;
  String _statusMessage = '';
  Color _statusColor = AppTheme.textSecondary;

  static const String _apiUrl = 'https://funds-mauve.vercel.app/api';

  @override
  void dispose() {
    _phoneController.dispose();
    _passController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _setStatus(String msg, {Color? color}) {
    setState(() {
      _statusMessage = msg;
      _statusColor = color ?? AppTheme.textSecondary;
    });
  }

  Future<void> _login() async {
    final phone = _phoneController.text.trim();
    final pass = _passController.text.trim();

    if (phone.isEmpty || pass.isEmpty) {
      _setStatus('Please enter phone and PIN', color: AppTheme.errorColor);
      return;
    }

    setState(() => _isLoading = true);
    _setStatus('Logging in...');

    try {
      final res = await http.post(
        Uri.parse('$_apiUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone, 'password': pass}),
      );

      final data = jsonDecode(res.body);

      if (data['success'] == true) {
        _setStatus('Login Successful!', color: AppTheme.primaryColor);
        if (mounted) {
          await Provider.of<UserProvider>(
            context,
            listen: false,
          ).login(data['user']);
          _showChoiceDialog();
        }
      } else {
        _setStatus(
          data['error'] ?? 'Login Failed: Incorrect details',
          color: AppTheme.errorColor,
        );
      }
    } catch (e) {
      _setStatus('Connection Error. Try again.', color: AppTheme.errorColor);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _register() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final pass = _passController.text.trim();

    if (name.isEmpty || phone.isEmpty || pass.isEmpty) {
      _setStatus('Fill all fields to register', color: AppTheme.errorColor);
      return;
    }

    setState(() => _isLoading = true);
    _setStatus('Creating Account...');

    try {
      final res = await http.post(
        Uri.parse('$_apiUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name, 'phone': phone, 'password': pass}),
      );

      final data = jsonDecode(res.body);

      if (data['message'] != null || data['success'] == true) {
        _setStatus('Success! Account Created.', color: AppTheme.primaryColor);
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _isLogin = true);
        });
      } else {
        _setStatus(
          data['error'] ?? 'Registration Failed',
          color: AppTheme.errorColor,
        );
      }
    } catch (e) {
      _setStatus(
        'Network error during registration',
        color: AppTheme.errorColor,
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }

  void _showChoiceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Success!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'How would you like to continue?',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const MenuScreen()),
                );
              },
              child: const Text('Continue with App'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const ActScreen()),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.textPrimary,
                side: const BorderSide(color: AppTheme.textSecondary),
              ),
              child: const Text('Continue with SIM Toolkit'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Offer! Funding fee reduced to 4%.\nFund 1000/= and get 500/= bonus instantly!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              // Logo
              Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.mpesaGreen,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'M',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Title
              Text(
                _isLogin ? 'M-Ledger Login' : 'Create Account',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Use your Safaricom number for easy funding.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Status
              if (_statusMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: _statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      color: _statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              // Name field (registration only)
              if (!_isLogin) ...[
                TextField(
                  controller: _nameController,
                  style: const TextStyle(color: AppTheme.primaryColor),
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    labelStyle: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Phone field
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: AppTheme.primaryColor),
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  labelStyle: TextStyle(color: AppTheme.textSecondary),
                  hintText: '07xx xxx xxx',
                  hintStyle: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(height: 16),

              // Password field
              TextField(
                controller: _passController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                style: const TextStyle(color: AppTheme.primaryColor),
                decoration: const InputDecoration(
                  labelText: 'PIN/Password',
                  labelStyle: TextStyle(color: AppTheme.textSecondary),
                  hintText: '****',
                  hintStyle: TextStyle(color: AppTheme.textSecondary),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 24),

              // Submit button
              ElevatedButton(
                onPressed: _isLoading ? null : (_isLogin ? _login : _register),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isLogin ? 'Login' : 'Register Now'),
              ),
              const SizedBox(height: 16),

              // Toggle login/register
              TextButton(
                onPressed: () {
                  setState(() {
                    _isLogin = !_isLogin;
                    _statusMessage = '';
                  });
                },
                child: Text(
                  _isLogin
                      ? "Don't have an account? Register"
                      : 'Back to Login',
                ),
              ),

              // Forgot PIN
              if (_isLogin)
                TextButton(
                  onPressed: () {
                    // TODO: Implement forgot PIN
                  },
                  child: const Text(
                    'Forgot PIN / Change Password?',
                    style: TextStyle(color: AppTheme.warningColor),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
