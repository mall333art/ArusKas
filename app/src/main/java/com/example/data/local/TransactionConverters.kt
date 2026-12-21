package com.example.data.local

import androidx.room.TypeConverter
import com.example.data.model.TransactionType

class TransactionConverters {
    @TypeConverter
    fun fromTransactionType(type: TransactionType): String = type.name

    @TypeConverter
    fun toTransactionType(raw: String): TransactionType =
        TransactionType.entries.firstOrNull { it.name == raw } ?: TransactionType.EXPENSE
}
