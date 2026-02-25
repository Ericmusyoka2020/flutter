import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'send_screen.dart';
import 'withdraw_screen.dart';
import 'fund_screen.dart';
import 'paybill_screen.dart';
import 'till_screen.dart';
import 'pochi_screen.dart';
import 'menu_screen.dart';

class ActScreen extends StatelessWidget {
  const ActScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SIM ToolKit',
                style: TextStyle(
                  fontSize: 20,
                  fontFamily: 'Courier New',
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              _buildMenuItem(
                'Send Money',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SendScreen()),
                ),
              ),
              _buildMenuItem(
                'Withdraw Cash',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const WithdrawScreen()),
                ),
              ),
              _buildMenuItem(
                'Buy Airtime',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FundScreen()),
                ),
              ),
              _buildMenuItem('Loans and Savings', () {}),
              _buildMenuItem('Lipa na M-PESA', () => _showLipaOptions(context)),
              _buildMenuItem(
                'My Account',
                () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const MenuScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontFamily: 'Courier New',
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  void _showLipaOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.black,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Lipa na M-PESA',
              style: TextStyle(
                fontSize: 18,
                fontFamily: 'Courier New',
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              title: const Text(
                'Paybill Number',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Courier New',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PaybillScreen()),
                );
              },
            ),
            ListTile(
              title: const Text(
                'Till Number',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Courier New',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TillScreen()),
                );
              },
            ),
            ListTile(
              title: const Text(
                'Pochi la Biashara',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Courier New',
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PochiScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
