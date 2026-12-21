package com.example.data.model

import androidx.room.Entity
import androidx.room.Index
import androidx.room.PrimaryKey

@Entity(
    tableName = "transactions",
    indices = [
        Index(value = ["userId", "transactionDate"]),
    ],
)
data class TransactionEntity(
    @PrimaryKey(autoGenerate = true)
    val id: Long = 0L,
    val userId: String,
    val type: TransactionType,
    val title: String,
    val amount: Long,
    val category: String,
    val transactionDate: Long,
    val notes: String = "",
    val receiptImagePath: String? = null,
    val ocrRawText: String? = null,
    val createdAt: Long = System.currentTimeMillis(),
)
