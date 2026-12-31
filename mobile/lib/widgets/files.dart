import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/utils/files.dart';

const _images = {'jpg', 'jpeg', 'png', 'webp'};
const _documents = {'pdf', 'doc', 'docx', 'xls', 'xlsx', 'txt'};

/// What the server would refuse, told before the upload. The server checks again, also the content.
String? fileProblem(String name, int bytes) {
  final type = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  if (_images.contains(type)) return bytes > 5 * 1024 * 1024 ? '$name is larger than 5 MB.' : null;
  if (_documents.contains(type)) return bytes > 10 * 1024 * 1024 ? '$name is larger than 10 MB.' : null;
  return '$name: only pictures, PDF, Word, Excel and text files can be sent.';
}

/// Photographs and documents to send with a form
class FileInput extends StatelessWidget {
  const FileInput({required this.files, required this.onChanged, super.key});
  final List<XFile> files;
  final ValueChanged<List<XFile>> onChanged;

  Future<void> _add(BuildContext context, Future<List<XFile>> Function() pick) async {
    final List<XFile> picked;
    try {
      picked = await pick();
    } on Exception {
      if (context.mounted) tell(ScaffoldMessenger.of(context), 'The file could not be opened. Check the permissions of the application.', error: true);
      return;
    }
    final good = <XFile>[];
    final problems = <String>[];
    for (final f in picked) {
      final problem = fileProblem(f.name, await f.length());
      problem == null ? good.add(f) : problems.add(problem);
    }
    if (!context.mounted) return;
    if (problems.isNotEmpty) tell(ScaffoldMessenger.of(context), problems.join('\n'), error: true);
    if (good.isNotEmpty) onChanged([...files, ...good]);
  }

  Future<List<XFile>> _camera() async {
    final f = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
    return [?f];
  }

  Future<List<XFile>> _gallery() => ImagePicker().pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 85);

  Future<List<XFile>> _document() async =>
      [for (final f in await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: [..._documents])) f.xFile];

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, runSpacing: 4, children: [
          ActionChip(avatar: const Icon(Icons.photo_camera_outlined), label: const Text('Photo'), onPressed: () => _add(context, _camera)),
          ActionChip(avatar: const Icon(Icons.photo_library_outlined), label: const Text('Gallery'), onPressed: () => _add(context, _gallery)),
          ActionChip(avatar: const Icon(Icons.attach_file), label: const Text('Document'), onPressed: () => _add(context, _document)),
        ]),
        for (final f in files)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.insert_drive_file_outlined),
            title: Text(f.name, overflow: TextOverflow.ellipsis),
            trailing: IconButton(tooltip: 'Remove ${f.name}', icon: const Icon(Icons.close), onPressed: () => onChanged([...files]..remove(f))),
          ),
      ]);
}
