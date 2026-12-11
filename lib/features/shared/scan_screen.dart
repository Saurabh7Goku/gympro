import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../theme/app_theme.dart';
import '../../web/parts.dart';

/// Contents of the QR codes this app prints and reads.
abstract final class GymCode {
  static String poster(String gymId) => 'gympro:checkin:$gymId';
  static String member(String gymId, String memberId) => 'gympro:member:$gymId:$memberId';

  static bool isPoster(String raw, String gymId) => raw == poster(gymId);
  static String? memberIn(String raw, String gymId) {
    final start = 'gympro:member:$gymId:';
    return raw.startsWith(start) && raw.length > start.length ? raw.substring(start.length) : null;
  }
}

/// Calls [onCode] for each new code. Returning a message shows it and keeps
/// scanning; returning null closes the scanner.
class ScanScreen extends StatefulWidget implements FullPage {
  const ScanScreen({required this.title, required this.hint, required this.onCode, this.sample, super.key});
  final String title, hint;
  final Future<String?> Function(String raw) onCode;
  /// Lets the sample gym show the result without a printed code.
  final String? sample;
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _busy = false;
  String? _last, _message;

  Future<void> _read(String? raw) async {
    if (raw == null || _busy || raw == _last) return;
    _busy = true;
    _last = raw;
    HapticFeedback.mediumImpact();
    final out = await widget.onCode(raw);
    _busy = false;
    if (!mounted) return;
    if (out == null) return Navigator.pop(context);
    setState(() => _message = out);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: SafeArea(
          child: Column(children: [
            Expanded(
              child: kIsWeb
                  ? const Center(child: Padding(padding: EdgeInsets.all(Gap.xl), child: Text('Scanning works in the phone app.', textAlign: TextAlign.center)))
                  : MobileScanner(
                      onDetect: (c) => _read(c.barcodes.firstOrNull?.rawValue),
                      errorBuilder: (context, e) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Gap.xl),
                          child: Text(
                            e.errorCode == MobileScannerErrorCode.permissionDenied ? 'GymPro needs the camera to scan. Allow it in your phone settings, then open this again.' : 'The camera did not start. Close other camera apps and try again.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(Gap.page),
              child: Column(children: [
                Semantics(liveRegion: true, child: Text(_message ?? widget.hint, textAlign: TextAlign.center, style: context.t.titleMedium)),
                if (widget.sample != null) Padding(padding: const EdgeInsets.only(top: Gap.m), child: OutlinedButton(onPressed: () => _read(widget.sample), child: const Text('Use a sample code'))),
              ]),
            ),
          ]),
        ),
      );
}
