package com.example.allergy_scanner

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        NativeOcrApi.setUp(
            flutterEngine.dartExecutor.binaryMessenger,
            NativeOcrHandler(this),
        )
    }
}

private class NativeOcrHandler(private val context: Context) : NativeOcrApi {
    override fun recognize(request: OcrRequest, callback: (Result<OcrResponse>) -> Unit) {
        try {
            val image = InputImage.fromFilePath(context, Uri.fromFile(File(request.imagePath)))
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            recognizer.process(image)
                .addOnSuccessListener { recognizedText ->
                    val lines = recognizedText.textBlocks.flatMap { block ->
                        block.lines.map { line -> line.text }
                    }
                    val languages = recognizedText.textBlocks
                        .flatMap { block -> block.lines.map { line -> line.recognizedLanguage } }
                        .filter { language -> language.isNotBlank() }
                        .distinct()
                    callback(
                        Result.success(
                            OcrResponse(
                                fullText = recognizedText.text,
                                lines = lines,
                                detectedLanguages = languages,
                                averageConfidence = null,
                                engine = "ML Kit",
                            ),
                        ),
                    )
                    recognizer.close()
                }
                .addOnFailureListener { error ->
                    recognizer.close()
                    callback(Result.failure(error))
                }
        } catch (error: Exception) {
            callback(Result.failure(error))
        }
    }
}
