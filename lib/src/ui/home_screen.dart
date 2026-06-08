import 'package:flutter/material.dart';

import '../services/app_services.dart';
import 'barcode_scanner_screen.dart';
import 'photo_scanner_screen.dart';
import 'widgets/scan_option_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.services,
    this.enableLiveScanner = true,
    this.enableImagePicker = true,
  });

  final AppServices services;
  final bool enableLiveScanner;
  final bool enableImagePicker;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Text(
              'AllerScan',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Scan products quickly and review ingredients with traffic-light safety feedback.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            ScanOptionCard(
              title: 'Barcode scan',
              description:
                  'Fast EAN-13 / UPC flow with product lookup abstraction and instant result.',
              icon: Icons.qr_code_scanner_rounded,
              buttonLabel: 'Open barcode scanner',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BarcodeScannerScreen(
                      services: services,
                      enableLiveScanner: enableLiveScanner,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            ScanOptionCard(
              title: 'Photo ingredient scan',
              description:
                  'Capture label photo, run OCR, then LLM extraction into main and trace ingredient lists.',
              icon: Icons.document_scanner_outlined,
              buttonLabel: 'Open photo scanner',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PhotoScannerScreen(
                      services: services,
                      enableImagePicker: enableImagePicker,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
