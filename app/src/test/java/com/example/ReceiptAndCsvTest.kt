package com.example

import com.example.data.model.TransactionEntity
import com.example.data.model.TransactionType
import com.example.service.CsvExportService
import com.example.service.ReceiptOcrService
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ReceiptAndCsvTest {

    @Test
    fun parseReceiptText_extractsMerchantTotalDateAndCategory() {
        val sampleReceipt = """
            INDOMARET SUDIRMAN
            JL. JEND. SUDIRMAN NO 12
            14/12/2026 18:30
            ROTI COKLAT       12.500
            AIR MINERAL        4.500
            TOTAL BAYAR       Rp 17.000
            TUNAI             20.000
            KEMBALI            3.000
        """.trimIndent()

        val parsed = ReceiptOcrService.parseReceiptText(sampleReceipt, "/tmp/nota.jpg")

        assertEquals("INDOMARET SUDIRMAN", parsed.merchantName)
        assertEquals(17000L, parsed.totalAmount)
        assertEquals("Belanja", parsed.suggestedCategory)
        assertNotNull(parsed.detectedDateMillis)
    }

    @Test
    fun buildCsvContent_formatsHeaderAndEscapesCommas() {
        val items = listOf(
            TransactionEntity(
                id = 1L,
                userId = "u1",
                type = TransactionType.EXPENSE,
                title = "Kopi, Roti",
                amount = 25000L,
                category = "Makan & Minum",
                transactionDate = 1765700000000L,
                notes = "Pagi",
                receiptImagePath = "/files/nota.jpg",
            ),
        )

        val csv = CsvExportService.buildCsvContent(items)
        assertTrue(csv.contains("Tanggal,Tipe,Judul,Kategori,Nominal (IDR),Catatan,Memiliki Nota"))
        assertTrue(csv.contains("\"Kopi, Roti\""))
        assertTrue(csv.contains("25000"))
        assertTrue(csv.contains("Ya"))
    }
}
