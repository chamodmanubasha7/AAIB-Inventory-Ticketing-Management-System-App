import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'router.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final problem = AppConfig.problem();
  if (problem != null) {
    runApp(MaterialApp(home: Scaffold(body: MessageView(icon: Icons.lock_outline, text: problem))));
    return;
  }
  // The user decides when to try again; no hidden repeats in the background
  runApp(ProviderScope(retry: (_, _) => null, child: const AaibApp()));
}

class AaibApp extends ConsumerWidget {
  const AaibApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
        title: 'AAIB Inventory',
        theme: appTheme(),
        routerConfig: ref.watch(routerProvider),
      );
}
