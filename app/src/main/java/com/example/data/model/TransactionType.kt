package com.example.data.model

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.AccountBalanceWallet
import androidx.compose.material.icons.rounded.AttachMoney
import androidx.compose.material.icons.rounded.CardGiftcard
import androidx.compose.material.icons.rounded.Category
import androidx.compose.material.icons.rounded.DirectionsCar
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.LocalHospital
import androidx.compose.material.icons.rounded.Movie
import androidx.compose.material.icons.rounded.Restaurant
import androidx.compose.material.icons.rounded.School
import androidx.compose.material.icons.rounded.ShoppingBag
import androidx.compose.material.icons.rounded.Work
import androidx.compose.ui.graphics.vector.ImageVector

enum class TransactionType(val label: String, val csvLabel: String) {
    EXPENSE("Pengeluaran", "Pengeluaran"),
    INCOME("Pemasukan", "Pemasukan"),
}

object ArusKasCategories {
    val expenseCategories = listOf(
        "Makan & Minum",
        "Transportasi",
        "Belanja",
        "Tagihan & Kos",
        "Hiburan",
        "Kesehatan",
        "Lainnya",
    )

    val incomeCategories = listOf(
        "Gaji",
        "Uang Saku",
        "Freelance",
        "Bonus",
        "Lainnya",
    )

    fun forType(type: TransactionType): List<String> = when (type) {
        TransactionType.EXPENSE -> expenseCategories
        TransactionType.INCOME -> incomeCategories
    }

    fun defaultFor(type: TransactionType): String = when (type) {
        TransactionType.EXPENSE -> expenseCategories.first()
        TransactionType.INCOME -> incomeCategories.first()
    }

    fun iconFor(category: String): ImageVector = when (category) {
        "Makan & Minum" -> Icons.Rounded.Restaurant
        "Transportasi" -> Icons.Rounded.DirectionsCar
        "Belanja" -> Icons.Rounded.ShoppingBag
        "Tagihan & Kos" -> Icons.Rounded.Home
        "Hiburan" -> Icons.Rounded.Movie
        "Kesehatan" -> Icons.Rounded.LocalHospital
        "Gaji" -> Icons.Rounded.AccountBalanceWallet
        "Uang Saku" -> Icons.Rounded.School
        "Freelance" -> Icons.Rounded.Work
        "Bonus" -> Icons.Rounded.CardGiftcard
        "Lainnya" -> Icons.Rounded.Category
        else -> Icons.Rounded.AttachMoney
    }
}
