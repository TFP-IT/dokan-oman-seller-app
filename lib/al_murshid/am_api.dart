import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:active_ecommerce_seller_app/app_config.dart';
import 'package:active_ecommerce_seller_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_seller_app/screens/login.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:one_context/one_context.dart';

/// Exception thrown by Al Murshid Driver API calls.
class AmApiException implements Exception {
  final int status;
  final String message;
  final Map<String, String> errors;
  final int? retryAfter;

  AmApiException(
    this.status,
    this.message, [
    this.errors = const {},
    this.retryAfter,
  ]);

  String? fieldError(String field) => errors[field];

  @override
  String toString() => message;
}

/// Low-level HTTP client for `{AppConfig.BASE_URL}/al-murshid/driver/...`.
class AmApi {
  static const Duration _timeout = Duration(seconds: 30);

  static Uri _uri(String path, [Map<String, String>? query]) {
    final clean = path.startsWith("/") ? path.substring(1) : path;
    final filtered = query == null
        ? null
        : Map<String, String>.fromEntries(
            query.entries.where((e) => e.value.isNotEmpty),
          );
    return Uri.parse("${AppConfig.BASE_URL}/al-murshid/driver/$clean")
        .replace(queryParameters: (filtered == null || filtered.isEmpty) ? null : filtered);
  }

  static Map<String, String> _headers({bool json = true}) => {
        "Accept": "application/json",
        "System-Key": AppConfig.system_key,
        "App-Language": app_language.$ ?? AppConfig.default_language,
        "Authorization": "Bearer ${access_token.$}",
        if (json) "Content-Type": "application/json",
      };

  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    bool signOutOnAuthError = true,
  }) =>
      _send(
        () => http.get(_uri(path, query), headers: _headers()),
        signOutOnAuthError: signOutOnAuthError,
      );

  static Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool signOutOnAuthError = true,
  }) =>
      _send(
        () => http.post(
          _uri(path),
          headers: _headers(),
          body: jsonEncode(body ?? const {}),
        ),
        signOutOnAuthError: signOutOnAuthError,
      );

  static Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool signOutOnAuthError = true,
  }) =>
      _send(
        () => http.put(
          _uri(path),
          headers: _headers(),
          body: jsonEncode(body ?? const {}),
        ),
        signOutOnAuthError: signOutOnAuthError,
      );

  static Future<Map<String, dynamic>> delete(
    String path, {
    bool signOutOnAuthError = true,
  }) =>
      _send(
        () => http.delete(_uri(path), headers: _headers()),
        signOutOnAuthError: signOutOnAuthError,
      );

  /// `POST /photo` multipart/form-data with field `photo`.
  static Future<Map<String, dynamic>> uploadPhoto(String filePath) => _send(
        () async {
          final req = http.MultipartRequest("POST", _uri("photo"));
          req.headers.addAll(_headers(json: false));
          req.files.add(await http.MultipartFile.fromPath("photo", filePath));
          return http.Response.fromStream(await req.send());
        },
        timeout: const Duration(seconds: 60),
      );

  static Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() call, {
    bool signOutOnAuthError = true,
    Duration timeout = _timeout,
  }) async {
    http.Response res;
    try {
      res = await call().timeout(timeout);
    } on SocketException {
      throw AmApiException(0, "No internet connection. Please try again.");
    } on TimeoutException {
      throw AmApiException(0, "The server took too long. Please try again.");
    } on http.ClientException {
      throw AmApiException(0, "Could not reach the server. Please try again.");
    }
    return _parse(res, signOutOnAuthError);
  }

  static Map<String, dynamic> _parse(http.Response res, bool signOut) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}

    final body = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};

    final bodyStatus = _int(body["status"]);
    final status = bodyStatus >= 400 ? bodyStatus : res.statusCode;

    if (decoded is Map &&
        status >= 200 &&
        status < 300 &&
        body["result"] != false &&
        body["success"] != false) {
      return body;
    }

    final errors = <String, String>{};
    if (body["errors"] is Map) {
      (body["errors"] as Map).forEach((k, v) {
        final key = k.toString();
        if (v is List && v.isNotEmpty) {
          errors[key] = v.first.toString();
        } else if (v != null) {
          errors[key] = v.toString();
        }
      });
    }

    var message = status >= 500 ? "" : (body["message"]?.toString().trim() ?? "");
    if (message.isEmpty && errors.isNotEmpty) {
      message = errors.values.first;
    }
    if (status == 429) {
      final retry = int.tryParse(res.headers["retry-after"] ?? "");
      if (message.isEmpty) {
        message = retry != null
            ? "Too many requests. Wait $retry seconds."
            : "Too many requests. Please wait a moment.";
      }
      throw AmApiException(429, message, errors, retry);
    }
    if (status == 401) {
      message = "Your session has ended. Please sign in again.";
      if (signOut) _signOutLocally();
    }
    if (message.isEmpty) {
      message = "Something went wrong. Please try again.";
    }
    throw AmApiException(
      status >= 200 && status < 300 ? (decoded is Map ? 422 : 0) : status,
      message,
      errors,
    );
  }

  static int _int(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? "") ?? 0;
  }

  static bool _signingOut = false;

  static void _signOutLocally() {
    if (_signingOut) return;
    _signingOut = true;
    AuthHelper().clearUserData();
    try {
      final ctx = OneContext().context;
      if (ctx != null) {
        Navigator.of(ctx).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => Login()),
          (route) => false,
        );
      }
    } catch (_) {}
    Future.delayed(const Duration(seconds: 2), () => _signingOut = false);
  }
}

