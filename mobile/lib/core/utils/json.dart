typedef Json = Map<String, dynamic>;

/// Reads values of an API answer. The API sends some numbers as text and leaves out what the user may not see.
extension JsonRead on Json {
  String text(String key) => this[key]?.toString() ?? '';

  String? textOrNull(String key) => text(key).isEmpty ? null : text(key);

  int integer(String key) => switch (this[key]) { final num n => n.toInt(), final String s => int.tryParse(s) ?? 0, _ => 0 };

  bool flag(String key) => switch (this[key]) { final bool b => b, final num n => n != 0, final String s => s == '1' || s == 'true', _ => false };

  /// PHP sends an empty object as `[]`.
  Json object(String key) => switch (this[key]) { final Map<dynamic, dynamic> m => m.cast<String, dynamic>(), _ => <String, dynamic>{} };

  List<Json> list(String key) => switch (this[key]) {
        final List<dynamic> l => [for (final e in l) if (e is Map) e.cast<String, dynamic>()],
        _ => const [],
      };

  List<String> strings(String key) => switch (this[key]) { final List<dynamic> l => [for (final e in l) e.toString()], _ => const [] };
}
