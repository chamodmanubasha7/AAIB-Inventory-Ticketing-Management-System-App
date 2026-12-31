import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../utils/json.dart';
import 'api_exception.dart';

/// The only way to the server. Adds the token, and turns every failure into an [ApiException].
class ApiClient {
  ApiClient(String baseUrl, {HttpClientAdapter? adapter})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 60),
          headers: {'Accept': 'application/json'},
          // A redirect could carry the token to another address
          followRedirects: false,
          validateStatus: (_) => true,
        )) {
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final Dio _dio;
  String? token;

  /// Called when the server no longer accepts the token
  void Function()? onSignedOut;
  void Function()? onPasswordChangeRequired;

  Map<String, String> get authHeaders => {if (token != null) 'Authorization': 'Bearer $token'};

  String url(String path) => _dio.options.baseUrl + path;

  Future<Json> get(String path, [Map<String, Object?> query = const {}]) async =>
      (await _send('GET', path, query: {for (final e in query.entries) if (e.value != null && e.value != '') e.key: e.value})).object('data');

  /// Returns the message of the server
  Future<String> post(String path, [Json data = const {}]) async => (await _send('POST', path, data: data)).text('message');

  Future<String> put(String path, [Json data = const {}]) async => (await _send('PUT', path, data: data)).text('message');

  /// The whole answer, for calls that return data
  Future<Json> postForData(String path, Json data) async => (await _send('POST', path, data: data)).object('data');

  /// Sends a change as the forms of the website do: "PUT /assets/5", with field names such as "received[7]".
  /// Returns the whole answer: message and data.
  Future<Json> change(String target, List<(String, String)> values, [List<(String, XFile)> files = const []]) async {
    final [method, address] = target.split(' ');
    final path = address.substring(1);
    if (files.isEmpty) return _send(method, path, data: nested(values));
    final form = FormData();
    // PHP reads files only from POST
    form.fields.addAll([for (final (name, value) in values) MapEntry(name, value), if (method != 'POST') MapEntry('_method', method)]);
    for (final (name, f) in files) {
      form.files.add(MapEntry(name, MultipartFile.fromBytes(await f.readAsBytes(), filename: f.name)));
    }
    return _send('POST', path, data: form);
  }

  /// A file with the name the server gives it
  Future<(String, Uint8List)> download(String path) async {
    final Response<List<int>> r;
    try {
      r = await _dio.get<List<int>>(path, options: Options(responseType: ResponseType.bytes, headers: authHeaders, receiveTimeout: const Duration(minutes: 2)));
    } on DioException {
      throw const ApiException('The system cannot be reached. Check your connection and try again.');
    }
    final bytes = Uint8List.fromList(r.data ?? const []);
    if (r.statusCode != 200) {
      String? message;
      try {
        message = (jsonDecode(utf8.decode(bytes)) as Map)['message'] as String?;
      } on Object {
        // Not an answer of the application
      }
      throw ApiException(message ?? 'The file could not be loaded. Please try again.', status: r.statusCode ?? 0);
    }
    final header = r.headers.value('content-disposition') ?? '';
    final encoded = RegExp("filename\\*=UTF-8''([^;]+)", caseSensitive: false).firstMatch(header)?[1];
    final plain = RegExp('filename="?([^";]+)', caseSensitive: false).firstMatch(header);
    final name = encoded != null ? Uri.decodeComponent(encoded) : plain?.group(1) ?? 'download';
    // The name is only a name, never a path
    return (name.split(RegExp(r'[/\\]')).last, bytes);
  }

  Future<Json> _send(String method, String path, {Object? data, Map<String, Object?>? query}) async {
    final sentToken = token;
    final Response<dynamic> r;
    try {
      r = await _dio.request<dynamic>(path, data: data, queryParameters: query, options: Options(method: method, headers: authHeaders));
    } on DioException catch (e) {
      throw switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout =>
          const ApiException('The system takes too long to answer. Check your connection and try again.'),
        DioExceptionType.badCertificate => const ApiException('The connection to the server is not secure.'),
        _ => const ApiException('The system cannot be reached. Check your connection and try again.'),
      };
    }
    final status = r.statusCode ?? 0;
    final body = r.data is Map ? (r.data as Map).cast<String, dynamic>() : <String, dynamic>{};
    if (status >= 200 && status < 300 && body.flag('success')) return body;

    final error = ApiException(
      body.textOrNull('message') ?? 'The system is not available right now. Please try again in a moment.',
      status: status,
      code: body.text('code'),
      errors: body.object('errors').map((k, v) => MapEntry(k, v.toString())),
    );
    // An old answer must not sign out somebody who has signed in since
    if (error.isSignedOut && sentToken != null && sentToken == token) onSignedOut?.call();
    if (error.needsNewPassword) onPasswordChangeRequired?.call();
    throw error;
  }
}

/// {"received[5]": 1, "permissions[]": ...} as the nested values PHP reads from a form
Json nested(List<(String, String)> values) {
  final out = <String, dynamic>{};
  for (final (name, value) in values) {
    final keys = [name.split('[').first, for (final m in RegExp(r'\[([^\]]*)\]').allMatches(name)) m[1]!];
    var box = out;
    for (final (i, key) in keys.indexed) {
      final k = key.isEmpty ? '${box.length}' : key;
      if (i == keys.length - 1) {
        box[k] = value;
      } else {
        box = (box[k] ??= <String, dynamic>{}) as Map<String, dynamic>;
      }
    }
  }
  return out;
}
