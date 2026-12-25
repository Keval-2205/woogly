import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiService {
  // For a real phone, run with your computer's Wi-Fi IP:
  // flutter run --dart-define=API_URL=http://192.168.x.x/woogly/phpApi
  static const String _custom = String.fromEnvironment('API_URL');

  static String get baseurl {
    if (_custom.isNotEmpty) return _custom;
    // Web: the API is on the same computer that served the page
    if (kIsWeb) {
      return '${Uri.base.scheme}://${Uri.base.host}/woogly/phpApi';
    }
    // Android emulator reaches your computer through 10.0.2.2
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://YOUR_PC_IP/woogly/phpApi';
    }
    return 'http://localhost/woogly/phpApi';
  }

  // Set at login and sent with every request
  static String _token = '';
  // Cancels the token on the server, then forgets it in the app
  static void logout() {
    if (_token.isNotEmpty) _post('logout.php', {}); // reads the token first
    _token = '';
  }

  static Future<Map<String, dynamic>> _post(
    String path,
    Map<String, String> body,
  ) async {
    try {
      final response = await http
          .post(Uri.parse('$baseurl/$path'), body: {...body, 'token': _token})
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) return data;

      return {'status': false, 'message': 'Invalid API response format'};
    } catch (e) {
      // No details or passwords are written to the log
      return {
        'status': false,
        'message': 'Database not reachable (no response from $baseurl)',
      };
    }
  }

  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
    required String dateOfBirth,
    required String gender,
    required String phoneNumber,
    required String city,
    String country = 'India',
  }) {
    // Convert DD-MM-YYYY into YYYY-MM-DD
    final parts = dateOfBirth.split('-');

    if (parts.length != 3) {
      return Future.value({
        'status': false,
        'message': 'Invalid date of birth format',
      });
    }

    final formattedDob = '${parts[2]}-${parts[1]}-${parts[0]}';

    return _post('register.php', {
      'name': username.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
      'dob': formattedDob,
      'gender': gender,
      'contact': phoneNumber.trim(),
      'country': country,
      'city': city.trim(),
    });
  }

  static Future<Map<String, dynamic>> users({
    int after = 0,
    String q = '',
    String city = '',
    String status = '',
  }) => _post('users.php', {
    'after': '$after',
    'q': q,
    'city': city,
    'status': status,
  });
  static Future<Map<String, dynamic>> stats({
    String city = '',
    String status = '',
  }) => _post('stats.php', {'city': city, 'status': status});

  static Future<Map<String, dynamic>> profile(String id) =>
      _post('profile.php', {'id': id});
  static Future<Map<String, dynamic>> update(
    String id,
    String name,
    String city,
  ) => _post('profile.php', {
    'id': id,
    'action': 'update',
    'name': name,
    'city': city,
  });
  static Future<Map<String, dynamic>> deactivate(String id) =>
      _post('profile.php', {'id': id, 'action': 'deactivate'});

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final r = await _post('login.php', {
      'email': email.trim().toLowerCase(),
      'password': password,
    });
    _token = r['status'] == true ? '${r['token'] ?? ''}' : '';
    return r;
  }
}
