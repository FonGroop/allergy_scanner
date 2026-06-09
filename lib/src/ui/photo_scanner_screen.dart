import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../models/scan_models.dart';
import '../services/app_services.dart';
import '../services/ingredient_structuring_service.dart';
import '../services/ocr_service.dart';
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
  final ImageCropper _imageCropper = ImageCropper();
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

    final cropped = await _imageCropper.cropImage(
      sourcePath: image.path,
      compressFormat: ImageCompressFormat.jpg,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop ingredients',
          toolbarColor: const Color(0xFF1E9C75),
          toolbarWidgetColor: Colors.white,
          lockAspectRatio: false,
          hideBottomControls: false,
        ),
        IOSUiSettings(
          title: 'Crop ingredients',
          aspectRatioLockEnabled: false,
          resetAspectRatioEnabled: true,
        ),
      ],
    );
    if (!mounted || cropped == null) {
      return;
    }

    setState(() => _selectedImage = XFile(cropped.path));
  }

  Future<void> _process({bool useManualText = false}) async {
    if (_isProcessing) {
      return;
    }

    if (!useManualText && widget.enableImagePicker && _selectedImage == null) {
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final ocrText = useManualText
          ? _manualTextController.text
          : widget.enableImagePicker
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
                sourceLabel: useManualText
                    ? 'Manual ingredients'
                    : widget.enableImagePicker
                    ? 'Photo OCR: ${_selectedImage?.name ?? 'captured image'}'
                    : 'Manual OCR text demo',
              ),
              extraction: extraction,
              evaluation: evaluation,
            ),
          ),
        ),
      );
    } on OcrServiceException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      setState(() => _isProcessing = false);
    } on UnreadableIngredientsException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      setState(() => _isProcessing = false);
    } on LlmException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
      setState(() => _isProcessing = false);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo processing failed. Retake the photo or enter ingredients manually.'),
        ),
      );
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ingredient scanner')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Aim at the ingredients section, crop the photo, then run OCR and ingredient analysis.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: const Color(0xFF6B7280)),
          ),
          const SizedBox(height: 16),
          Container(
            height: 320,
            decoration: BoxDecoration(
              color: const Color(0xFF0E1B17),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Stack(
              children: [
                if (_selectedImage != null)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: Image.file(
                        File(_selectedImage!.path),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.45),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'Aim at: Ingredients / Skład',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          height: 150,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white70, width: 2),
                            color: Colors.black.withOpacity(0.12),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.document_scanner_outlined,
                              size: 52,
                              color: Colors.white.withOpacity(0.82),
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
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
                            label: Text(_selectedImage == null ? 'Open camera' : 'Retake'),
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
                            label: const Text('Gallery'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.enableImagePicker && _selectedImage != null) ...[
            const SizedBox(height: 12),
            Text(
              'Cropped image ready: ${_selectedImage!.name}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _isProcessing
                ? null
                : widget.enableImagePicker && _selectedImage == null
                ? null
                : () => _process(),
            icon: _isProcessing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.analytics_outlined),
            label: Text(_isProcessing ? 'Processing...' : 'Analyze captured ingredients'),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Manual fallback',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'If the label is blurry or damaged, paste or type the ingredient list here.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _manualTextController,
                    minLines: 4,
                    maxLines: 7,
                    decoration: const InputDecoration(
                      labelText: 'Ingredients text',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isProcessing ? null : () => _process(useManualText: true),
                    icon: const Icon(Icons.keyboard_alt_outlined),
                    label: const Text('Analyze typed ingredients'),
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
