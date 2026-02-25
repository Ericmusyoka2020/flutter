import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _isLoading = false;

  Map<String, dynamic>? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;

  double get balance => _user != null && _user!['balance'] != null
      ? double.tryParse(_user!['balance'].toString()) ?? 0.0
      : 0.0;

  String get phone => _user != null ? _user!['phone'] ?? '' : '';
  String get fullName => _user != null ? _user!['full_name'] ?? '' : '';

  static const String _storageKey = 'mledger_user';

  UserProvider() {
    _loadUser();
  }

  Future<void> _loadUser() async {
    _isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_storageKey);
      if (userJson != null) {
        _user = Map<String, dynamic>.from(await _parseJson(userJson));
      }
    } catch (e) {
      debugPrint('Error loading user: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> _parseJson(String jsonString) async {
    // Simple JSON parsing without dart:convert import issues
    try {
      // Handle basic JSON string
      final Map<String, dynamic> result = {};
      if (jsonString.startsWith('{') && jsonString.endsWith('}')) {
        final content = jsonString.substring(1, jsonString.length - 1);
        final pairs = _splitJsonPairs(content);
        for (var pair in pairs) {
          final idx = pair.indexOf(':');
          if (idx > 0) {
            final key = pair.substring(0, idx).trim().replaceAll('"', '');
            var value = pair.substring(idx + 1).trim().replaceAll('"', '');
            if (value == 'null') {
              value = '';
            } else if (double.tryParse(value) != null) {
              // It's a number
              if (value.contains('.')) {
                result[key] = double.parse(value);
              } else {
                result[key] = int.parse(value);
              }
            } else {
              result[key] = value;
            }
          }
        }
      }
      return result;
    } catch (e) {
      return {};
    }
  }

  List<String> _splitJsonPairs(String content) {
    final List<String> pairs = [];
    var current = '';
    var depth = 0;
    var inString = false;

    for (var i = 0; i < content.length; i++) {
      final char = content[i];
      if (char == '"' && (i == 0 || content[i - 1] != '\\')) {
        inString = !inString;
      }
      if (!inString) {
        if (char == '{' || char == '[') depth++;
        if (char == '}' || char == ']') depth--;
        if (char == ',' && depth == 0) {
          pairs.add(current.trim());
          current = '';
          continue;
        }
      }
      current += char;
    }
    if (current.trim().isNotEmpty) {
      pairs.add(current.trim());
    }
    return pairs;
  }

  Future<void> login(Map<String, dynamic> userData) async {
    _user = userData;
    await _saveUser();
    notifyListeners();
  }

  Future<void> updateBalance(double newBalance) async {
    if (_user != null) {
      _user!['balance'] = newBalance;
      await _saveUser();
      notifyListeners();
    }
  }

  Future<void> _saveUser() async {
    if (_user != null) {
      final prefs = await SharedPreferences.getInstance();
      // Simple JSON encoding
      final jsonString = _encodeJson(_user!);
      await prefs.setString(_storageKey, jsonString);
    }
  }

  String _encodeJson(Map<String, dynamic> map) {
    final buffer = StringBuffer('{');
    var first = true;
    map.forEach((key, value) {
      if (!first) buffer.write(',');
      first = false;
      buffer.write('"$key":');
      if (value is String) {
        buffer.write('"$value"');
      } else {
        buffer.write('$value');
      }
    });
    buffer.write('}');
    return buffer.toString();
  }

  Future<void> logout() async {
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove('cached_transactions');
    await prefs.remove('tillToNameMap');
    notifyListeners();
  }
}
