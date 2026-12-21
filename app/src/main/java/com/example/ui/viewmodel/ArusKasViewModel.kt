package com.example.ui.viewmodel

import android.content.Context
import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.model.ArusKasCategories
import com.example.data.model.TransactionEntity
import com.example.data.model.TransactionType
import com.example.data.repository.TransactionRepository
import com.example.service.ReceiptOcrService
import com.example.util.dayOfMonthOf
import com.example.util.monthKeyOf
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.catch
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.util.Calendar

data class CategorySummary(
    val category: String,
    val totalAmount: Long,
    val percentage: Float,
)

data class DailyCashflowPoint(
    val day: Int,
    val income: Long,
    val expense: Long,
)

data class FilterState(
    val year: Int,
    val monthZeroBased: Int,
    val searchQuery: String = "",
    val typeFilter: TransactionType? = null,
    val categoryFilter: String? = null,
)

data class TransactionFormState(
    val editingId: Long = 0L,
    val originalCreatedAt: Long? = null,
    val type: TransactionType = TransactionType.EXPENSE,
    val title: String = "",
    val amountText: String = "",
    val category: String = ArusKasCategories.defaultFor(TransactionType.EXPENSE),
    val transactionDate: Long = System.currentTimeMillis(),
    val notes: String = "",
    val receiptImagePath: String? = null,
    val ocrRawText: String? = null,
    val isScanningOcr: Boolean = false,
    val ocrFeedback: String? = null,
    val titleError: String? = null,
    val amountError: String? = null,
    val isSaving: Boolean = false,
)

data class ArusKasUiState(
    val isLoading: Boolean = true,
    val errorMessage: String? = null,
    val selectedYear: Int,
    val selectedMonthZeroBased: Int,
    val searchQuery: String = "",
    val typeFilter: TransactionType? = null,
    val categoryFilter: String? = null,
    val monthlyTransactions: List<TransactionEntity> = emptyList(),
    val filteredHistory: List<TransactionEntity> = emptyList(),
    val totalIncome: Long = 0L,
    val totalExpense: Long = 0L,
    val netBalance: Long = 0L,
    val expenseByCategory: List<CategorySummary> = emptyList(),
    val dailyCashflow: List<DailyCashflowPoint> = emptyList(),
    val totalAllTimeCount: Int = 0,
    val totalReceiptsCount: Int = 0,
)

class ArusKasViewModel(
    private val userId: String,
    private val repository: TransactionRepository,
) : ViewModel() {

    private val nowCalendar = Calendar.getInstance()
    private val filterState = MutableStateFlow(
        FilterState(
            year = nowCalendar.get(Calendar.YEAR),
            monthZeroBased = nowCalendar.get(Calendar.MONTH),
        ),
    )

    private val _formState = MutableStateFlow(TransactionFormState())
    val formState: StateFlow<TransactionFormState> = _formState

    private val _snackbarMessage = MutableStateFlow<String?>(null)
    val snackbarMessage: StateFlow<String?> = _snackbarMessage

    val uiState: StateFlow<ArusKasUiState> = combine(
        repository.observeTransactions(userId)
            .catch { error ->
                if (error is CancellationException) throw error
                emit(emptyList())
                _snackbarMessage.value = error.localizedMessage ?: "Gagal memuat data lokal."
            },
        filterState,
    ) { transactions, filter ->
        val monthly = transactions.filter { entity ->
            val (txYear, txMonth) = monthKeyOf(entity.transactionDate)
            txYear == filter.year && txMonth == filter.monthZeroBased
        }

        val totalIncome = monthly.filter { it.type == TransactionType.INCOME }.sumOf { it.amount }
        val totalExpense = monthly.filter { it.type == TransactionType.EXPENSE }.sumOf { it.amount }
        val netBalance = totalIncome - totalExpense

        val query = filter.searchQuery.trim()
        val filteredHistory = monthly.filter { item ->
            val matchesType = filter.typeFilter == null || item.type == filter.typeFilter
            val matchesCategory = filter.categoryFilter == null || item.category == filter.categoryFilter
            val matchesQuery = query.isEmpty() ||
                item.title.contains(query, ignoreCase = true) ||
                item.category.contains(query, ignoreCase = true) ||
                item.notes.contains(query, ignoreCase = true)
            matchesType && matchesCategory && matchesQuery
        }

        val expenseByCategory = monthly
            .filter { it.type == TransactionType.EXPENSE }
            .groupBy { it.category }
            .mapValues { (_, list) -> list.sumOf { it.amount } }
            .entries
            .sortedByDescending { it.value }
            .map { (cat, sum) ->
                val pct = if (totalExpense > 0L) (sum.toFloat() / totalExpense.toFloat()) else 0f
                CategorySummary(category = cat, totalAmount = sum, percentage = pct)
            }

        val cal = Calendar.getInstance().apply {
            set(Calendar.YEAR, filter.year)
            set(Calendar.MONTH, filter.monthZeroBased)
            set(Calendar.DAY_OF_MONTH, 1)
        }
        val daysInMonth = cal.getActualMaximum(Calendar.DAY_OF_MONTH)
        val groupedByDay = monthly.groupBy { dayOfMonthOf(it.transactionDate) }
        val dailyCashflow = (1..daysInMonth).map { day ->
            val dayItems = groupedByDay[day].orEmpty()
            DailyCashflowPoint(
                day = day,
                income = dayItems.filter { it.type == TransactionType.INCOME }.sumOf { it.amount },
                expense = dayItems.filter { it.type == TransactionType.EXPENSE }.sumOf { it.amount },
            )
        }

        ArusKasUiState(
            isLoading = false,
            errorMessage = null,
            selectedYear = filter.year,
            selectedMonthZeroBased = filter.monthZeroBased,
            searchQuery = filter.searchQuery,
            typeFilter = filter.typeFilter,
            categoryFilter = filter.categoryFilter,
            monthlyTransactions = monthly,
            filteredHistory = filteredHistory,
            totalIncome = totalIncome,
            totalExpense = totalExpense,
            netBalance = netBalance,
            expenseByCategory = expenseByCategory,
            dailyCashflow = dailyCashflow,
            totalAllTimeCount = transactions.size,
            totalReceiptsCount = transactions.count { !it.receiptImagePath.isNullOrBlank() },
        )
    }.stateIn(
        scope = viewModelScope,
        started = SharingStarted.WhileSubscribed(5_000L),
        initialValue = ArusKasUiState(
            isLoading = true,
            selectedYear = nowCalendar.get(Calendar.YEAR),
            selectedMonthZeroBased = nowCalendar.get(Calendar.MONTH),
        ),
    )

    fun shiftMonth(delta: Int) {
        filterState.update { current ->
            val cal = Calendar.getInstance().apply {
                set(Calendar.YEAR, current.year)
                set(Calendar.MONTH, current.monthZeroBased)
                set(Calendar.DAY_OF_MONTH, 1)
                add(Calendar.MONTH, delta)
            }
            current.copy(
                year = cal.get(Calendar.YEAR),
                monthZeroBased = cal.get(Calendar.MONTH),
                categoryFilter = null,
            )
        }
    }

    fun updateSearchQuery(query: String) {
        filterState.update { it.copy(searchQuery = query) }
    }

    fun updateTypeFilter(type: TransactionType?) {
        filterState.update { it.copy(typeFilter = type, categoryFilter = null) }
    }

    fun updateCategoryFilter(category: String?) {
        filterState.update { it.copy(categoryFilter = category) }
    }

    fun startNewTransaction(initialType: TransactionType = TransactionType.EXPENSE) {
        _formState.value = TransactionFormState(
            type = initialType,
            category = ArusKasCategories.defaultFor(initialType),
            transactionDate = System.currentTimeMillis(),
        )
    }

    fun startEditTransaction(entity: TransactionEntity) {
        _formState.value = TransactionFormState(
            editingId = entity.id,
            originalCreatedAt = entity.createdAt,
            type = entity.type,
            title = entity.title,
            amountText = entity.amount.toString(),
            category = entity.category,
            transactionDate = entity.transactionDate,
            notes = entity.notes,
            receiptImagePath = entity.receiptImagePath,
            ocrRawText = entity.ocrRawText,
        )
    }

    fun updateFormType(type: TransactionType) {
        _formState.update { state ->
            val allowed = ArusKasCategories.forType(type)
            val newCategory = if (state.category in allowed) state.category else allowed.first()
            state.copy(type = type, category = newCategory)
        }
    }

    fun updateFormTitle(title: String) {
        _formState.update { it.copy(title = title, titleError = null) }
    }

    fun updateFormAmount(rawInput: String) {
        val digitsOnly = rawInput.filter { it.isDigit() }.take(12)
        _formState.update { it.copy(amountText = digitsOnly, amountError = null) }
    }

    fun updateFormCategory(category: String) {
        _formState.update { it.copy(category = category) }
    }

    fun updateFormDate(dateMillis: Long) {
        _formState.update { it.copy(transactionDate = dateMillis) }
    }

    fun updateFormNotes(notes: String) {
        _formState.update { it.copy(notes = notes) }
    }

    fun clearReceiptFromForm() {
        _formState.update { it.copy(receiptImagePath = null, ocrRawText = null, ocrFeedback = null) }
    }

    fun processReceiptUri(context: Context, uri: Uri) {
        viewModelScope.launch {
            _formState.update {
                it.copy(
                    isScanningOcr = true,
                    ocrFeedback = null,
                    type = TransactionType.EXPENSE,
                )
            }
            val result = ReceiptOcrService.scanReceipt(context, uri)
            result.onSuccess { parsed ->
                _formState.update { current ->
                    val resolvedTitle = parsed.merchantName.ifBlank { current.title }
                    val resolvedAmount = parsed.totalAmount?.toString() ?: current.amountText
                    val resolvedDate = parsed.detectedDateMillis ?: current.transactionDate
                    val resolvedCategory =
                        if (parsed.suggestedCategory in ArusKasCategories.expenseCategories) {
                            parsed.suggestedCategory
                        } else {
                            current.category
                        }
                    val feedback = if (parsed.rawText.isBlank()) {
                        "Teks tidak terbaca jelas. Silakan isi nominal secara manual."
                    } else {
                        "Nota berhasil dipindai secara offline. Periksa nominal sebelum menyimpan."
                    }
                    current.copy(
                        type = TransactionType.EXPENSE,
                        title = resolvedTitle,
                        amountText = resolvedAmount,
                        category = resolvedCategory,
                        transactionDate = resolvedDate,
                        receiptImagePath = parsed.savedImagePath,
                        ocrRawText = parsed.rawText.ifBlank { null },
                        isScanningOcr = false,
                        ocrFeedback = feedback,
                        titleError = null,
                        amountError = null,
                    )
                }
            }.onFailure { err ->
                _formState.update {
                    it.copy(
                        isScanningOcr = false,
                        ocrFeedback = err.localizedMessage ?: "Gagal memindai gambar nota.",
                    )
                }
            }
        }
    }

    fun saveCurrentForm(onSaved: () -> Unit) {
        val current = _formState.value
        val trimmedTitle = current.title.trim()
        val parsedAmount = current.amountText.toLongOrNull() ?: 0L

        var hasError = false
        if (trimmedTitle.isEmpty()) {
            _formState.update { it.copy(titleError = "Judul atau nama merchant wajib diisi.") }
            hasError = true
        }
        if (parsedAmount <= 0L) {
            _formState.update { it.copy(amountError = "Masukkan nominal lebih dari Rp 0.") }
            hasError = true
        }
        if (hasError) return

        viewModelScope.launch {
            _formState.update { it.copy(isSaving = true) }
            val entity = TransactionEntity(
                id = current.editingId,
                userId = userId,
                type = current.type,
                title = trimmedTitle,
                amount = parsedAmount,
                category = current.category,
                transactionDate = current.transactionDate,
                notes = current.notes.trim(),
                receiptImagePath = current.receiptImagePath,
                ocrRawText = current.ocrRawText,
                createdAt = current.originalCreatedAt ?: System.currentTimeMillis(),
            )
            repository.saveTransaction(entity)
                .onSuccess {
                    _formState.update { it.copy(isSaving = false) }
                    _snackbarMessage.value = if (current.editingId == 0L) {
                        "Transaksi berhasil disimpan ke database lokal."
                    } else {
                        "Transaksi berhasil diperbarui."
                    }
                    onSaved()
                }
                .onFailure { err ->
                    _formState.update { it.copy(isSaving = false) }
                    _snackbarMessage.value = err.localizedMessage ?: "Gagal menyimpan transaksi."
                }
        }
    }

    fun deleteTransaction(entity: TransactionEntity, onDeleted: () -> Unit = {}) {
        viewModelScope.launch {
            repository.deleteTransaction(entity)
                .onSuccess {
                    _snackbarMessage.value = "Transaksi dihapus dari penyimpanan lokal."
                    onDeleted()
                }
                .onFailure { err ->
                    _snackbarMessage.value = err.localizedMessage ?: "Gagal menghapus transaksi."
                }
        }
    }

    fun showMessage(message: String) {
        _snackbarMessage.value = message
    }

    fun consumeSnackbar() {
        _snackbarMessage.value = null
    }
}
