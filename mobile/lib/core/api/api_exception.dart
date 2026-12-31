/// An answer of the server that is not a success, or no answer at all. [message] can be shown to the user.
class ApiException implements Exception {
  const ApiException(this.message, {this.status = 0, this.code = '', this.errors = const {}});

  final String message;

  /// HTTP status; 0 when the server could not be reached
  final int status;
  final String code;

  /// Field name -> what is wrong with it
  final Map<String, String> errors;

  bool get isSignedOut => status == 401 && code == 'signed_out';
  bool get needsNewPassword => code == 'password_change_required';

  /// The message together with the fields it is about
  String get details => errors.isEmpty ? message : errors.values.join('\n');

  @override
  String toString() => message;
}
