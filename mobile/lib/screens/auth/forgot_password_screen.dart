import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../providers/providers.dart';
import '../../site/ui.dart';
import '../../widgets/common.dart';
import 'auth_frame.dart';

/// Asks for the reset link. It opens the page of the web application, where the new password is chosen.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  String? _missing;
  String? _message;
  bool _done = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _missing = _email.text.trim().isEmpty ? 'Enter your e-mail address.' : null);
    if (_missing != null) return;
    try {
      final message = await ref.read(authRepositoryProvider).forgotPassword(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _message = message;
        _done = true;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _message = e.details);
    }
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        'Reset password',
        [
          if (!_done) ...[
            const Text('Enter your e-mail address. You will get a link to choose a new password.', style: TextStyle(color: Palette.ink2)),
            gap,
            AuthField('E-mail', _email, error: _missing, onSubmitted: _send),
            ActionButton(label: 'Send the link', onPressed: _send),
            const SizedBox(height: 8),
          ],
          TextButton(onPressed: () => context.pop(), child: const Text('Back to sign in')),
        ],
        message: _message,
        error: !_done,
      );
}
