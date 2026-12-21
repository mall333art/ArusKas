package com.example.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.History
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.example.R
import com.example.data.model.ArusKasCategories
import com.example.data.model.TransactionEntity
import com.example.data.model.TransactionType
import com.example.ui.components.EmptyStateView
import com.example.ui.components.MonthSelectorHeader
import com.example.ui.components.TransactionRowCard
import com.example.ui.viewmodel.ArusKasUiState

@Composable
fun HistoryScreen(
    uiState: ArusKasUiState,
    onPreviousMonth: () -> Unit,
    onNextMonth: () -> Unit,
    onSearchQueryChange: (String) -> Unit,
    onTypeFilterChange: (TransactionType?) -> Unit,
    onCategoryFilterChange: (String?) -> Unit,
    onTransactionClick: (TransactionEntity) -> Unit,
    modifier: Modifier = Modifier,
) {
    val availableCategories = when (uiState.typeFilter) {
        TransactionType.EXPENSE -> ArusKasCategories.expenseCategories
        TransactionType.INCOME -> ArusKasCategories.incomeCategories
        null -> (ArusKasCategories.expenseCategories + ArusKasCategories.incomeCategories).distinct()
    }

    LazyColumn(
        modifier = modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        item {
            Text(
                text = stringResource(R.string.history_title),
                style = MaterialTheme.typography.headlineMedium,
                color = MaterialTheme.colorScheme.onBackground,
            )
        }

        item {
            MonthSelectorHeader(
                year = uiState.selectedYear,
                monthZeroBased = uiState.selectedMonthZeroBased,
                onPreviousMonth = onPreviousMonth,
                onNextMonth = onNextMonth,
            )
        }

        item {
            OutlinedTextField(
                value = uiState.searchQuery,
                onValueChange = onSearchQueryChange,
                placeholder = { Text(stringResource(R.string.history_search_hint)) },
                leadingIcon = {
                    Icon(
                        imageVector = Icons.Rounded.Search,
                        contentDescription = null,
                    )
                },
                trailingIcon = {
                    if (uiState.searchQuery.isNotEmpty()) {
                        IconButton(onClick = { onSearchQueryChange("") }) {
                            Icon(
                                imageVector = Icons.Rounded.Close,
                                contentDescription = "Hapus pencarian",
                            )
                        }
                    }
                },
                singleLine = true,
                shape = MaterialTheme.shapes.medium,
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("history_search_input"),
            )
        }

        item {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    FilterChip(
                        selected = uiState.typeFilter == null,
                        onClick = { onTypeFilterChange(null) },
                        label = { Text(stringResource(R.string.history_filter_all)) },
                    )
                    FilterChip(
                        selected = uiState.typeFilter == TransactionType.EXPENSE,
                        onClick = { onTypeFilterChange(TransactionType.EXPENSE) },
                        label = { Text(TransactionType.EXPENSE.label) },
                    )
                    FilterChip(
                        selected = uiState.typeFilter == TransactionType.INCOME,
                        onClick = { onTypeFilterChange(TransactionType.INCOME) },
                        label = { Text(TransactionType.INCOME.label) },
                    )
                }

                LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    item {
                        FilterChip(
                            selected = uiState.categoryFilter == null,
                            onClick = { onCategoryFilterChange(null) },
                            label = { Text("Semua Kategori") },
                        )
                    }
                    items(availableCategories) { category ->
                        FilterChip(
                            selected = uiState.categoryFilter == category,
                            onClick = {
                                val next = if (uiState.categoryFilter == category) null else category
                                onCategoryFilterChange(next)
                            },
                            label = { Text(category) },
                        )
                    }
                }
            }
        }

        if (uiState.filteredHistory.isEmpty()) {
            item {
                EmptyStateView(
                    icon = Icons.Rounded.History,
                    title = "Belum ada data ditemukan",
                    description = stringResource(R.string.history_empty),
                    modifier = Modifier.padding(top = 8.dp),
                )
            }
        } else {
            items(uiState.filteredHistory, key = { it.id }) { tx ->
                TransactionRowCard(
                    transaction = tx,
                    onClick = { onTransactionClick(tx) },
                )
            }
        }

        item { Spacer(modifier = Modifier.height(72.dp)) }
    }
}
