import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/scan_models.dart';
import '../services/app_services.dart';
import 'photo_scanner_screen.dart';
import 'result_screen.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({
    super.key,
    required this.services,
    this.enableLiveScanner = true,
    this.enableImagePicker = true,
  });

  final AppServices services;
  final bool enableLiveScanner;
  final bool enableImagePicker;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final TextEditingController _manualCodeController = TextEditingController(
    text: '5900820000011',
  );
  late final MobileScannerController _scannerController;

  bool _isProcessing = false;
  bool _lockScan = false;
  BarcodeLookupResult? _lastLookup;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      formats: const [BarcodeFormat.ean13, BarcodeFormat.upcA, BarcodeFormat.upcE],
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _manualCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleCode(String code) async {
    if (_isProcessing || _lockScan) {
      return;
    }

    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      return;
    }

    setState(() {
      _isProcessing = true;
      _lockScan = true;
      _lastLookup = null;
    });

    BarcodeLookupResult lookup;
    try {
      lookup = await widget.services.barcodeLookupService.lookupByBarcode(trimmed);
    } catch (_) {
      lookup = BarcodeLookupResult(
        barcode: trimmed,
        status: BarcodeLookupStatus.failed,
        extraction: const IngredientExtraction(
          mainIngredients: [],
          traceIngredients: [],
        ),
        message:
            'Barcode lookup failed. Continue with ingredient scanning instead.',
      );
    }
    if (!mounted) {
      return;
    }

    if (lookup.isFound) {
      final evaluation = widget.services.safetyEvaluationService.evaluate(
        lookup.extraction,
      );

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            result: ScanResultData(
              context: ScanContext(
                sourceType: ScanSourceType.barcode,
                sourceLabel: 'Barcode: $trimmed',
                productName: lookup.productName,
              ),
              extraction: lookup.extraction,
              evaluation: evaluation,
            ),
          ),
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = false;
      _lockScan = false;
      _lastLookup = lookup;
    });
  }

  Future<void> _openIngredientFallback() async {
    // Stop the barcode scanner camera before launching the photo-based
    // ingredient scanner to prevent Android camera resource conflicts.
    // When both are alive simultaneously, MobileScannerController tries to
    // reinitialize ML Kit / TFLite on app-resume, causing frame drops and
    // camera session churn ("Skipped N frames" / camera availability logs).
    try {
      await _scannerController.stop();
    } catch (_) {
      // Best-effort: proceed even if stop() throws.
    }

    if (!mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoScannerScreen(
          services: widget.services,
          enableImagePicker: widget.enableImagePicker,
        ),
      ),
    );

    // Restart the scanner when the user returns from ingredient scanning.
    if (mounted) {
      try {
        await _scannerController.start();
      } catch (_) {
        // Best-effort: the user can still use the manual barcode field.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Barcode scanner')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Start with the barcode. If the product is missing, continue with ingredient scanning.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: SizedBox(
              height: 320,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: widget.enableLiveScanner
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: _scannerController,
                            onDetect: (capture) {
                              final code = capture.barcodes.isNotEmpty
                                  ? capture.barcodes.first.rawValue
                                  : null;
                              if (code != null) {
                                _handleCode(code);
                              }
                            },
                          ),
                          const _BarcodeOverlay(),
                          if (_isProcessing)
                            Container(
                              color: Colors.black45,
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                        ],
                      )
                    : const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text(
                            'Live scanner disabled. Use the demo code field below.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Aim at an EAN-13 or UPC barcode and hold steady until the product is found.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _manualCodeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Barcode number'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _isProcessing
                ? null
                : () => _handleCode(_manualCodeController.text),
            child: Text(_isProcessing ? 'Looking up product...' : 'Use code'),
          ),
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFF5FBF8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _lastLookup?.message ?? 'Need the ingredients section instead?',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openIngredientFallback,
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: const Text('Scan ingredients instead'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarcodeOverlay extends StatelessWidget {
  const _BarcodeOverlay();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.35),
              Colors.transparent,
              Colors.black.withOpacity(0.45),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Text(
                'Align the barcode inside the frame',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                height: 140,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white70, width: 2),
                ),
                child: const Align(
                  alignment: Alignment.center,
                  child: Divider(
                    color: Colors.white70,
                    thickness: 2,
                    indent: 24,
                    endIndent: 24,
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
