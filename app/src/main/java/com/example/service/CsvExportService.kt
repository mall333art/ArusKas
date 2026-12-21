package com.example.service

import android.content.Context
import android.net.Uri
import androidx.core.content.FileProvider
import com.example.data.model.TransactionEntity
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object CsvExportService {
    private val csvDateFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)

    fun buildCsvContent(transactions: List<TransactionEntity>): String {
        val sb = StringBuilder()
        // UTF-8 BOM so Excel/Sheets renders cleanly
        sb.append('\uFEFF')
        sb.appendLine("Tanggal,Tipe,Judul,Kategori,Nominal (IDR),Catatan,Memiliki Nota")
        for (item in transactions) {
            val dateStr = csvDateFormat.format(Date(item.transactionDate))
            val hasReceipt = if (!item.receiptImagePath.isNullOrBlank()) "Ya" else "Tidak"
            sb.append(escapeCsv(dateStr)).append(',')
            sb.append(escapeCsv(item.type.csvLabel)).append(',')
            sb.append(escapeCsv(item.title)).append(',')
            sb.append(escapeCsv(item.category)).append(',')
            sb.append(item.amount).append(',')
            sb.append(escapeCsv(item.notes)).append(',')
            sb.appendLine(escapeCsv(hasReceipt))
        }
        return sb.toString()
    }

    suspend fun writeCsvToUri(
        context: Context,
        destinationUri: Uri,
        transactions: List<TransactionEntity>,
    ): Result<Unit> = withContext(Dispatchers.IO) {
        try {
            val content = buildCsvContent(transactions)
            context.contentResolver.openOutputStream(destinationUri)?.use { stream ->
                stream.write(content.toByteArray(Charsets.UTF_8))
                stream.flush()
            } ?: throw IllegalStateException("Gagal membuka lokasi penyimpanan CSV.")
            Result.success(Unit)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun createShareableCsvUri(
        context: Context,
        fileName: String,
        transactions: List<TransactionEntity>,
    ): Result<Uri> = withContext(Dispatchers.IO) {
        try {
            val exportDir = File(context.cacheDir, "exports").apply {
                if (!exists()) mkdirs()
            }
            val file = File(exportDir, fileName)
            file.writeText(buildCsvContent(transactions), Charsets.UTF_8)
            val uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                file,
            )
            Result.success(uri)
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    private fun escapeCsv(value: String): String {
        val sanitized = value.replace("\r", " ").replace("\n", " ")
        return if (sanitized.contains(',') || sanitized.contains('"') || sanitized.contains(';')) {
            "\"${sanitized.replace("\"", "\"\"")}\""
        } else {
            sanitized
        }
    }
}
