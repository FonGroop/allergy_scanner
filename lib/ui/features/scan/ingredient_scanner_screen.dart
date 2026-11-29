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
import '../../../domain/use_cases/merge_label_text.dart';
import '../../../domain/use_cases/prepare_ocr_text.dart';
import '../../app_view_model.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/checking_for_banner.dart';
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
  int _photoCount = 0;
  String? _error;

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
    final theme = Theme.of(context);
    final busy = _readingImage || scan.state == ScanLoadState.processing;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.text('labelTitle'))),
      body: SafeArea(
        top: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: AppTheme.pageInsets(context, top: 12),
          children: [
            const CheckingForBanner(),
            if (widget.enableImagePicker) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppTheme.viewfinder,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.text('captureLabel'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.scanMint,
                          foregroundColor: AppTheme.viewfinder,
                          disabledBackgroundColor: const Color(0xff345042),
                          disabledForegroundColor: const Color(0xffc8dece),
                        ),
                        key: const ValueKey('take-label-photo'),
                        onPressed: busy
                            ? null
                            : () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(
                          l10n.text(
                            _photoCount == 0 ? 'takePhoto' : 'addPhoto',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const ValueKey('choose-label-photo'),
                onPressed: busy ? null : () => _pick(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(l10n.text('gallery')),
              ),
              const Divider(height: 28),
            ],
            if (busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.text(_readingImage ? _stage.name : 'analyzingLabel'),
                  key: const ValueKey('ingredient-stage'),
                ),
              ),
            ],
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
            if (busy) const SizedBox(height: 12),
            if (_textController.text.contains(labelFragmentSeparator))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l10n.text('unjoinedPhotoGuidance')),
              ),
            TextField(
              key: const ValueKey('ingredient-text'),
              controller: _textController,
              focusNode: _textFocus,
              readOnly: busy,
              minLines: 5,
              maxLines: 12,
              onChanged: (_) => setState(() => _confirmedComplete = false),
              decoration: InputDecoration(
                labelText: l10n.text(
                  _photoCount == 0 ? 'ingredients' : 'ocrReview',
                ),
                floatingLabelBehavior: FloatingLabelBehavior.always,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              key: const ValueKey('complete-label-confirmation'),
              controlAffinity: ListTileControlAffinity.leading,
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
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.text(_error ?? scan.error!.name),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ),
            FilledButton.icon(
              key: const ValueKey('analyze-ingredients'),
              onPressed: busy || _textController.text.trim().isEmpty
                  ? null
                  : _analyze,
              icon: const Icon(Icons.fact_check_outlined),
              label: Text(
                busy ? l10n.text('processing') : l10n.text('analyze'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pick(ImageSource source) async {
    if (_readingImage ||
        context.read<ScanViewModel>().state == ScanLoadState.processing) {
      return;
    }
    final title = context.l10n.text('cropLabel');
    final doneTitle = context.l10n.text('done');
    final cancelTitle = context.l10n.text('cancel');
    final colors = Theme.of(context).colorScheme;
    final attempt = ++_attempt;
    bool isCurrent() => mounted && attempt == _attempt;
    void stage(IngredientImageStage value) {
      if (!isCurrent()) return;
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
                    toolbarColor: colors.surface,
                    toolbarWidgetColor: colors.onSurface,
                    statusBarLight: colors.brightness == Brightness.light,
                    navBarLight: colors.brightness == Brightness.light,
                    backgroundColor: colors.surface,
                    activeControlsWidgetColor: colors.primary,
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
      final prepared = prepareOcrText(document.fullText);
      if (prepared.isEmpty) {
        throw const ScanFailure(ScanFailureKind.unreadableImage);
      }
      _textController.text = _photoCount == 0
          ? prepared
          : mergeLabelText(_textController.text, prepared);
      setState(() {
        _photoCount++;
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
      if (isCurrent()) {
        setState(() => _stage = IngredientImageStage.idle);
      }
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
    final profile = app.scanProfile;
    final text = _textController.text;
    final result = await context.read<ScanViewModel>().analyzeIngredients(
      text: text,
      source: _photoCount == 0 ? ScanSource.manual : ScanSource.labelOcr,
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
