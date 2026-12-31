import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/api/api_exception.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../../site/form.dart';
import '../../site/ui.dart';
import '../../widgets/common.dart';

/// Reads the asset number or serial number from a QR code or barcode. It can also be typed in.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _camera = MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates);
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  Json? _found;

  @override
  void dispose() {
    _camera.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _lookup(String code) async {
    final text = code.trim();
    if (_busy || _found != null || text.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final found = await ref.read(apiProvider).get('asset-lookup', {'code': text});
      if (!mounted) return;
      setState(() => _found = found);
      await _stopCamera();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.status == 404 ? '"$text" was not found, or it belongs to another branch.' : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// What was found is shown, whatever the camera does
  Future<void> _stopCamera() async {
    try {
      await _camera.stop();
    } on Exception catch (e) {
      debugPrint('Camera was not stopped: $e');
    }
  }

  void _again() {
    setState(() {
      _found = null;
      _error = null;
      _code.clear();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Scan equipment')), body: _found == null ? _scanner() : _result(_found!));

  Widget _scanner() => Column(children: [
        Expanded(
          child: MobileScanner(
            controller: _camera,
            onDetect: (capture) {
              final value = capture.barcodes.firstOrNull?.rawValue;
              if (value != null) _lookup(value);
            },
            errorBuilder: (_, e) => MessageView(
              icon: Icons.no_photography_outlined,
              text: e.errorCode == MobileScannerErrorCode.permissionDenied ? 'The camera is not allowed. Allow it in the settings of the phone, or enter the number below.' : 'The camera cannot be used. Enter the number below.',
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Semantics(liveRegion: true, child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)))),
              TextField(
                key: const Key('code'),
                controller: _code,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: _lookup,
                decoration: InputDecoration(
                  labelText: 'Asset number or serial number',
                  suffixIcon: _busy ? const Padding(padding: EdgeInsets.all(12), child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))) : IconButton(tooltip: 'Find', icon: bi_('search'), onPressed: () => _lookup(_code.text)),
                ),
              ),
            ]),
          ),
        ),
      ]);

  Widget _result(Json found) {
    final a = found.object('a');
    final id = a.integer('id');
    final session = ref.watch(sessionProvider);
    return ListView(padding: const EdgeInsets.fromLTRB(14, 18, 14, 28), children: [
      Text(a.text('name'), style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      inline([a['asset_code'], status(a['status'])]),
      const SizedBox(height: 14),
      Wrap(spacing: 8, runSpacing: 8, children: [
        if (found.flag('full')) go('assets/$id', 'Open the record', look: ButtonLook.primary),
        if (found.flag('requestable')) go('requests/create?asset=$id', 'Request', icon: 'hand-index-thumb', look: ButtonLook.primary),
        if (session.can('tickets.create')) go('tickets/create?asset=$id', 'Report problem', icon: 'ticket-detailed'),
        if (session.can('maintenance.request')) go('maintenance/requests/create?asset=$id', 'Request maintenance', icon: 'tools'),
        TextButton(onPressed: _again, child: const Text('Scan another')),
      ]),
      const SizedBox(height: 18),
      panel('Details', [
        body(facts({
          'Condition': label(a['asset_condition']), 'Category': a['category_name'], 'Model': '${a.text('manufacturer')} ${a.text('model')}'.trim(), 'Serial number': a['serial_number'], 'Branch': a['branch_name'],
          'Held by': found.flag('mine') ? 'You' : a['holder_name'], if (!blank(a['warranty_expiry'])) 'Warranty until': date(a['warranty_expiry']),
        })),
      ]),
    ]);
  }
}
