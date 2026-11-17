import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/allergy_models.dart';
import '../../../domain/models/scan_failure.dart';
import '../../../data/services/scan_failure_mapper.dart';
import '../../../data/services/image_presentation_service.dart';
import '../../../domain/repositories/repositories.dart';
import '../../app_view_model.dart';
import '../../core/localization/app_localizations.dart';
import 'scan_view_model.dart';

enum IngredientImageStage { idle, selectingImage, croppingImage, readingImage }

typedef PickIngredientImage = Future<XFile?> Function(ImageSource source);
typedef CropIngredientImage = Future<CroppedFile?> Function(String sourcePath);

class IngredientScannerScreen extends StatefulWidget {
  const IngredientScannerScreen({
    super.key,
    required this.ocrService,
    this.enableImagePicker = true,
    this.pickImage,
    this.cropImage,
    this.prepareCrop,
    this.ocrTimeout = const Duration(seconds: 30),
  });

  final OcrService ocrService;
  final Duration ocrTimeout;
  final bool enableImagePicker;
  final PickIngredientImage? pickImage;
  final CropIngredientImage? cropImage;
  final Future<void> Function()? prepareCrop;

  @override
  State<IngredientScannerScreen> createState() =>
      _IngredientScannerScreenState();
}

class _IngredientScannerScreenState extends State<IngredientScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final ImageCropper _cropper = ImageCropper();
  final TextEditingController _textController = TextEditingController();
  bool _confirmedComplete = false;
  IngredientImageStage _stage = IngredientImageStage.idle;
  bool get _readingImage => _stage != IngredientImageStage.idle;
  int _attempt = 0;
  final FocusNode _textFocus = FocusNode();
  String? _ocrEngine;
  String? _error;
  ScanSource _source = ScanSource.manual;

  @override
  void dispose() {
    _attempt++;
    _textFocus.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scan = context.watch<ScanViewModel>();
    final busy = _readingImage || scan.state == ScanLoadState.processing;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('labelTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFF101828),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              children: [
                Center(
                  child: Container(
                    width: 280,
                    height: 130,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white70, width: 2),
                    ),
                    child: const Icon(
                      Icons.document_scanner_outlined,
                      size: 54,
                      color: Colors.white70,
                    ),
                  ),
                ),
                if (_readingImage)
                  const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
          if (_readingImage || scan.state == ScanLoadState.processing)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                l10n.text(_readingImage ? _stage.name : 'analyzingLabel'),
                key: const ValueKey('ingredient-stage'),
              ),
            ),
          if (_stage == IngredientImageStage.readingImage)
            TextButton(
              key: const ValueKey('cancel-ocr'),
              onPressed: () {
                _attempt++;
                setState(() => _stage = IngredientImageStage.idle);
                _textFocus.requestFocus();
              },
              child: Text(l10n.text('cancelReading')),
            ),
          const SizedBox(height: 12),
          if (widget.enableImagePicker)
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('take-label-photo'),
                    onPressed: busy ? null : () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: Text(l10n.text('takePhoto')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('choose-label-photo'),
                    onPressed: busy ? null : () => _pick(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.text('gallery')),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  _textController.text.isEmpty
                      ? l10n.text('manualEntry')
                      : l10n.text('ocrReview'),
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (_ocrEngine != null) Chip(label: Text(_ocrEngine!)),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('ingredient-text'),
            controller: _textController,
            focusNode: _textFocus,
            readOnly: busy,
            minLines: 7,
            maxLines: 14,
            onChanged: (_) => setState(() {
              _source = _ocrEngine == null
                  ? ScanSource.manual
                  : ScanSource.labelOcr;
              _confirmedComplete = false;
            }),
            decoration: InputDecoration(
              hintText: l10n.text('ingredientsHint'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            key: const ValueKey('complete-label-confirmation'),
            value: _confirmedComplete,
            contentPadding: EdgeInsets.zero,
            onChanged: busy
                ? null
                : (value) =>
                      setState(() => _confirmedComplete = value ?? false),
            title: Text(l10n.text('completeConfirm')),
          ),
          if (_error != null || scan.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                l10n.text(_error ?? scan.error!.name),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          FilledButton.icon(
            key: const ValueKey('analyze-ingredients'),
            onPressed: busy || _textController.text.trim().isEmpty
                ? null
                : _analyze,
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(busy ? l10n.text('processing') : l10n.text('analyze')),
          ),
        ],
      ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    if (_readingImage ||
        context.read<ScanViewModel>().state == ScanLoadState.processing) {
      return;
    }
    final title = context.l10n.text('labelTitle');
    final doneTitle = context.l10n.text('done');
    final cancelTitle = context.l10n.text('cancel');
    final attempt = ++_attempt;
    final stopwatch = Stopwatch()..start();
    bool isCurrent() => mounted && attempt == _attempt;
    void stage(IngredientImageStage value) {
      if (!isCurrent()) return;
      if (kDebugMode) {
        debugPrint(
          'Label scan: ${value.name} at ${stopwatch.elapsedMilliseconds} ms',
        );
      }
      setState(() => _stage = value);
    }

    stage(IngredientImageStage.selectingImage);
    setState(() => _error = null);
    XFile? original;
    CroppedFile? cropped;
    Future<OcrDocument>? recognition;
    try {
      original =
          await (widget.pickImage?.call(source) ??
              _picker.pickImage(source: source, imageQuality: 95));
      if (original == null || !isCurrent()) return;
      if (widget.prepareCrop != null) {
        await widget.prepareCrop!();
      } else if (widget.pickImage == null) {
        await ImagePresentationService().waitUntilReady();
      }
      if (!isCurrent()) return;
      stage(IngredientImageStage.croppingImage);
      final isAndroid = defaultTargetPlatform == TargetPlatform.android;
      cropped =
          await (widget.cropImage?.call(original.path) ??
              _cropper.cropImage(
                sourcePath: original.path,
                maxWidth: isAndroid ? 4096 : 2560,
                maxHeight: isAndroid ? 4096 : 2560,
                compressFormat: isAndroid
                    ? ImageCompressFormat.png
                    : ImageCompressFormat.jpg,
                compressQuality: 95,
                uiSettings: [
                  AndroidUiSettings(
                    toolbarTitle: title,
                    lockAspectRatio: false,
                  ),
                  IOSUiSettings(
                    title: title,
                    aspectRatioLockEnabled: false,
                    doneButtonTitle: doneTitle,
                    cancelButtonTitle: cancelTitle,
                  ),
                ],
              ));
      if (cropped == null || !isCurrent()) return;
      stage(IngredientImageStage.readingImage);
      recognition = widget.ocrService.recognize(cropped.path);
      final document = await recognition.timeout(widget.ocrTimeout);
      if (!isCurrent()) return;
      if (document.fullText.trim().isEmpty) {
        throw const ScanFailure(ScanFailureKind.unreadableImage);
      }
      _textController.text = document.fullText;
      setState(() {
        _source = ScanSource.labelOcr;
        _ocrEngine = document.engine;
        _confirmedComplete = false;
      });
    } catch (error) {
      if (isCurrent()) {
        setState(
          () => _error = error is TimeoutException
              ? (_stage == IngredientImageStage.readingImage
                    ? 'ocrTimeout'
                    : 'scanTimeout')
              : scanFailureKind(error).name,
        );
      }
    } finally {
      if (kDebugMode) {
        debugPrint(
          'Label scan: finished at ${stopwatch.elapsedMilliseconds} ms',
        );
      }
      if (isCurrent()) setState(() => _stage = IngredientImageStage.idle);
      // A timed-out native operation may still be opening the image. Defer
      // cleanup until it finishes, without keeping the UI in a loading state.
      final originalPath = original?.path;
      final croppedPath = cropped?.path;
      Future<void> cleanup() async {
        if (croppedPath != null) await _deleteIfTemporary(croppedPath);
        if (originalPath != null && originalPath != croppedPath) {
          await _deleteIfTemporary(originalPath);
        }
      }

      if (recognition == null) {
        unawaited(cleanup());
      } else {
        unawaited(
          recognition.then<void>(
            (_) => cleanup(),
            onError: (Object _, StackTrace _) => cleanup(),
          ),
        );
      }
    }
  }

  Future<void> _deleteIfTemporary(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {
      // OS cleanup remains the fallback when a provider owns the temporary file.
    }
  }

  Future<void> _analyze() async {
    final app = context.read<AppViewModel>();
    final owner = app.deviceOwner;
    final profile = app.profile;
    final text = _textController.text;
    final result = await context.read<ScanViewModel>().analyzeIngredients(
      text: text,
      source: _source,
      confirmedComplete: _confirmedComplete,
      locale: app.locale.languageCode,
      profile: profile,
    );
    if (!mounted || result == null || !app.isCurrentDeviceOwner(owner)) return;
    app.acceptScanResult(
      result,
      labelText: text,
      analyzedProfile: profile,
      analyzedUid: owner,
    );
    if (mounted) context.pushReplacement('/result', extra: result);
  }
}
