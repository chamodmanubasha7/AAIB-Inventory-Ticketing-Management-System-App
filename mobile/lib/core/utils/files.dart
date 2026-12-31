import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/api_exception.dart';

/// Short message at the bottom of the screen

void tell(ScaffoldMessengerState messenger, String text, {bool error = false}) {
  final colors = Theme.of(messenger.context).colorScheme;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text, style: error ? TextStyle(color: colors.onErrorContainer) : null), backgroundColor: error ? colors.errorContainer : null));
}

/// Loads a file with the sign-in of the user. The phone then asks where it should be kept.
Future<void> saveFromServer(ScaffoldMessengerState messenger, ApiClient api, String path) async {
  try {
    final (name, bytes) = await api.download(path);
    if (await FilePicker.saveFile(fileName: name, bytes: bytes) != null) tell(messenger, '$name was saved.');
  } on ApiException catch (e) {
    tell(messenger, e.message, error: true);
  } on Exception {
    tell(messenger, 'The file could not be saved.', error: true);
  }
}

Future<bool> confirm(BuildContext context, String question, String button) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(button)),
        ],
      ),
    ) ??
    false;
