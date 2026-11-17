import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/scan_failure.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import 'scan_view_model.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key, this.enableLiveScanner = true});

  final bool enableLiveScanner;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final TextEditingController _controller = TextEditingController();
  late final MobileScannerController _scannerController;
  bool _scanLocked = false;
  bool _scannerPausedAfterDetection = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      formats: const [
        BarcodeFormat.ean8,
        BarcodeFormat.ean13,
        BarcodeFormat.upcA,
        BarcodeFormat.upcE,
      ],
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewModel = context.watch<ScanViewModel>();
    final lookupUnavailable =
        context.watch<AppViewModel>().hasDeviceHistory &&
        (viewModel.error == ScanFailureKind.networkUnavailable ||
            viewModel.error == ScanFailureKind.scanTimeout);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.text('barcodeTitle')),
        actions: [
          if (widget.enableLiveScanner)
            IconButton(
              onPressed: _scannerController.toggleTorch,
              tooltip: l10n.text('torch'),
              icon: const Icon(Icons.flashlight_on_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l10n.text('barcodeGuidance')),
          const SizedBox(height: 14),
          AspectRatio(
            aspectRatio: 1.2,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: ColoredBox(
                color: const Color(0xFF101828),
                child: widget.enableLiveScanner
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: _scannerController,
                            onDetect: (capture) {
                              final code =
                                  capture.barcodes.firstOrNull?.rawValue;
                              if (code != null) {
                                _submit(code, fromCamera: true);
                              }
                            },
                          ),
                          Center(
                            child: Container(
                              width: 280,
                              height: 130,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          ),
                          if (viewModel.state == ScanLoadState.processing)
                            const ColoredBox(
                              color: Color(0x66000000),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                        ],
                      )
                    : const Center(
                        child: Icon(
                          Icons.qr_code_scanner,
                          size: 80,
                          color: Colors.white54,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.text('barcodeNumber')),
          ),
          if (viewModel.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.text(
                  lookupUnavailable
                      ? 'barcodeNeedsInternet'
                      : viewModel.error!.name,
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            key: const ValueKey('submit-barcode'),
            onPressed: viewModel.state == ScanLoadState.processing
                ? null
                : () => _submit(_controller.text),
            child: Text(
              viewModel.state == ScanLoadState.processing
                  ? l10n.text('processing')
                  : l10n.text(lookupUnavailable ? 'retry' : 'useCode'),
            ),
          ),
          if (_scannerPausedAfterDetection &&
              viewModel.state == ScanLoadState.failure) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('restart-barcode-scanner'),
              onPressed: _restartScanner,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.text('scanAgain')),
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.pushReplacement('/scan/ingredients'),
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(l10n.text('ingredientsInstead')),
          ),
        ],
      ),
    );
  }

  Future<void> _submit(String code, {bool fromCamera = false}) async {
    if (_scanLocked) return;
    _scanLocked = true;
    _controller.text = code;
    final app = context.read<AppViewModel>();
    final owner = app.deviceOwner;
    final scan = context.read<ScanViewModel>();
    if (fromCamera && widget.enableLiveScanner) {
      try {
        await _scannerController.stop().timeout(const Duration(seconds: 2));
      } catch (_) {
        // The controller may already be stopping after the detection callback.
      }
      if (mounted) {
        setState(() => _scannerPausedAfterDetection = true);
      }
    }
    if (!mounted) {
      _scanLocked = false;
      return;
    }
    final result = await scan.analyzeBarcode(code, app.locale.languageCode);
    _scanLocked = false;
    if (!mounted || result == null || !app.isCurrentDeviceOwner(owner)) return;
    app.acceptScanResult(result);
    if (mounted) context.pushReplacement('/result', extra: result);
  }

  Future<void> _restartScanner() async {
    if (_scanLocked) return;
    context.read<ScanViewModel>().reset();
    setState(() => _scannerPausedAfterDetection = false);
    try {
      await _scannerController.start().timeout(const Duration(seconds: 2));
    } catch (_) {
      if (mounted) {
        setState(() => _scannerPausedAfterDetection = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.text('permissionDenied'))),
        );
      }
    }
  }
}
