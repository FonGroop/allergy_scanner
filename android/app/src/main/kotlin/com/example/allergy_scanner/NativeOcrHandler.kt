package com.example.allergy_scanner

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.File

internal class NativeOcrHandler(private val context: Context) : NativeOcrApi {
    // Each request owns and closes its ML Kit recognizer.
    fun close() = Unit

    override fun recognize(request: OcrRequest, callback: (Result<OcrResponse>) -> Unit) {
        try {
            val image = InputImage.fromFilePath(context, Uri.fromFile(File(request.imagePath)))
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            recognizer.process(image)
                .addOnSuccessListener { recognizedText ->
                    val blocks = recognizedText.textBlocks
                    val ordered = if (blocks.all { it.boundingBox != null }) {
                        blocks.sortedWith(compareBy({ it.boundingBox!!.top }, { it.boundingBox!!.left }))
                    } else {
                        blocks
                    }
                    val lines = ordered.flatMap { block ->
                        block.lines.map { line -> line.text }
                    }
                    val languages = recognizedText.textBlocks
                        .flatMap { block -> block.lines.map { line -> line.recognizedLanguage } }
                        .filter { language -> language.isNotBlank() }
                        .distinct()
                    callback(
                        Result.success(
                            OcrResponse(
                                fullText = lines.joinToString("\n"),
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
