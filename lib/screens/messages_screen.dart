import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<dynamic> _messages = [];
  bool _isLoading = true;
  bool _isOffline = false;

  static const String _api = 'https://mpesab.vercel.app';

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);

    try {
      final res = await http.get(Uri.parse('$_api/transactions'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        setState(() {
          _messages = List.from(data).reversed.toList();
          _isLoading = false;
        });
      } else {
        _loadCached();
      }
    } catch (e) {
      _loadCached();
    }
  }

  Future<void> _loadCached() async {
    // Try loading from local storage (simplified)
    setState(() {
      _isLoading = false;
      _isOffline = _messages.isEmpty;
    });
  }

  String _extractTime(String message) {
    final match = RegExp(
      r'at (\d{1,2}:\d{2} (?:AM|PM))',
      caseSensitive: false,
    ).firstMatch(message);
    return match?.group(1) ??
        DateTime.now().toLocal().hour.toString().padLeft(2, '0') +
            ':' +
            DateTime.now().toLocal().minute.toString().padLeft(2, '0');
  }

  String _renderContent(String text) {
    // Simple URL detection
    final urlRegex = RegExp(r'(https?://[^\s]+)|(www\.[^\s]+)');
    return text.replaceAllMapped(urlRegex, (match) {
      return match.group(0)!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              color: const Color(0xFF201F1F),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.mpesaGreen,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'M',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Messages',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _loadMessages,
                    child: const Icon(Icons.more_vert),
                  ),
                ],
              ),
            ),

            // Messages list
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.mpesaGreen,
                      ),
                    )
                  : _messages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.inbox,
                            size: 64,
                            color: Color(0xFFFF6B6B),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No messages available',
                            style: TextStyle(color: Color(0xFFFF6B6B)),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadMessages,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(10),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0x1AFFFFFF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0x14FFFFFF)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg['message'] ?? '',
                                style: const TextStyle(
                                  fontSize: 15,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _extractTime(msg['message'] ?? ''),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),

            // No reply bar
            Container(
              color: const Color(0xFF1A1919),
              padding: const EdgeInsets.all(15),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.white54),
                  SizedBox(width: 8),
                  Text(
                    "You can't reply to this short code",
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
