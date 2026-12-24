import 'dart:convert';
import 'dart:typed_data';

import 'package:aquarius/core/storage/local_storage_service.dart';
import 'package:aquarius/core/storage/secure_token_storage.dart';
import 'package:dio/dio.dart';

class InMemoryKeyValueStorage implements KeyValueStorage {
  final Map<String, Object> _store = {};

  @override
  Future<void> clearKeys(Iterable<String> keys) async {
    for (final k in keys) {
      _store.remove(k);
    }
  }

  @override
  Future<bool?> getBool(String key) async => _store[key] as bool?;

  @override
  Future<int?> getInt(String key) async => _store[key] as int?;

  @override
  Future<String?> getString(String key) async => _store[key] as String?;

  @override
  Future<void> remove(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _store[key] = value;
  }

  @override
  Future<void> setInt(String key, int value) async {
    _store[key] = value;
  }

  @override
  Future<void> setString(String key, String value) async {
    _store[key] = value;
  }
}

class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<void> deleteToken() async {
    _token = null;
  }

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token.trim();
  }
}

typedef MockHandler = Future<ResponseBody> Function(RequestOptions options);

class MockDioAdapter implements HttpClientAdapter {
  MockDioAdapter(this.handler);

  final MockHandler handler;
  final List<RequestOptions> recordedRequests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    recordedRequests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}

  static ResponseBody jsonBody(Object payload, {int statusCode = 200}) {
    final encoded = utf8.encode(jsonEncode(payload));
    return ResponseBody.fromBytes(
      encoded,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}
