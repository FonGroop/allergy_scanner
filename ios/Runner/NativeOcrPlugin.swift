import Flutter
import UIKit
import Vision
import ImageIO

final class NativeOcrPlugin: NativeOcrApi {
  static func register(with registrar: FlutterPluginRegistrar) {
    let plugin = NativeOcrPlugin()
    NativeOcrApiSetup.setUp(binaryMessenger: registrar.messenger(), api: plugin)
    let presentation = FlutterMethodChannel(
      name: "allergy_scanner/image_presentation", binaryMessenger: registrar.messenger()
    )
    presentation.setMethodCallHandler { call, reply in
      guard call.method == "waitUntilReady" else {
        reply(FlutterMethodNotImplemented)
        return
      }
      plugin.waitForPresentation(deadline: ProcessInfo.processInfo.systemUptime + 3, reply: reply)
    }
  }

  private func waitForPresentation(deadline: TimeInterval, reply: @escaping FlutterResult) {
    let root = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .filter { $0.activationState == .foregroundActive }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }?.rootViewController
    if let root = root, root.presentedViewController == nil,
       root.transitionCoordinator == nil, root.view.window != nil {
      reply(nil)
    } else if ProcessInfo.processInfo.systemUptime >= deadline {
      reply(FlutterError(code: "presentation_not_ready", message: nil, details: nil))
    } else {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
        self.waitForPresentation(deadline: deadline, reply: reply)
      }
    }
  }

  func recognize(
    request: OcrRequest,
    completion: @escaping (Result<OcrResponse, Error>) -> Void
  ) {
    // ImageIO decoding and Vision both run off the platform/UI thread.
    DispatchQueue.global(qos: .userInitiated).async {
      let started = ProcessInfo.processInfo.systemUptime
      let result: Result<OcrResponse, Error> = autoreleasepool {
        guard let source = CGImageSourceCreateWithURL(
          URL(fileURLWithPath: request.imagePath) as CFURL, nil
        ), let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: 2560,
          kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary) else {
          return .failure(PigeonError(code: "invalid_image", message: nil, details: nil))
        }

        let visionRequest = VNRecognizeTextRequest()
        visionRequest.recognitionLevel = .accurate
        visionRequest.usesLanguageCorrection = true
        visionRequest.customWords = [
          "kazeina", "serwatka", "gluten", "orzeszki", "arachidowe",
          "gorczyca", "siarczyny", "łubin", "skorupiaki", "mięczaki",
        ]
        do {
          // Some OS revisions do not support every requested language.
          let supported = try visionRequest.supportedRecognitionLanguages()
          let languages = request.languages.filter { supported.contains($0) }
          if !languages.isEmpty { visionRequest.recognitionLanguages = languages }
          // ImageIO has already applied EXIF orientation to the thumbnail.
          let handler = VNImageRequestHandler(cgImage: image, orientation: .up, options: [:])
          try handler.perform([visionRequest])
          let candidates = (visionRequest.results ?? []).compactMap { $0.topCandidates(1).first }
          let lines = candidates.map(\.string)
          let confidence = candidates.isEmpty ? nil
            : candidates.map { Double($0.confidence) }.reduce(0, +) / Double(candidates.count)
          return .success(OcrResponse(
            fullText: lines.joined(separator: "\n"),
            lines: lines,
            detectedLanguages: languages,
            averageConfidence: confidence,
            engine: "Apple Vision"
          ))
        } catch {
          return .failure(PigeonError(code: "ocr_failed", message: nil, details: nil))
        }
      }
      #if DEBUG
      NSLog("Label OCR: native completion in %.0f ms", (ProcessInfo.processInfo.systemUptime - started) * 1000)
      #endif
      DispatchQueue.main.async { completion(result) }
    }
  }
}
