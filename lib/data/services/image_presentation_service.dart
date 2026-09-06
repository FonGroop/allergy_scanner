import 'dart:io';

import 'package:flutter/services.dart';

/// The image picker can reply before UIKit finishes dismissing its controller.
/// Wait for native presentation readiness rather than guessing a fixed delay.
class ImagePresentationService {
  static const _channel = MethodChannel('allergy_scanner/image_presentation');

  Future<void> waitUntilReady() async {
    if (!Platform.isIOS) return;
    await _channel
        .invokeMethod<void>('waitUntilReady')
        .timeout(const Duration(seconds: 4));
  }
}
