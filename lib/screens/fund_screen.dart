import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import 'act_screen.dart';

class FundScreen extends StatefulWidget {
  const FundScreen({super.key});

  @override
  State<FundScreen> createState() => _FundScreenState();
}

class _FundScreenState extends State<FundScreen> {
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();

  bool _isLoading = false;
  String _statusMessage = '';
  bool _isError = false;
  String _feeDisplay = '';

  static const String _paymentApi = 'https://newpayment-srpu.onrender.com';
  static const String _fundsApi = 'https://money.emxluz.xyz/api';

  @override
  void initState() {
    super.initState();
    final user = Provider.of<UserProvider>(context, listen: false);
    _phoneController.text = user.phone;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _updateFee() {
    final amt = double.tryParse(_amountController.text) ?? 0;
    if (amt >= 100) {
      final fee = (amt * 0.06).ceil();
      setState(() => _feeDisplay = 'Service Fee to Pay: Ksh $fee.00');
    } else {
      setState(() => _feeDisplay = '');
    }
  }

  void _showStatus(String msg, {bool isError = false}) {
    setState(() {
      _statusMessage = msg;
      _isError = isError;
    });
  }

  Future<void> _initiateFunding() async {
    final amt = double.tryParse(_amountController.text) ?? 0;
    final phone = _phoneController.text.trim();

    if (amt < 100) {
      _showStatus('Minimum funding amount is Ksh 100.00', isError: true);
      return;
    }

    final fee = (amt * 0.06).ceil();
    setState(() => _isLoading = true);
    _showStatus('Requesting Ksh $fee fee from $phone...');

    try {
      final res = await http.post(
        Uri.parse('$_paymentApi/api/initiate'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'amount': fee, 'phone_number': phone}),
      );

      final data = jsonDecode(res.body);
      final invoiceId = data['invoice']?['invoice_id'] ?? data['id'];

      if (invoiceId != null) {
        _showStatus('Enter M-Pesa PIN on the phone to pay the service fee.');
        _pollPayment(invoiceId.toString(), amt);
      } else {
        throw Exception('Failed to trigger STK');
      }
    } catch (e) {
      _showStatus('Error: Use a valid Safaricom line', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pollPayment(String invoiceId, double fundAmt) async {
    int pollCount = 0;

    while (pollCount < 30) {
      await Future.delayed(const Duration(seconds: 3));
      pollCount++;

      try {
        final res = await http.get(
          Uri.parse('$_paymentApi/api/status/$invoiceId'),
        );
        final data = jsonDecode(res.body);
        final state = data['invoice']?['state'] ?? data['state'];

        if (state == 'COMPLETE' || state == 'COMPLETED') {
          _finalizeFunding(fundAmt);
          return;
        } else if (state == 'FAILED' || state == 'REJECTED') {
          _showStatus('Fee payment failed', isError: true);
          setState(() => _isLoading = false);
          return;
        }
      } catch (e) {}
    }

    _showStatus('Payment timeout', isError: true);
    setState(() => _isLoading = false);
  }

  Future<void> _finalizeFunding(double amt) async {
    final user = Provider.of<UserProvider>(context, listen: false);

    try {
      final res = await http.post(
        Uri.parse('$_fundsApi/fund'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': user.phone, 'amount': amt}),
      );

      final result = jsonDecode(res.body);
      if (res.statusCode == 200) {
        user.updateBalance(double.parse(result['newBalance'].toString()));
        _showStatus('Success! Ksh $amt added to your balance.');
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const ActScreen()),
            );
        });
      } else {
        _showStatus('Funding failed. Contact Support.', isError: true);
      }
    } catch (e) {
      _showStatus('Critical error during balance update.', isError: true);
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Fund Your Account'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Fund Your Account',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Consumer<UserProvider>(
                builder: (context, user, _) => Text(
                  'Crediting Account: ${user.phone}',
                  style: const TextStyle(color: AppTheme.textSecondary),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Amount to Add to Balance (Ksh)',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Min 100'),
                onChanged: (_) => _updateFee(),
              ),
              if (_feeDisplay.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.warningColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _feeDisplay,
                    style: const TextStyle(color: AppTheme.warningColor),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'M-Pesa Number for Payment (Safaricom)',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: '07xxxxxxxx'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _initiateFunding,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Pay Fee & Request Funds'),
              ),
              const SizedBox(height: 16),
              if (_statusMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _isError
                        ? AppTheme.errorColor.withValues(alpha: 0.1)
                        : AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      color: _isError
                          ? AppTheme.errorColor
                          : AppTheme.primaryColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              const SizedBox(height: 24),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Go Back',
                  style: TextStyle(color: AppTheme.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
