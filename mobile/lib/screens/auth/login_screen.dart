import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../site/ui.dart';
import '../../widgets/common.dart';
import 'auth_frame.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  Map<String, String> _missing = {};
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _error = null;
      _missing = {if (_email.text.trim().isEmpty) 'email': 'Enter your e-mail address.', if (_password.text.isEmpty) 'password': 'Enter your password.'};
    });
    if (_missing.isNotEmpty) return;
    try {
      await ref.read(authProvider.notifier).login(_email.text.trim(), _password.text);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.details);
    }
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
        'Sign in',
        [
          AutofillGroup(
            child: Column(children: [
              AuthField('E-mail', _email, fieldKey: const Key('email'), error: _missing['email'], autofill: AutofillHints.username, action: TextInputAction.next),
              AuthField(
                'Password', _password,
                fieldKey: const Key('password'), isPassword: _hidden, error: _missing['password'], autofill: AutofillHints.password, onSubmitted: _login,
                trailing: IconButton(tooltip: _hidden ? 'Show the password' : 'Hide the password', icon: bi_(_hidden ? 'eye' : 'eye-slash'), onPressed: () => setState(() => _hidden = !_hidden)),
              ),
            ]),
          ),
          ActionButton(label: 'Sign in', onPressed: _login),
          const SizedBox(height: 8),
          TextButton(onPressed: () => context.push('/forgot-password'), child: const Text('Forgot your password?')),
        ],
        message: _error ?? ref.watch(authProvider).message,
        error: true,
      );
}
