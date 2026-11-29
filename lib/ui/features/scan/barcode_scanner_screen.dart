import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/scan_failure.dart';
import '../../app_view_model.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/checking_for_banner.dart';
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
    final processing = viewModel.state == ScanLoadState.processing;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.text('barcodeTitle')),
        actions: [
          if (widget.enableLiveScanner)
            ValueListenableBuilder(
              valueListenable: _scannerController,
              builder: (context, state, _) {
                if (!state.isRunning ||
                    state.torchState == TorchState.unavailable) {
                  return const SizedBox.shrink();
                }
                final lightOn = state.torchState == TorchState.on;
                return IconButton(
                  onPressed: processing ? null : _scannerController.toggleTorch,
                  tooltip: l10n.text(lightOn ? 'turnTorchOff' : 'turnTorchOn'),
                  icon: Icon(
                    lightOn
                        ? Icons.flashlight_off
                        : Icons.flashlight_on_outlined,
                  ),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: AppTheme.pageInsets(context, top: 12),
          children: [
            const CheckingForBanner(),
            if (widget.enableLiveScanner) ...[
              _cameraPreview(),
              const SizedBox(height: 22),
            ],
            if (processing) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
            ],
            Text(
              l10n.text('manualBarcode'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              readOnly: processing,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              onSubmitted: processing ? null : _submit,
              decoration: InputDecoration(
                labelText: l10n.text('barcodeNumber'),
                prefixIcon: const Icon(Icons.barcode_reader),
              ),
            ),
            if (viewModel.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.text(
                      lookupUnavailable
                          ? 'barcodeNeedsInternet'
                          : viewModel.error!.name,
                    ),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('submit-barcode'),
              onPressed: processing ? null : () => _submit(_controller.text),
              child: Text(
                l10n.text(
                  processing
                      ? 'processing'
                      : (lookupUnavailable ? 'retry' : 'useCode'),
                ),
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
            const Divider(height: 28),
            OutlinedButton.icon(
              onPressed: () => context.pushReplacement('/scan/ingredients'),
              icon: const Icon(Icons.document_scanner_outlined),
              label: Text(l10n.text('ingredientsInstead')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cameraPreview() => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: SizedBox(
      height: 240,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final window = Rect.fromCenter(
            center: size.center(Offset.zero),
            width: size.width * 0.8,
            height: 104,
          );
          return MobileScanner(
            controller: _scannerController,
            scanWindow: window,
            tapToFocus: true,
            overlayBuilder: (_, _) => IgnorePointer(
              child: ScanWindowOverlay(
                controller: _scannerController,
                scanWindow: window,
                color: AppTheme.viewfinder.withValues(alpha: 0.65),
                borderColor: AppTheme.scanMint,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            errorBuilder: (context, error) => ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainer,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    context.l10n.text(
                      error.errorCode == MobileScannerErrorCode.permissionDenied
                          ? 'barcodeCameraPermission'
                          : 'barcodeCameraUnavailable',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            onDetect: (capture) {
              final code = capture.barcodes.firstOrNull?.rawValue;
              if (code != null) _submit(code, fromCamera: true);
            },
          );
        },
      ),
    ),
  );

  Future<void> _submit(String code, {bool fromCamera = false}) async {
    if (_scanLocked) return;
    _scanLocked = true;
    FocusScope.of(context).unfocus();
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
          SnackBar(
            content: Text(context.l10n.text('barcodeCameraUnavailable')),
          ),
        );
      }
    }
  }
}
