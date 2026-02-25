import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import 'act_screen.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _phoneController = TextEditingController();
  final _accountController = TextEditingController();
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
    _accountController.dispose();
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
    return 'KSh ${amount.toStringAsFixed(2).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';
  }

  double _calculateFee(double amt) {
    if (amt < 50) return 0;
    if (amt <= 100) return 11;
    if (amt <= 500) return 28;
    if (amt <= 1000) return 28;
    if (amt <= 1500) return 30;
    if (amt <= 3500) return 30;
    if (amt <= 5000) return 69;
    if (amt <= 7500) return 87;
    if (amt <= 10000) return 115;
    if (amt <= 15000) return 167;
    if (amt <= 20000) return 185;
    return 309;
  }

  String _getYearLetter() {
    final year = DateTime.now().year;
    return String.fromCharCode(85 + (year - 2026));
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

  String _formatDateNumeric() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
  }

  String _formatTime12Hour() {
    return DateTime.now().toLocal().toString().split(' ')[1].substring(0, 5) +
        (DateTime.now().hour >= 12 ? ' PM' : ' AM');
  }

  void _nextStep() {
    setState(() => _step++);
  }

  Future<void> _lookupName() async {
    final till = _phoneController.text.trim();
    if (till.isEmpty) {
      _showStatus('Please enter business number', isError: true);
      return;
    }

    try {
      final r = await http.get(Uri.parse('$_externalApi/lookup/$till'));
      final d = jsonDecode(r.body);
      if (d['found'] == true && d['name'] != null) {
        _nameController.text = d['name'];
      }
    } catch (e) {}
    _nextStep();
  }

  void _checkAccount() {
    if (_accountController.text.trim().isEmpty) {
      _showStatus('Enter account number', isError: true);
      return;
    }
    _nextStep();
  }

  void _checkAmount() {
    final amt = double.tryParse(_amountController.text) ?? 0;
    final user = Provider.of<UserProvider>(context, listen: false);
    final fee = _calculateFee(amt);
    final totalRequired = amt + fee;

    if (amt <= 0) {
      _showStatus('Invalid amount', isError: true);
      return;
    }

    if (totalRequired > user.balance) {
      _showStatus(
        'Balance: ${_formatBalance(user.balance)}. Needed: ${_formatBalance(totalRequired)}',
        isError: true,
      );
      return;
    }
    _nextStep();
  }

  void _confirmName() {
    if (_nameController.text.trim().isEmpty) {
      _showStatus('Enter full name', isError: true);
      return;
    }
    _nextStep();
  }

  Future<void> _withdraw() async {
    final phone = _phoneController.text.trim();
    final account = _accountController.text.trim();
    final amt = double.tryParse(_amountController.text) ?? 0;
    final name = _nameController.text.trim();
    final user = Provider.of<UserProvider>(context, listen: false);
    final fee = _calculateFee(amt);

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

      user.updateBalance(double.parse(data['balance'].toString()));

      final token =
          '${_getYearLetter()}${_getMonthThirdLetter()}${_getDayCode()}K${DateTime.now().millisecondsSinceEpoch.toString().substring(6).toUpperCase()}';
      final dateStr = _formatDateNumeric();
      final timeStr = _formatTime12Hour();

      final message =
          '$token Confirmed on $dateStr at $timeStr Withdraw KSh ${amt.toStringAsFixed(2)} from $account - $name New M-PESA balance is Ksh${user.balance.toStringAsFixed(2)}. Transaction cost, KSh${fee.toStringAsFixed(2)}.';

      _showStatus(message);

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
        title: const Text('Withdraw Cash'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                      color: _isError ? const Color(0xFFFF5252) : Colors.white,
                    ),
                  ),
                ),
              if (_step == 0) ...[
                const Text(
                  'Enter agent no.',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(),
                ),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _lookupName, child: const Text('OK')),
              ],
              if (_step == 1) ...[
                const Text(
                  'Enter Store Number',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _accountController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _checkAccount,
                  child: const Text('OK'),
                ),
              ],
              if (_step == 2) ...[
                const Text(
                  'Enter Amount',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _checkAmount,
                  child: const Text('OK'),
                ),
              ],
              if (_step == 3) ...[
                const Text(
                  'Recipient Name',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'Edit if incorrect',
                  style: TextStyle(color: AppTheme.warningColor, fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _confirmName,
                  child: const Text('OK'),
                ),
              ],
              if (_step == 4) ...[
                const Text(
                  'Finalize Transaction',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _isLoading ? null : _withdraw,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Send'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
