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
      appBar: AppBar(title: const Text('Photo scanner')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step 1: Capture ingredient label',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Take or select a photo of the ingredients section. The app then runs OCR + LLM extraction into main and trace ingredients.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  if (widget.enableImagePicker) ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera),
                            label: const Text('Take photo'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Choose photo'),
                          ),
                        ),
                      ],
                    ),
                    if (_selectedImage != null) ...[
                      const SizedBox(height: 10),
                      Text('Selected: ${_selectedImage!.name}'),
                    ],
                  ] else ...[
                    TextField(
                      controller: _manualTextController,
                      minLines: 3,
                      maxLines: 6,
                      decoration: const InputDecoration(
                        labelText: 'Demo OCR output text',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
