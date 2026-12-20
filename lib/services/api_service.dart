import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// HTTP client for the MoneyMate Node.js + Express backend.
///
/// Chrome / Windows default: http://localhost:3000/api
/// Android emulator: pass
/// --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
class ApiService {
  ApiService._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000/api',
  );

  static final http.Client _client = http.Client();
  static const Duration _timeout = Duration(seconds: 15);
  static String? _authToken;

  static void setAuthToken(String? token) {
    _authToken = token;
  }

  static Uri _uri(String path) => Uri.parse('$baseUrl$path');

  static Map<String, String> get _headers {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_authToken != null && _authToken!.isNotEmpty)
        'Authorization': 'Bearer $_authToken',
    };
  }

  static dynamic _decode(http.Response response) {
    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        throw ApiException(
          'The server returned an unreadable response '
          '(HTTP ${response.statusCode}).',
        );
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = decoded is Map<String, dynamic>
          ? decoded['message']?.toString()
          : null;
      throw ApiException(
        message ?? 'Request failed (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }

    if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
      return decoded['data'];
    }
    return decoded;
  }

  static Future<dynamic> _get(String path) async {
    try {
      final response = await _client
          .get(_uri(path), headers: _headers)
          .timeout(_timeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
    } catch (error) {
      if (error is ApiException) rethrow;
      debugPrint('GET $path failed: $error');
      throw ApiException(
        'Could not connect to MoneyMate server. Make sure MySQL and the '
        'backend server are running. Details: $error',
      );
    }
  }

  static Future<dynamic> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = _uri(path);
      final encodedBody = body == null ? null : jsonEncode(body);
      late final http.Response response;

      switch (method) {
        case 'POST':
          response = await _client
              .post(uri, headers: _headers, body: encodedBody)
              .timeout(_timeout);
          break;
        case 'PUT':
          response = await _client
              .put(uri, headers: _headers, body: encodedBody)
              .timeout(_timeout);
          break;
        case 'DELETE':
          response = await _client
              .delete(uri, headers: _headers)
              .timeout(_timeout);
          break;
        default:
          throw ArgumentError('Unsupported HTTP method: $method');
      }

      return _decode(response);
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
    } catch (error) {
      if (error is ApiException) rethrow;
      debugPrint('$method $path failed: $error');
      throw ApiException(
        'Could not connect to MoneyMate server. Make sure MySQL and the '
        'backend server are running. Details: $error',
      );
    }
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw const ApiException('The server returned unexpected data.');
  }

  static List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }
    throw const ApiException('The server returned an unexpected list.');
  }

  // Authentication. Signup and login return a token and account details.
  static Future<Map<String, dynamic>> signUp({
    required String name,
    required String email,
    required String password,
  }) async =>
      _asMap(
        await _send(
          'POST',
          '/auth/signup',
          body: {'name': name, 'email': email, 'password': password},
        ),
      );

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async =>
      _asMap(
        await _send(
          'POST',
          '/auth/login',
          body: {'email': email, 'password': password},
        ),
      );

  static Future<Map<String, dynamic>> getCurrentUser() async =>
      _asMap(await _get('/auth/me'));

  // Profile and preferences.
  static Future<Map<String, dynamic>> getProfile() async =>
      _asMap(await _get('/profile'));

  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
  }) async =>
      _asMap(
        await _send(
          'PUT',
          '/profile',
          body: {'name': name, 'email': email},
        ),
      );

  static Future<Map<String, dynamic>> updateSettings({
    required String currencyCode,
    required bool notificationsEnabled,
  }) async =>
      _asMap(
        await _send(
          'PUT',
          '/settings',
          body: {
            'currencyCode': currencyCode,
            'notificationsEnabled': notificationsEnabled,
          },
        ),
      );

  // Transactions.
  static Future<List<Map<String, dynamic>>> getTransactions() async =>
      _asMapList(await _get('/transactions'));

  static Future<Map<String, dynamic>> createTransaction(
    Map<String, dynamic> transaction,
  ) async =>
      _asMap(await _send('POST', '/transactions', body: transaction));

  static Future<Map<String, dynamic>> updateTransaction(
    int id,
    Map<String, dynamic> transaction,
  ) async =>
      _asMap(await _send('PUT', '/transactions/$id', body: transaction));

  static Future<void> deleteTransaction(int id) async {
    await _send('DELETE', '/transactions/$id');
  }

  // Bills.
  static Future<List<Map<String, dynamic>>> getBills() async =>
      _asMapList(await _get('/bills'));

  static Future<Map<String, dynamic>> createBill(
    Map<String, dynamic> bill,
  ) async =>
      _asMap(await _send('POST', '/bills', body: bill));

  static Future<Map<String, dynamic>> updateBill(
    int id,
    Map<String, dynamic> bill,
  ) async =>
      _asMap(await _send('PUT', '/bills/$id', body: bill));

  static Future<void> deleteBill(int id) async {
    await _send('DELETE', '/bills/$id');
  }

  /// One-time import for data saved by the previous SharedPreferences version.
  static Future<Map<String, dynamic>> importLegacyData({
    required String migrationKey,
    List<Map<String, dynamic>>? transactions,
    List<Map<String, dynamic>>? bills,
    Map<String, dynamic>? profile,
    Map<String, dynamic>? settings,
  }) async =>
      _asMap(
        await _send(
          'POST',
          '/legacy-import',
          body: {
            'migrationKey': migrationKey,
            if (transactions != null) 'transactions': transactions,
            if (bills != null) 'bills': bills,
            if (profile != null) 'profile': profile,
            if (settings != null) 'settings': settings,
          },
        ),
      );
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}
