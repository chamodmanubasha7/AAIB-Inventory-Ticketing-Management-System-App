import 'package:material_ui/material_ui.dart';

import '../core/api/api_exception.dart';

const gap = SizedBox(height: 16);

/// Nothing to show, or something went wrong
class MessageView extends StatelessWidget {
  const MessageView({required this.icon, required this.text, this.onRetry, super.key});

  factory MessageView.error(Object error, VoidCallback onRetry) {
    final e = error is ApiException ? error : null;
    return MessageView(icon: e?.status == 0 ? Icons.cloud_off_outlined : Icons.error_outline, text: e?.message ?? 'Something went wrong. Please try again.', onRetry: onRetry);
  }

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[const SizedBox(height: 16), OutlinedButton(onPressed: onRetry, child: const Text('Try again'))],
          ]),
        ),
      );
}

/// A button that cannot be pressed twice while it works
class ActionButton extends StatefulWidget {
  const ActionButton({required this.label, required this.onPressed, this.icon, this.outlined = false, super.key});
  final String label;
  final IconData? icon;
  final bool outlined;
  final Future<void> Function() onPressed;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final icon = _busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : (widget.icon == null ? null : Icon(widget.icon));
    final press = _busy ? null : _run;
    return widget.outlined
        ? OutlinedButton.icon(onPressed: press, icon: icon, label: Text(widget.label))
        : FilledButton.icon(onPressed: press, icon: icon, label: Text(widget.label));
  }
}
