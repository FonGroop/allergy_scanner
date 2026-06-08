import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_models.dart';
import '../services/app_services.dart';
import 'result_screen.dart';

class PhotoScannerScreen extends StatefulWidget {
  const PhotoScannerScreen({
    super.key,
    required this.services,
    this.enableImagePicker = true,
  });

  final AppServices services;
  final bool enableImagePicker;

  @override
  State<PhotoScannerScreen> createState() => _PhotoScannerScreenState();
}

class _PhotoScannerScreenState extends State<PhotoScannerScreen> {
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _manualTextController = TextEditingController(
    text:
        'Ingredients: oats, sunflower oil, salt. May contain traces of milk and peanuts.',
  );

  XFile? _selectedImage;
  bool _isProcessing = false;

  @override
  void dispose() {
    _manualTextController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    if (!widget.enableImagePicker) {
      return;
    }

    final image = await _imagePicker.pickImage(source: source);
    if (image == null || !mounted) {
      return;
    }
    setState(() => _selectedImage = image);
  }

  Future<void> _process() async {
    if (_isProcessing) {
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final ocrText = widget.enableImagePicker
          ? await widget.services.ocrService.extractText(_selectedImage?.path ?? '')
          : _manualTextController.text;
      final extraction = await widget.services.ingredientStructuringService
          .structure(ocrText);
      final evaluation = widget.services.safetyEvaluationService.evaluate(extraction);

      if (!mounted) {
        return;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(
            result: ScanResultData(
              context: ScanContext(
                sourceType: ScanSourceType.photo,
                sourceLabel: widget.enableImagePicker
                    ? 'Photo OCR: ${_selectedImage?.name ?? 'captured image'}'
                    : 'Manual OCR text demo',
              ),
              extraction: extraction,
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
        const SnackBar(content: Text('Photo processing failed. Please try again.')),
      );
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Label')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Capture ingredients or select a photo from gallery to run OCR + LLM extraction.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF6B7280)),
          ),
          const SizedBox(height: 16),
          Container(
            height: 280,
            decoration: BoxDecoration(
              color: const Color(0xFF0E1B17),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white24, width: 2),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.document_scanner_outlined,
                          size: 48,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.24),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(26),
                      bottomRight: Radius.circular(26),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: widget.enableImagePicker
                              ? () => _pickImage(ImageSource.camera)
                              : null,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Open camera'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                          ),
                          onPressed: widget.enableImagePicker
                              ? () => _pickImage(ImageSource.gallery)
                              : null,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Select from Gallery'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (widget.enableImagePicker && _selectedImage != null) ...[
            const SizedBox(height: 12),
            Text(
              'Selected image: ${_selectedImage!.name}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (!widget.enableImagePicker) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _manualTextController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Demo OCR output text'),
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _isProcessing
                ? null
                : widget.enableImagePicker && _selectedImage == null
                ? null
                : _process,
            icon: _isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.analytics_outlined),
            label: Text(_isProcessing ? 'Processing...' : 'Analyze ingredients'),
          ),
        ],
      ),
    );
  }
}
