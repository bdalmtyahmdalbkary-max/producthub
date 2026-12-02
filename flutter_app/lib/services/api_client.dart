import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';

/// Thin wrapper around package:http that:
///  - prefixes the Laravel base URL,
///  - attaches the Bearer token,
///  - decodes JSON,
///  - converts HTTP / network failures into [ApiException].
class ApiClient {
  ApiClient({http.Client? httpClient}) : _client = httpClient ?? http.Client();

  final http.Client _client;

  /// Injected by AuthProvider so every call sees the current session token.
  String? Function()? tokenProvider;

  /// Called when the API answers 401 so the app can force a logout.
  UnauthorizedCallback? onUnauthorized;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(AppConfig.apiBaseUrl);
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    return base.replace(
      path: '${base.path}/$normalized'.replaceAll('//', '/'),
      queryParameters: query,
    );
  }

  Map<String, String> get _headers {
    final token = tokenProvider?.call();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) {
    return _send(() => _client.get(_uri(path, query), headers: _headers));
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) {
    return _send(() => _client.post(
          _uri(path),
          headers: _headers,
          body: jsonEncode(body ?? const {}),
        ));
  }

  Future<Map<String, dynamic>> delete(String path) {
    return _send(() => _client.delete(_uri(path), headers: _headers));
  }

  Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() request,
  ) async {
    late final http.Response response;

    try {
      response = await request().timeout(AppConfig.requestTimeout);
    } on SocketException {
      throw ApiException(
        message: 'No internet connection. Please check your network and try again.',
      );
    } on TimeoutException {
      throw ApiException(
        message: 'The server took too long to respond. Please try again.',
      );
    } on http.ClientException {
      throw ApiException(
        message: 'Could not reach the server. Make sure the Laravel API is running.',
      );
    }

    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      try {
        final parsed = jsonDecode(response.body);
        if (parsed is Map<String, dynamic>) decoded = parsed;
      } on FormatException {
        throw ApiException(
          message: 'Unexpected server response. Please try again later.',
          statusCode: response.statusCode,
        );
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }

    throw ApiException(
      message: decoded['message'] as String? ?? _defaultMessage(response.statusCode),
      statusCode: response.statusCode,
      errors: _parseErrors(decoded['errors']),
    );
  }

  Map<String, List<String>> _parseErrors(dynamic raw) {
    if (raw is! Map) return const {};
    return raw.map(
      (key, value) => MapEntry(
        key.toString(),
        value is List ? value.map((e) => e.toString()).toList() : [value.toString()],
      ),
    );
  }

  String _defaultMessage(int status) {
    switch (status) {
      case 422:
        return 'Please check the information you entered.';
      case 404:
        return 'The requested item was not found.';
      case 429:
        return 'Too many attempts. Please wait a moment and try again.';
      case 500:
      case 503:
        return 'The server is unavailable right now. Please try again later.';
      default:
        return 'Something went wrong (HTTP $status). Please try again.';
    }
  }
}

/// Minimal callback typedef so this file needs no Flutter import.
typedef UnauthorizedCallback = void Function();