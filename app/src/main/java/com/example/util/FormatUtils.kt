package com.example.util

import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

private val indonesianLocale: Locale = Locale.forLanguageTag("id-ID")

fun formatRupiah(amount: Long, includePrefix: Boolean = true): String {
    val formatter = NumberFormat.getNumberInstance(indonesianLocale)
    val formatted = formatter.format(kotlin.math.abs(amount))
    val sign = if (amount < 0) "-" else ""
    return if (includePrefix) "${sign}Rp $formatted" else "${sign}$formatted"
}

fun formatRupiahCompact(amount: Long): String {
    val abs = kotlin.math.abs(amount)
    val sign = if (amount < 0) "-" else ""
    return when {
        abs >= 1_000_000_000L -> String.format(indonesianLocale, "%sRp %.1fM", sign, abs / 1_000_000_000.0)
        abs >= 1_000_000L -> String.format(indonesianLocale, "%sRp %.1fJt", sign, abs / 1_000_000.0)
        abs >= 1_000L -> String.format(indonesianLocale, "%sRp %.0fRb", sign, abs / 1_000.0)
        else -> "${sign}Rp $abs"
    }
}

fun formatDateShort(epochMillis: Long): String {
    val sdf = SimpleDateFormat("dd MMM yyyy", indonesianLocale)
    return sdf.format(Date(epochMillis))
}

fun formatDateFull(epochMillis: Long): String {
    val sdf = SimpleDateFormat("EEEE, dd MMMM yyyy", indonesianLocale)
    return sdf.format(Date(epochMillis))
}

fun formatMonthYear(year: Int, monthZeroBased: Int): String {
    val cal = Calendar.getInstance().apply {
        set(Calendar.YEAR, year)
        set(Calendar.MONTH, monthZeroBased)
        set(Calendar.DAY_OF_MONTH, 1)
    }
    val sdf = SimpleDateFormat("MMMM yyyy", indonesianLocale)
    return sdf.format(cal.time).replaceFirstChar { it.uppercase(indonesianLocale) }
}

fun monthKeyOf(epochMillis: Long): Pair<Int, Int> {
    val cal = Calendar.getInstance().apply { timeInMillis = epochMillis }
    return cal.get(Calendar.YEAR) to cal.get(Calendar.MONTH)
}

fun dayOfMonthOf(epochMillis: Long): Int {
    val cal = Calendar.getInstance().apply { timeInMillis = epochMillis }
    return cal.get(Calendar.DAY_OF_MONTH)
}
