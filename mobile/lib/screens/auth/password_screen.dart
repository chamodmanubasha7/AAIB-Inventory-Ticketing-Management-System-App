import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../site/ui.dart';
import '../../widgets/common.dart';
import 'auth_frame.dart';

/// A temporary password must be changed before anything else.
class PasswordScreen extends ConsumerStatefulWidget {
  const PasswordScreen({super.key});

  @override
  ConsumerState<PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends ConsumerState<PasswordScreen> {
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  Map<String, String> _errors = {};
  String? _message;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    try {
      await ref.read(authRepositoryProvider).changePassword(_current.text, _password.text, _repeat.text);
      await ref.read(authProvider.notifier).reload();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errors = e.errors;
        _message = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        'Change password',
        [
          const Text('You signed in with a temporary password. Choose your own to continue.', style: TextStyle(color: Palette.ink2)),
          gap,
          AuthField('Current password', _current, isPassword: true, error: _errors['current']),
          AuthField('New password', _password, isPassword: true, error: _errors['password'], hint: 'At least 10 characters with upper-case and lower-case letters and a number.'),
          AuthField('Repeat new password', _repeat, isPassword: true, error: _errors['password_confirm']),
          ActionButton(label: 'Change password', onPressed: _save),
          const SizedBox(height: 8),
          TextButton(onPressed: () => ref.read(authProvider.notifier).logout(), child: const Text('Log out')),
        ],
        message: _message,
        error: true,
      );
}
