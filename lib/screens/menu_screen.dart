import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import 'send_screen.dart';
import 'withdraw_screen.dart';
import 'fund_screen.dart';
import 'till_screen.dart';
import 'paybill_screen.dart';
import 'pochi_screen.dart';
import 'login_screen.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  bool _isBalanceHidden = false;
  String _balance = '0.00';

  static const String _balanceApi = 'https://money.emxluz.xyz/api';

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  Future<void> _loadBalance() async {
    final user = Provider.of<UserProvider>(context, listen: false);
    if (user.user != null) {
      try {
        final res = await http.get(
          Uri.parse('$_balanceApi/balance/${user.phone}'),
        );
        final data = jsonDecode(res.body);
        if (data['success'] == true) {
          user.updateBalance(double.parse(data['balance'].toString()));
        }
      } catch (e) {
        // Keep cached balance
      }
    }
  }

  void _toggleBalance() async {
    final user = Provider.of<UserProvider>(context, listen: false);

    if (_isBalanceHidden) {
      // Show actual balance
      await _loadBalance();
      setState(() {
        _isBalanceHidden = false;
        _balance = user.balance.toStringAsFixed(2);
      });
    } else {
      setState(() {
        _isBalanceHidden = true;
        _balance = '****';
      });
    }
  }

  void _showPayOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Choose Payment Type',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.mpesaGreen,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(
                Icons.account_balance,
                color: AppTheme.textPrimary,
              ),
              title: const Text(
                'Pochi',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PochiScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.store, color: AppTheme.textPrimary),
              title: const Text(
                'Till Number',
                style: TextStyle(color: AppTheme.textPrimary),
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
              leading: const Icon(Icons.business, color: AppTheme.textPrimary),
              title: const Text(
                'Paybill Number',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PaybillScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _logout() async {
    await Provider.of<UserProvider>(context, listen: false).logout();
    if (mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Consumer<UserProvider>(
          builder: (context, user, _) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getGreeting(),
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              user.fullName.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const Row(
                          children: [
                            Icon(Icons.notifications_outlined, size: 24),
                            SizedBox(width: 16),
                            Icon(Icons.access_time, size: 24),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Balance Card
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFF333333)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Balance',
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Ksh $_balance',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: _toggleBalance,
                              child: Icon(
                                _isBalanceHidden
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Available FULIZA KSH00.00',
                          style: TextStyle(
                            color: Color(0xFF4A90E2),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quick Actions
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildQuickAction(
                          icon: Icons.swap_horiz,
                          label: 'Send and Request',
                          color: AppTheme.mpesaGreen,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const SendScreen(),
                            ),
                          ),
                        ),
                        _buildQuickAction(
                          icon: Icons.payment,
                          label: 'Pay',
                          color: const Color(0xFF007BFF),
                          onTap: _showPayOptions,
                        ),
                        _buildQuickAction(
                          icon: Icons.download,
                          label: 'Withdraw',
                          color: const Color(0xFFE74C3C),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const WithdrawScreen(),
                            ),
                          ),
                        ),
                        _buildQuickAction(
                          icon: Icons.phone_android,
                          label: 'Airtime',
                          color: const Color(0xFF17A2B8),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FundScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Financial Services Section
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Financial Services',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'View all',
                          style: TextStyle(
                            color: AppTheme.mpesaGreen,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Services Grid
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      children: [
                        _buildServiceCard('M-Shwari', const Color(0xFF2FAE60)),
                        _buildServiceCard('Fuliza', const Color(0xFF2FAE60)),
                        _buildServiceCard('Pochi', const Color(0xFF2FAE60)),
                        _buildServiceCard('ZiiDi', const Color(0xFF2FAE60)),
                        _buildServiceCard('KCB', const Color(0xFF007BFF)),
                        _buildServiceCard('Equity', const Color(0xFF007BFF)),
                        _buildServiceCard('Absa', const Color(0xFF007BFF)),
                        _buildServiceCard('Co-op', const Color(0xFF007BFF)),
                        _buildServiceCard('NCBA', const Color(0xFF007BFF)),
                        _buildServiceCard('Tala', const Color(0xFF9B59B6)),
                        _buildServiceCard('Branch', const Color(0xFF9B59B6)),
                        _buildServiceCard('Old Mut', const Color(0xFFE67E22)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(25),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(String name, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(
            name,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1A1A1A),
        border: Border(top: BorderSide(color: Color(0xFF333333))),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home, 'Home', true),
            _buildNavItem(Icons.payment, 'Transact', false),
            _buildNavItem(Icons.grid_view, 'Services', false),
            _buildNavItem(Icons.person, 'Return Home', false, onTap: _logout),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    bool isActive, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () {},
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: isActive ? AppTheme.mpesaGreen : AppTheme.textSecondary,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: isActive ? AppTheme.mpesaGreen : AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
