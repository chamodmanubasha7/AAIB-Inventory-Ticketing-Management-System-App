import 'package:material_ui/material_ui.dart';

import '../../site/menu.dart';
import '../../site/ui.dart';

/// The frame of the sign-in pages of the website: sign and name, then the form
class AuthFrame extends StatelessWidget {
  const AuthFrame(this.title, this.children, {this.message, this.error = false, super.key});
  final String title;
  final List<Widget> children;
  final String? message;
  final bool error;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Row(spacing: 12, children: [
                    BrandMark(size: 42),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('AAIB', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 1.15 * rem, height: 1.25)),
                        Text('Inventory & Ticketing', style: TextStyle(color: Palette.ink2, fontSize: .8 * rem)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 36),
                  Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
                  const SizedBox(height: 16),
                  if (message != null) Semantics(liveRegion: true, child: alert(error ? 'bad' : 'info', message!, icon: error ? 'exclamation-circle' : 'info-circle')),
                  ...children,
                ]),
              ),
            ),
          ),
        ),
      );
}

/// Name above the field, as on the website
class AuthField extends StatelessWidget {
  const AuthField(this.text, this.controller, {this.isPassword = false, this.hint, this.error, this.fieldKey, this.autofill, this.action, this.onSubmitted, this.trailing, super.key});
  final String text;
  final TextEditingController controller;
  final bool isPassword;
  final String? hint;
  final String? error;
  final Key? fieldKey;
  final String? autofill;
  final TextInputAction? action;
  final VoidCallback? onSubmitted;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 5, children: [
          Text(text, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: .84 * rem)),
          Semantics(
            label: text,
            child: TextField(
              key: fieldKey,
              controller: controller,
              obscureText: isPassword,
              autocorrect: false,
              enableSuggestions: !isPassword,
              textInputAction: action,
              keyboardType: isPassword ? null : TextInputType.emailAddress,
              autofillHints: [?autofill],
              onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
              decoration: InputDecoration(errorText: error, helperText: hint, suffixIcon: trailing),
            ),
          ),
        ]),
      );
}
