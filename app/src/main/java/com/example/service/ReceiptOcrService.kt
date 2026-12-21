package com.example.service

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.UUID
import kotlin.coroutines.resume
import kotlin.coroutines.resumeWithException

data class ParsedReceiptData(
    val merchantName: String,
    val totalAmount: Long?,
    val detectedDateMillis: Long?,
    val suggestedCategory: String,
    val savedImagePath: String,
    val rawText: String,
)

object ReceiptOcrService {

    suspend fun scanReceipt(context: Context, sourceUri: Uri): Result<ParsedReceiptData> {
        return try {
            val savedFile = copyReceiptToInternalStorage(context, sourceUri)
            val rawText = recognizeTextOffline(context, Uri.fromFile(savedFile))
            val parsed = parseReceiptText(rawText, savedFile.absolutePath)
            Result.success(parsed)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private suspend fun copyReceiptToInternalStorage(context: Context, uri: Uri): File =
        withContext(Dispatchers.IO) {
            val receiptsDir = File(context.filesDir, "receipts").apply {
                if (!exists()) mkdirs()
            }
            val destFile = File(receiptsDir, "nota_${UUID.randomUUID()}.jpg")

            val inputBytes = context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                ?: throw IllegalStateException("Tidak dapat membaca gambar nota.")

            val boundsOptions = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(inputBytes, 0, inputBytes.size, boundsOptions)

            val maxDimension = 1600
            var sampleSize = 1
            val longestSide = maxOf(boundsOptions.outWidth, boundsOptions.outHeight)
            while (longestSide / sampleSize > maxDimension) {
                sampleSize *= 2
            }

            val decodeOptions = BitmapFactory.Options().apply { inSampleSize = sampleSize }
            val bitmap = BitmapFactory.decodeByteArray(inputBytes, 0, inputBytes.size, decodeOptions)
                ?: throw IllegalStateException("Format gambar nota tidak didukung.")

            FileOutputStream(destFile).use { out ->
                bitmap.compress(Bitmap.CompressFormat.JPEG, 88, out)
            }
            bitmap.recycle()
            destFile
        }

    private suspend fun recognizeTextOffline(context: Context, imageUri: Uri): String {
        val image = withContext(Dispatchers.IO) {
            InputImage.fromFilePath(context, imageUri)
        }
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        return try {
            val result = recognizer.process(image).awaitTask()
            result.text.trim()
        } finally {
            runCatching { recognizer.close() }
        }
    }

    internal fun parseReceiptText(rawText: String, savedImagePath: String): ParsedReceiptData {
        val lines = rawText.lines()
            .map { it.trim() }
            .filter { it.isNotBlank() }

        val merchant = extractMerchantName(lines)
        val total = extractTotalAmount(lines)
        val dateMillis = extractDateMillis(rawText)
        val category = suggestCategory(rawText)

        return ParsedReceiptData(
            merchantName = merchant,
            totalAmount = total,
            detectedDateMillis = dateMillis,
            suggestedCategory = category,
            savedImagePath = savedImagePath,
            rawText = rawText,
        )
    }

    private fun extractMerchantName(lines: List<String>): String {
        val ignoredPrefixes = listOf(
            "STRUK", "NOTA", "RECEIPT", "INVOICE", "TERIMA KASIH", "THANK YOU",
            "JL.", "JLN", "TELP", "HP", "NPWP", "TGL", "TANGGAL", "KASIR", "NO.",
        )
        val candidate = lines.take(6).firstOrNull { line ->
            val upper = line.uppercase(Locale.ROOT)
            val hasLetters = line.any { it.isLetter() }
            val looksLikeDateOrPrice =
                line.startsWith("RP", ignoreCase = true) ||
                    line.count { it.isDigit() } > line.count { it.isLetter() }
            val isIgnored = ignoredPrefixes.any { upper.startsWith(it) }
            hasLetters && !looksLikeDateOrPrice && !isIgnored && line.length >= 3
        }
        return candidate?.take(45) ?: ""
    }

    private fun extractTotalAmount(lines: List<String>): Long? {
        val primaryTotalKeywords = listOf(
            "GRAND TOTAL", "TOTAL BAYAR", "TOTAL BELANJA", "TOTAL TAGIHAN",
            "TOTAL", "JUMLAH BAYAR", "JUMLAH",
        )
        val secondaryKeywords = listOf("SUBTOTAL", "BAYAR", "QRIS", "DEBIT", "TUNAI")
        val excludeKeywords = listOf("KEMBALI", "CHANGE", "DISKON", "HEMAT", "POIN", "QTY")

        // Pass 1A: Bottom-up for explicit TOTAL keywords
        for (line in lines.asReversed()) {
            val upper = line.uppercase(Locale.ROOT)
            if (excludeKeywords.any { upper.contains(it) }) continue
            if (primaryTotalKeywords.any { upper.contains(it) }) {
                val amounts = extractNumericAmounts(line)
                val valid = amounts.filter { it in 500L..100_000_000L }
                if (valid.isNotEmpty()) return valid.max()
            }
        }

        // Pass 1B: Bottom-up for secondary payment/subtotal keywords
        for (line in lines.asReversed()) {
            val upper = line.uppercase(Locale.ROOT)
            if (excludeKeywords.any { upper.contains(it) }) continue
            if (secondaryKeywords.any { upper.contains(it) }) {
                val amounts = extractNumericAmounts(line)
                val valid = amounts.filter { it in 500L..100_000_000L }
                if (valid.isNotEmpty()) return valid.max()
            }
        }

        // Pass 2: Look for adjacent line after a primary or secondary keyword
        val allKeywords = primaryTotalKeywords + secondaryKeywords
        for (i in lines.indices.reversed()) {
            val upper = lines[i].uppercase(Locale.ROOT)
            if (allKeywords.any { upper.contains(it) } && i + 1 < lines.size) {
                val amounts = extractNumericAmounts(lines[i + 1])
                val valid = amounts.filter { it in 500L..100_000_000L }
                if (valid.isNotEmpty()) return valid.max()
            }
        }

        // Pass 3: Fallback to the largest plausible monetary value on the receipt
        val allAmounts = lines.flatMap { line ->
            val upper = line.uppercase(Locale.ROOT)
            if (excludeKeywords.any { upper.contains(it) }) emptyList()
            else extractNumericAmounts(line)
        }.filter { it in 1_000L..100_000_000L }

        return allAmounts.maxOrNull()
    }

    private fun extractNumericAmounts(text: String): List<Long> {
        val regex = Regex("""(?:Rp\.?\s*|IDR\s*)?(\d{1,3}(?:[.,]\d{3})+|\d{4,9})(?:[.,]\d{2})?""", RegexOption.IGNORE_CASE)
        return regex.findAll(text).mapNotNull { match ->
            val rawDigits = match.groupValues[1].replace(".", "").replace(",", "")
            rawDigits.toLongOrNull()
        }.toList()
    }

    private fun extractDateMillis(rawText: String): Long? {
        val numericDateRegex = Regex("""\b(\d{1,2})[/\-](\d{1,2})[/\-](20\d{2}|\d{2})\b""")
        numericDateRegex.find(rawText)?.let { match ->
            val day = match.groupValues[1].padStart(2, '0')
            val month = match.groupValues[2].padStart(2, '0')
            val yearRaw = match.groupValues[3]
            val year = if (yearRaw.length == 2) "20$yearRaw" else yearRaw
            val sdf = SimpleDateFormat("dd-MM-yyyy", Locale.US).apply { isLenient = false }
            runCatching { sdf.parse("$day-$month-$year")?.time }.getOrNull()?.let { return it }
        }

        val isoDateRegex = Regex("""\b(20\d{2})[/\-](\d{1,2})[/\-](\d{1,2})\b""")
        isoDateRegex.find(rawText)?.let { match ->
            val year = match.groupValues[1]
            val month = match.groupValues[2].padStart(2, '0')
            val day = match.groupValues[3].padStart(2, '0')
            val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply { isLenient = false }
            runCatching { sdf.parse("$year-$month-$day")?.time }.getOrNull()?.let { return it }
        }

        return null
    }

    private fun suggestCategory(rawText: String): String {
        val upper = rawText.uppercase(Locale.ROOT)
        return when {
            listOf("APOTEK", "KLINIK", "FARMASI", "OBAT", "DOKTER", "RUMAH SAKIT")
                .any { upper.contains(it) } -> "Kesehatan"
            listOf("GOJEK", "GRAB", "SPBU", "PERTAMINA", "SHELL", "BENSIN", "PARKIR", "TOL", "KAI", "TRANS")
                .any { upper.contains(it) } -> "Transportasi"
            listOf("PLN", "LISTRIK", "PDAM", "WIFI", "INTERNET", "PULSA", "PAKET DATA", "KOS")
                .any { upper.contains(it) } -> "Tagihan & Kos"
            listOf("INDOMARET", "ALFAMART", "ALFAMIDI", "SUPERINDO", "HYPERMART", "MINIMARKET", "MART", "TOKO")
                .any { upper.contains(it) } -> "Belanja"
            listOf("BIOSKOP", "XXI", "CGV", "GAME", "TIKET", "HIBURAN")
                .any { upper.contains(it) } -> "Hiburan"
            listOf("KOPI", "CAFE", "RESTO", "WARUNG", "MAKAN", "BAKMI", "NASI", "AYAM", "MINUM", "MIE", "ROTI")
                .any { upper.contains(it) } -> "Makan & Minum"
            else -> "Lainnya"
        }
    }

    private suspend fun <T> Task<T>.awaitTask(): T = suspendCancellableCoroutine { cont ->
        addOnSuccessListener { result ->
            if (cont.isActive) cont.resume(result)
        }
        addOnFailureListener { exception ->
            if (cont.isActive) cont.resumeWithException(exception)
        }
        addOnCanceledListener {
            if (cont.isActive) cont.cancel()
        }
    }
}
