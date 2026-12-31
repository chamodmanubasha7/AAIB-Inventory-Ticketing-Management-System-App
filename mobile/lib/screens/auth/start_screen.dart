import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

/// Shown while the stored sign-in is checked, and when the server cannot be reached
class StartScreen extends ConsumerWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    if (auth.status != AuthStatus.unreachable) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(child: MessageView(icon: Icons.cloud_off_outlined, text: auth.message ?? '', onRetry: () => ref.read(authProvider.notifier).start())),
          TextButton(onPressed: () => ref.read(authProvider.notifier).logout(), child: const Text('Sign in with another account')),
          const SizedBox(height: 16),
        ]),
      ),
    );
  }
}
