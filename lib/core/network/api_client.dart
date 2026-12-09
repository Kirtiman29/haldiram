import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_constants.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  const ApiException(this.message, {this.statusCode, this.data});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';
}

class ApiClient {
  static const String authTokenPrefsKey = 'haldiram_auth_token';

  final http.Client _client;
  final String _baseUrl;
  final Future<String?> Function()? tokenProvider;

  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.tokenProvider,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConstants.baseUrl;

  String get baseUrl => _baseUrl;

  Future<Map<String, String>> _buildHeaders(Map<String, String>? headers) async {
    final mergedHeaders = {...ApiConstants.defaultHeaders, ...?headers};
    if (!mergedHeaders.containsKey('Authorization')) {
      String? token;
      try {
        if (tokenProvider != null) {
          token = await tokenProvider!();
        } else {
          final prefs = await SharedPreferences.getInstance();
          token = prefs.getString(authTokenPrefsKey);
        }
      } catch (_) {}
      if (token != null && token.isNotEmpty) {
        mergedHeaders['Authorization'] = 'Bearer $token';
      }
    }
    return mergedHeaders;
  }

  Uri _buildUri(String path, [Map<String, dynamic>? queryParams]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final fullUrl = '$_baseUrl$cleanPath';
    final uri = Uri.parse(fullUrl);
    if (queryParams != null && queryParams.isNotEmpty) {
      final sanitizedParams = queryParams.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      )..removeWhere((key, value) => value.isEmpty);
      return uri.replace(queryParameters: sanitizedParams);
    }
    return uri;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final uri = _buildUri(path, queryParams);
    final mergedHeaders = await _buildHeaders(headers);

    try {
      developer.log('GET Request: $uri', name: 'HaldiramApiClient');
      final response = await _client.get(uri, headers: mergedHeaders).timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const ApiException('Request timeout. Please check your backend connection.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final uri = _buildUri(path, queryParams);
    final mergedHeaders = await _buildHeaders(headers);

    try {
      final encodedBody = body != null ? jsonEncode(body) : null;
      developer.log('POST Request: $uri', name: 'HaldiramApiClient');
      final response = await _client
          .post(uri, headers: mergedHeaders, body: encodedBody)
          .timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const ApiException('Request timeout. Please check your backend connection.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final uri = _buildUri(path, queryParams);
    final mergedHeaders = await _buildHeaders(headers);

    try {
      final encodedBody = body != null ? jsonEncode(body) : null;
      developer.log('PUT Request: $uri', name: 'HaldiramApiClient');
      final response = await _client
          .put(uri, headers: mergedHeaders, body: encodedBody)
          .timeout(timeout);
      return _processResponse(response);
    } on TimeoutException {
      throw const ApiException('Request timeout. Please check your backend connection.');
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network connection failed: $e');
    }
  }

  Map<String, dynamic> _processResponse(http.Response response) {
    developer.log(
      'Response [${response.statusCode}] from ${response.request?.url}\nBody: ${response.body}',
      name: 'HaldiramApiClient',
    );

    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        decoded = {'raw': response.body};
      }
    } else {
      decoded = <String, dynamic>{};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {'data': decoded};
    } else {
      final errorMessage = decoded is Map<String, dynamic> && decoded.containsKey('detail')
          ? decoded['detail'].toString()
          : 'Server returned error status: ${response.statusCode}';
      throw ApiException(errorMessage, statusCode: response.statusCode, data: decoded);
    }
  }

  void close() {
    _client.close();
  }
}
