import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aaib_mobile/core/api/api_client.dart';
import 'package:aaib_mobile/core/auth/token_store.dart';
import 'package:aaib_mobile/core/utils/json.dart';
import 'package:dio/dio.dart';

/// Answers requests from a table instead of the network
class FakeServer implements HttpClientAdapter {
  final answers = <String, (int, Object)>{};
  final requests = <RequestOptions>[];

  /// Runs before an answer is given
  FutureOr<void> Function(RequestOptions)? before;

  void on(String call, Json data, {String message = ''}) => answers[call] = (200, {'success': true, 'message': message, 'data': data});
  void fail(String call, int status, String message, {String code = '', Json errors = const {}}) =>
      answers[call] = (status, {'success': false, 'message': message, 'code': code, 'errors': errors});

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancelled) async {
    requests.add(options);
    await before?.call(options);
    final answer = answers['${options.method} ${options.path}'];
    if (answer == null) throw DioException.connectionError(requestOptions: options, reason: 'no answer for ${options.method} ${options.path}');
    final text = answer.$2 is String ? answer.$2 as String : jsonEncode(answer.$2);
    return ResponseBody.fromString(text, answer.$1, headers: {
      'content-type': [answer.$2 is String ? 'text/html' : 'application/json'],
    });
  }

  @override
  void close({bool force = false}) {}

  ApiClient client() => ApiClient('http://test/api/v1/', adapter: this);
}

class MemoryTokenStore implements TokenStore {
  String? value;

  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async => value = token;
  @override
  Future<void> clear() async => value = null;
}

Json sessionData({List<String> permissions = const ['assets.catalogue', 'maintenance.request', 'requests.create', 'tickets.create'], bool mustChange = false}) => {
      'user': {'id': 5, 'full_name': 'Test Person', 'role_name': 'Staff', 'branch_name': 'Test Branch', 'must_change_password': mustChange},
      'permissions': permissions,
      'lists': {
        'ticketPriorities': ['low', 'medium', 'high', 'critical'],
        'requestUndecided': ['pending'],
        'ticketWaiting': {'information': 'Information'},
        'ticketStatuses': ['submitted', 'resolved'],
        'ticketOpen': ['submitted'],
      },
      'settings': {'org_name': 'Test Organisation', 'org_short_name': 'TEST', 'ticket_feedback_scale': '5', 'currency': 'LKR'},
    };
