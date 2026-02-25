import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import 'act_screen.dart';

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _nameController = TextEditingController();

  int _step = 0;
  bool _isLoading = false;
  String _statusMessage = '';
  bool _isError = false;

  static const String _systemApi = 'https://funds-5bhq.onrender.com/api';
  static const String _externalApi = 'https://meapp.emxluz.xyz';

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _showStatus(String msg, {bool isError = false}) {
    setState(() {
      _statusMessage = msg;
      _isError = isError;
    });
  }

  String _formatBalance(double amount) {
    return 'Ksh ${amount.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }

  double _calculateCost(double amt) {
    if (amt <= 100) return 0;
    if (amt <= 500) return 7;
    if (amt <= 1000) return 13;
    if (amt <= 5000) return 25;
    if (amt <= 10000) return 55;
    if (amt <= 20000) return 75;
    return 108;
  }

  String _getYearLetter() {
    final year = DateTime.now().year;
    final offset = year - 2026;
    return String.fromCharCode(85 + offset);
  }

  String _getMonthThirdLetter() {
    const thirdLetters = 'ABCDEFGHIJKL';
    return thirdLetters[DateTime.now().month - 1];
  }

  String _getDayCode() {
    final day = DateTime.now().day;
    if (day <= 9) return day.toString();
    return String.fromCharCode(65 + (day - 10));
  }

  String _formatNumericDate() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${(now.month).toString().padLeft(2, '0')}/${now.year}';
  }

  String _formatTime12Hour() {
    return DateTime.now().toLocal().toString().split(' ')[1].substring(0, 5) +
        (DateTime.now().hour >= 12 ? ' PM' : ' AM');
  }

  Future<void> _lookupName() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      _showStatus('Enter phone number', isError: true);
      return;
    }

    _showStatus('Looking up name...');
    try {
      final res = await http.get(Uri.parse('$_externalApi/lookup/$phone'));
      final data = jsonDecode(res.body);
      if (data['found'] == true && data['name'] != null) {
        _nameController.text = data['name'];
      }
    } catch (e) {}
    setState(() => _step = 1);
  }

  void _checkAmount() {
    final amt = double.tryParse(_amountController.text) ?? 0;
    final user = Provider.of<UserProvider>(context, listen: false);
    final cost = _calculateCost(amt);
    final required = amt + cost;

    if (amt <= 0) {
      _showStatus('Enter a valid amount', isError: true);
      return;
    }

    if (required > user.balance) {
      _showStatus(
        'Available airtime: ${_formatBalance(user.balance)}\nNeed more airtime: ${_formatBalance(required)}',
        isError: true,
      );
      return;
    }

    setState(() => _step = 2);
  }

  void _confirmName() {
    if (_nameController.text.trim().isEmpty) {
      _showStatus('Please enter full name', isError: true);
      return;
    }
    setState(() => _step = 3);
  }

  Future<void> _sendMoney() async {
    final phone = _phoneController.text.trim();
    final amt = double.tryParse(_amountController.text) ?? 0;
    final name = _nameController.text.trim();
    final user = Provider.of<UserProvider>(context, listen: false);
    final cost = _calculateCost(amt);

    setState(() => _isLoading = true);

    try {
      final res = await http.post(
        Uri.parse('$_systemApi/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fromPhone': user.phone,
          'toPhone': phone,
          'amount': amt,
        }),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode != 200)
        throw Exception(data['error'] ?? 'Transaction failed');

      // Update balance
      user.updateBalance(double.parse(data['balance'].toString()));

      // Generate token
      final token =
          '${_getYearLetter()}${_getMonthThirdLetter()}${_getDayCode()}K${DateTime.now().millisecondsSinceEpoch.toString().substring(6).toUpperCase()}';
      final dateStr = _formatNumericDate();
      final timeStr = _formatTime12Hour();

      final message =
          '$token Confirmed. Ksh${amt.toStringAsFixed(2)} sent to $name $phone on $dateStr at $timeStr. New M-PESA balance is Ksh${user.balance.toStringAsFixed(2)}.Transaction Cost,Ksh${cost.toStringAsFixed(2)}.';

      _showStatus(message);

      // Send notification
      http
          .post(
            Uri.parse('$_externalApi/send'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'phone': phone,
              'name': name,
              'amount': amt,
              'message': message,
              'token': token,
              'cost': cost,
            }),
          )
          .then((_) {}, onError: (e) {});

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted)
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const ActScreen()),
          );
      });
    } catch (e) {
      _showStatus(e.toString(), isError: true);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Send Money'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step indicator
              _buildStep('Enter phone no.', _step >= 0),
              _buildStep('Enter Amount', _step >= 1),
              _buildStep('Enter Full Name', _step >= 2),
              _buildStep('Finalize Transaction', _step >= 3),

              const SizedBox(height: 24),

              // Status message
              if (_statusMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: _isError
                        ? const Color(0xFF2A0000)
                        : const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      color: _isError ? const Color(0xFFFF6B6B) : Colors.white,
                      fontSize: 15,
                    ),
                  ),
                ),

              // Phone input
              if (_step >= 0) ...[
                const Text(
                  'Enter phone no.',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: ''),
                ),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _lookupName, child: const Text('OK')),
              ],

              // Amount input
              if (_step >= 1) ...[
                const SizedBox(height: 24),
                const Text(
                  'Enter Amount',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'Ksh'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _checkAmount,
                  child: const Text('OK'),
                ),
              ],

              // Name input
              if (_step >= 2) ...[
                const SizedBox(height: 24),
                const Text(
                  'Enter Full Name',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Confirm Name (Edit if incorrect)',
                  style: TextStyle(color: AppTheme.warningColor, fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(hintText: 'Full name'),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _confirmName,
                  child: const Text('OK'),
                ),
              ],

              // Confirm button
              if (_step >= 3) ...[
                const SizedBox(height: 24),
                const Text(
                  'Finalize Transaction',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _isLoading ? null : _sendMoney,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirm & Send'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep(String title, bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? AppTheme.mpesaGreen : AppTheme.textSecondary,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: isActive ? Colors.white : AppTheme.textSecondary,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
