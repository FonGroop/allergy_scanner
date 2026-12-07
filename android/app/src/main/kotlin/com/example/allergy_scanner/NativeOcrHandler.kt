package com.example.allergy_scanner

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import java.io.File
import kotlin.math.cos
import kotlin.math.sin

internal class NativeOcrHandler(private val context: Context) : NativeOcrApi {
    // Each request owns and closes its ML Kit recognizer.
    fun close() = Unit

    override fun recognize(request: OcrRequest, callback: (Result<OcrResponse>) -> Unit) {
        try {
            val image = InputImage.fromFilePath(context, Uri.fromFile(File(request.imagePath)))
            val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            recognizer.process(image)
                .addOnSuccessListener { recognizedText ->
                    val ordered = readingOrder(recognizedText.textBlocks)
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

    /**
     * Top-to-bottom, then left-to-right, measured along the text's own
     * baseline: a tilted photo otherwise lets a lower line on one side sort
     * above a higher line on the other. The median line angle ignores the odd
     * rotated word.
     */
    private fun readingOrder(blocks: List<Text.TextBlock>): List<Text.TextBlock> {
        val angles = blocks.flatMap { block -> block.lines.filter { it.cornerPoints != null }.map { it.angle } }
            .sorted()
        val angle = if (angles.isEmpty()) 0.0 else angles[angles.size / 2].toDouble()
        val radians = Math.toRadians(-angle)
        val cos = cos(radians)
        val sin = sin(radians)
        val keyed = blocks.map { block ->
            val corners = block.lines.flatMap { line -> line.cornerPoints?.toList().orEmpty() }
                .ifEmpty { block.cornerPoints?.toList().orEmpty() }
            if (corners.isEmpty()) return blocks
            val xs = corners.map { it.x * cos - it.y * sin }
            val ys = corners.map { it.x * sin + it.y * cos }
            Triple(block, ys.min(), xs.min())
        }
        return keyed.sortedWith(compareBy({ it.second }, { it.third })).map { it.first }
    }
}
