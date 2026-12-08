import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:active_ecommerce_seller_app/app_config.dart';
import 'package:active_ecommerce_seller_app/helpers/auth_helper.dart';
import 'package:active_ecommerce_seller_app/helpers/shared_value_helper.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_demo.dart';
import 'package:active_ecommerce_seller_app/meat_buddy/mb_models.dart';
import 'package:active_ecommerce_seller_app/screens/login.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:one_context/one_context.dart';

/// Error from a Meat Buddy seller call. [message] is safe to show.
/// [status] is 0 when no answer came back.
class MbApiException implements Exception {
  final int status;
  final String message;
  final Map<String, String> errors;

  MbApiException(this.status, this.message, [this.errors = const {}]);

  /// The request may still have gone through on the server.
  bool get unsure => status == 0 || status == 409 || status >= 500;

  @override
  String toString() => message;
}

class MbPage<T> {
  final List<T> items;
  final int page;
  final int lastPage;

  MbPage(this.items, this.page, this.lastPage);

  bool get hasMore => page < lastPage;
}

/// Keeps one Idempotency-Key per attempted action, so trying again after a
/// timeout cannot do it twice. A different [request] gets a new key.
class MbIdempotency {
  String? _request;
  String? _key;

  Future<T> run<T>(String request, Future<T> Function(String key) send) async {
    if (_request != request || _key == null) {
      _request = request;
      _key = _uuid();
    }
    try {
      final result = await send(_key!);
      _key = null;
      return result;
    } on MbApiException catch (e) {
      if (!e.unsure) _key = null;
      rethrow;
    }
  }

  static String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final s = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return "${s.substring(0, 8)}-${s.substring(8, 12)}-${s.substring(12, 16)}-"
        "${s.substring(16, 20)}-${s.substring(20)}";
  }
}

/// HTTP client for `{base}/seller/meat-buddy/...`.
class MbApi {
  /// `flutter run --dart-define=MB_DEMO=true` runs the screens on sample data,
  /// to look at the app before the backend is ready. Off in normal builds.
  static const bool demo = bool.fromEnvironment("MB_DEMO");

  static http.Client client = demo ? mbDemoClient() : http.Client();

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse("${AppConfig.BASE_URL}/seller/meat-buddy/$path")
          .replace(queryParameters: query);

  static Map<String, String> _headers({bool json = true, String? key}) => {
        "Accept": "application/json",
        "System-Key": AppConfig.system_key,
        "App-Language": app_language.$ ?? AppConfig.default_language,
        "Authorization": "Bearer ${access_token.$}",
        if (json) "Content-Type": "application/json",
        if (key != null) "Idempotency-Key": key,
      };

  static Future<Map<String, dynamic>> get(String path,
          {Map<String, String>? query, bool signOutOnAuthError = true}) =>
      _send(() => client.get(_uri(path, query), headers: _headers()),
          signOutOnAuthError: signOutOnAuthError);

  static Future<Map<String, dynamic>> post(String path,
          {Map<String, dynamic> body = const {},
          String? key,
          bool signOutOnAuthError = true}) =>
      _send(
          () => client.post(_uri(path),
              headers: _headers(key: key), body: jsonEncode(body)),
          signOutOnAuthError: signOutOnAuthError);

  static Future<Map<String, dynamic>> delete(String path, {String? key}) =>
      _send(() => client.delete(_uri(path), headers: _headers(key: key)));

  /// [files] maps a field name to a local path.
  static Future<Map<String, dynamic>> multipart(String path,
          {required Map<String, String> fields,
          required Map<String, String> files,
          required String key}) =>
      _send(() async {
        final req = http.MultipartRequest("POST", _uri(path));
        req.headers.addAll(_headers(json: false, key: key));
        req.fields.addAll(fields);
        for (final f in files.entries) {
          req.files.add(await http.MultipartFile.fromPath(f.key, f.value));
        }
        return http.Response.fromStream(await client.send(req));
      },
          timeout: files.containsKey("video")
              ? const Duration(minutes: 5)
              : const Duration(seconds: 90));

  static Future<Map<String, dynamic>> _send(
    Future<http.Response> Function() call, {
    bool signOutOnAuthError = true,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    for (var attempt = 0;; attempt++) {
      http.Response res;
      try {
        res = await call().timeout(timeout);
      } on SocketException {
        throw MbApiException(0, "No internet connection. Please try again.");
      } on TimeoutException {
        throw MbApiException(0, "The server took too long. Please try again.");
      } on http.ClientException {
        throw MbApiException(0, "Could not reach the server. Please try again.");
      }
      // The same Idempotency-Key is still running on the server.
      if (res.statusCode == 409 && attempt < 3) {
        await Future.delayed(const Duration(milliseconds: 2500));
        continue;
      }
      return _read(res, signOutOnAuthError);
    }
  }

  static Map<String, dynamic> _read(http.Response res, bool signOut) {
    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {}
    final body = mbMap(decoded);

    // The server answers some errors (an unknown route) with HTTP 200 and the
    // real code in the body.
    final bodyStatus = mbInt(body["status"]);
    final status = bodyStatus >= 400 ? bodyStatus : res.statusCode;
    if (decoded is Map &&
        status >= 200 &&
        status < 300 &&
        body["success"] != false &&
        body["result"] != false) {
      return body;
    }

    final errors = <String, String>{};
    mbMap(body["errors"]).forEach((field, v) {
      errors[field] = v is List && v.isNotEmpty ? mbStr(v.first) : mbStr(v);
    });
    var message = status >= 500 ? "" : mbStr(body["message"]);
    if (errors.isNotEmpty) message = errors.values.first;
    if (message.isEmpty) message = "Something went wrong. Please try again.";
    if (status == 401) {
      message = "Your session has ended. Please sign in again.";
      if (signOut) _signOutLocally();
    }
    // A refusal sent as a plain 200 is still a refusal.
    throw MbApiException(
        status >= 200 && status < 300
            ? (decoded is Map ? 422 : 0)
            : status,
        message,
        errors);
  }

  static bool _signingOut = false;

  static void _signOutLocally() {
    if (_signingOut) return;
    _signingOut = true;
    AuthHelper().clearUserData();
    final ctx = OneContext().context;
    if (ctx != null) {
      Navigator.of(ctx).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => Login()), (route) => false);
    }
    Future.delayed(const Duration(seconds: 2), () => _signingOut = false);
  }
}
