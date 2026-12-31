import '../core/utils/json.dart';

/// The signed-in user, as the server describes them. Hiding a button is only a convenience: the server checks every request.
class Session {
  const Session(this._data);

  final Json _data;

  Json get user => _data.object('user');
  int get userId => user.integer('id');
  String get name => user.text('full_name');
  bool get mustChangePassword => user.flag('must_change_password');
  Set<String> get permissions => _data.strings('permissions').toSet();
  Json get lists => _data.object('lists');
  Json get settings => _data.object('settings');

  /// NULL = every branch, otherwise the one branch the user belongs to
  String? get branchScope => _data.textOrNull('branchScope');

  bool can(String a, [String? b, String? c, String? d, String? e]) => canAny([a, ?b, ?c, ?d, ?e]);
  bool canAny(Iterable<String> any) => any.any(permissions.contains);
}
