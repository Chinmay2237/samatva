import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.message, {this.status = 0});

  final String message;
  final int status;

  @override
  String toString() => message;
}

/// Small typed wrapper around the Samatva REST API.
class Api {
  Api({String? baseUrl, this.onUnauthorized})
      : baseUrl = baseUrl ?? defaultBaseUrl();

  String baseUrl;
  String? token;
  final void Function()? onUnauthorized;
  final http.Client _client = http.Client();

  static const _timeout = Duration(seconds: 18);

  static String defaultBaseUrl() {
    const configured = String.fromEnvironment('SAMATVA_API');
    if (configured.isNotEmpty) return configured;
    if (kIsWeb) return 'http://localhost:8787';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8787';
    }
    return 'http://127.0.0.1:8787';
  }

  String get hostLabel {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null) return baseUrl;
    return '${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) =>
      _send('POST', path, body: body);

  Future<Map<String, dynamic>> patch(
    String path, [
    Map<String, dynamic>? body,
  ]) =>
      _send('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, String>? query,
  }) =>
      _send('DELETE', path, query: query);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final normalized = baseUrl.replaceAll(RegExp(r'/+$'), '');
    var uri = Uri.parse('$normalized$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: query);
    }

    final headers = <String, String>{
      'accept': 'application/json',
      if (body != null) 'content-type': 'application/json',
      if (token != null) 'authorization': 'Bearer $token',
    };

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException(
        'The server took too long to answer. Try again in a moment.',
      );
    } on http.ClientException {
      throw ApiException(
        "Can't reach Samatva at $hostLabel. Check the server URL in Settings.",
      );
    }

    if (response.statusCode == 401) {
      onUnauthorized?.call();
    }

    Map<String, dynamic> data = {};
    if (response.body.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) data = Map<String, dynamic>.from(decoded);
      } catch (_) {
        // Fall through to a friendly error below.
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final message = data['error']?.toString();
    throw ApiException(
      message ??
          (response.statusCode == 401
              ? 'Please sign in again.'
              : 'Something went wrong (${response.statusCode}).'),
      status: response.statusCode,
    );
  }

  Future<bool> ping() async {
    try {
      final data = await get('/api/health');
      return data['ok'] == true;
    } catch (_) {
      return false;
    }
  }
}
