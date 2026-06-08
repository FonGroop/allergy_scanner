import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/scan_models.dart';
import '../services/app_services.dart';
import 'result_screen.dart';

class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({
    super.key,
    required this.services,
    this.enableLiveScanner = true,
  });

  final AppServices services;
  final bool enableLiveScanner;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final TextEditingController _manualCodeController = TextEditingController(
    text: '5900820000011',
  );
  bool _isProcessing = false;
  bool _lockScan = false;

  @override
  void dispose() {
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
    });

    try {
      final lookup = await widget.services.barcodeLookupService.lookupByBarcode(
        trimmed,
      );
      final evaluation = widget.services.safetyEvaluationService.evaluate(
        lookup.extraction,
      );

      if (!mounted) {
        return;
      }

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
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not process barcode. Try again.')),
      );
      setState(() {
        _isProcessing = false;
        _lockScan = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Barcode scanner')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: SizedBox(
              height: 280,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: widget.enableLiveScanner
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            onDetect: (capture) {
                              final code = capture.barcodes.isNotEmpty
                                  ? capture.barcodes.first.rawValue
                                  : null;
                              if (code != null) {
                                _handleCode(code);
                              }
                            },
                          ),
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
            'Point the camera at an EAN-13 or UPC barcode. You can also test with a manual code.',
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
            child: Text(_isProcessing ? 'Processing...' : 'Use code'),
          ),
        ],
      ),
    );
  }
}
