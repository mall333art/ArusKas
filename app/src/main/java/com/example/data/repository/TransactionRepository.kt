package com.example.data.repository

import com.example.data.local.TransactionDao
import com.example.data.model.TransactionEntity
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.withContext
import java.io.File

class TransactionRepository(
    private val dao: TransactionDao,
) {
    fun observeTransactions(userId: String): Flow<List<TransactionEntity>> =
        dao.observeTransactions(userId)

    suspend fun getTransactionById(id: Long, userId: String): TransactionEntity? =
        dao.getById(id, userId)

    suspend fun saveTransaction(entity: TransactionEntity): Result<Long> {
        return try {
            require(entity.userId.isNotBlank()) { "User ID wajib tersedia." }
            require(entity.title.isNotBlank()) { "Judul transaksi wajib diisi." }
            require(entity.amount > 0L) { "Nominal transaksi harus lebih dari 0." }
            val savedId = if (entity.id == 0L) {
                dao.insert(entity)
            } else {
                dao.update(entity)
                entity.id
            }
            Result.success(savedId)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun deleteTransaction(entity: TransactionEntity): Result<Unit> {
        return try {
            dao.deleteById(entity.id, entity.userId)
            entity.receiptImagePath?.let { path ->
                withContext(Dispatchers.IO) {
                    runCatching {
                        val file = File(path)
                        if (file.exists()) file.delete()
                    }
                }
            }
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    suspend fun migrateGuestTransactionsToUser(targetUserId: String): Result<Int> {
        return try {
            if (targetUserId.isBlank() || targetUserId == LOCAL_GUEST_USER_ID) {
                return Result.success(0)
            }
            val migratedCount = dao.migrateUserTransactions(
                guestUserId = LOCAL_GUEST_USER_ID,
                targetUserId = targetUserId,
            )
            Result.success(migratedCount)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Result.failure(e)
        }
    }

    companion object {
        const val LOCAL_GUEST_USER_ID = "local_guest"
    }
}
