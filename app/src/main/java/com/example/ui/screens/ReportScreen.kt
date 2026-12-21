package com.example.ui.screens

import android.content.Intent
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.BarChart
import androidx.compose.material.icons.rounded.FileDownload
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material3.Button
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.service.CsvExportService
import com.example.ui.components.EmptyStateView
import com.example.ui.components.MonthSelectorHeader
import com.example.ui.theme.LocalArusKasColors
import com.example.ui.theme.MonetaryAmountStyle
import com.example.ui.viewmodel.ArusKasUiState
import com.example.ui.viewmodel.CategorySummary
import com.example.ui.viewmodel.DailyCashflowPoint
import com.example.util.formatMonthYear
import com.example.util.formatRupiah
import com.example.util.formatRupiahCompact
import kotlinx.coroutines.launch

@Composable
fun ReportScreen(
    uiState: ArusKasUiState,
    onPreviousMonth: () -> Unit,
    onNextMonth: () -> Unit,
    onShowMessage: (String) -> Unit,
    modifier: Modifier = Modifier,
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val semantic = LocalArusKasColors.current
    val monthLabel = formatMonthYear(uiState.selectedYear, uiState.selectedMonthZeroBased)
    val suggestedFileName = "ArusKas_${monthLabel.replace(" ", "_")}.csv"

    val createCsvLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.CreateDocument("text/csv"),
    ) { uri ->
        if (uri != null) {
            scope.launch {
                CsvExportService.writeCsvToUri(context, uri, uiState.monthlyTransactions)
                    .onSuccess { onShowMessage(context.getString(R.string.report_export_success)) }
                    .onFailure { err ->
                        onShowMessage(err.localizedMessage ?: "Gagal mengekspor CSV.")
                    }
            }
        }
    }

    LazyColumn(
        modifier = modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp),
    ) {
        item {
            Text(
                text = stringResource(R.string.report_title),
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
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Button(
                    onClick = {
                        if (uiState.monthlyTransactions.isEmpty()) {
                            onShowMessage(context.getString(R.string.report_export_empty))
                        } else {
                            createCsvLauncher.launch(suggestedFileName)
                        }
                    },
                    shape = MaterialTheme.shapes.medium,
                    modifier = Modifier
                        .weight(1f)
                        .height(50.dp)
                        .testTag("report_export_csv_button"),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.FileDownload,
                        contentDescription = null,
                        modifier = Modifier.size(18.dp),
                    )
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(stringResource(R.string.report_export_csv))
                }

                OutlinedButton(
                    onClick = {
                        if (uiState.monthlyTransactions.isEmpty()) {
                            onShowMessage(context.getString(R.string.report_export_empty))
                        } else {
                            scope.launch {
                                CsvExportService.createShareableCsvUri(
                                    context = context,
                                    fileName = suggestedFileName,
                                    transactions = uiState.monthlyTransactions,
                                ).onSuccess { shareUri ->
                                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                        type = "text/csv"
                                        putExtra(Intent.EXTRA_STREAM, shareUri)
                                        putExtra(Intent.EXTRA_SUBJECT, "Laporan $monthLabel")
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                    context.startActivity(
                                        Intent.createChooser(shareIntent, "Bagikan Laporan CSV"),
                                    )
                                }.onFailure { err ->
                                    onShowMessage(err.localizedMessage ?: "Gagal membagikan CSV.")
                                }
                            }
                        }
                    },
                    shape = MaterialTheme.shapes.medium,
                    modifier = Modifier
                        .weight(1f)
                        .height(50.dp)
                        .testTag("report_share_csv_button"),
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Share,
                        contentDescription = null,
                        modifier = Modifier.size(18.dp),
                    )
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(stringResource(R.string.report_share_csv))
                }
            }
        }

        item {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                SummaryStatCard(
                    label = stringResource(R.string.home_income),
                    amount = formatRupiahCompact(uiState.totalIncome),
                    accentColor = semantic.income,
                    modifier = Modifier.weight(1f),
                )
                SummaryStatCard(
                    label = stringResource(R.string.home_expense),
                    amount = formatRupiahCompact(uiState.totalExpense),
                    accentColor = semantic.expense,
                    modifier = Modifier.weight(1f),
                )
                SummaryStatCard(
                    label = "Selisih",
                    amount = formatRupiahCompact(uiState.netBalance),
                    accentColor = if (uiState.netBalance >= 0L) semantic.income else semantic.expense,
                    modifier = Modifier.weight(1f),
                )
            }
        }

        if (uiState.monthlyTransactions.isEmpty()) {
            item {
                EmptyStateView(
                    icon = Icons.Rounded.BarChart,
                    title = "Belum ada grafik bulan ini",
                    description = "Catat pemasukan atau pindai nota pengeluaran pada bulan ini untuk melihat visualisasi arus kas.",
                )
            }
        } else {
            item {
                MonthlyCashflowBarCard(points = uiState.dailyCashflow)
            }

            if (uiState.expenseByCategory.isNotEmpty()) {
                item {
                    CategoryDonutCard(
                        totalExpense = uiState.totalExpense,
                        categories = uiState.expenseByCategory,
                    )
                }
            }
        }

        item { Spacer(modifier = Modifier.height(72.dp)) }
    }
}

@Composable
private fun SummaryStatCard(
    label: String,
    amount: String,
    accentColor: androidx.compose.ui.graphics.Color,
    modifier: Modifier = Modifier,
) {
    Surface(
        shape = MaterialTheme.shapes.medium,
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp,
        modifier = modifier,
    ) {
        Column(
            modifier = Modifier.padding(12.dp),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Text(
                text = label,
                style = MaterialTheme.typography.labelSmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            Text(
                text = amount,
                style = MonetaryAmountStyle.copy(fontSize = 14.sp),
                color = accentColor,
                maxLines = 1,
            )
        }
    }
}

@Composable
private fun MonthlyCashflowBarCard(
    points: List<DailyCashflowPoint>,
) {
    val semantic = LocalArusKasColors.current
    val gridColor = MaterialTheme.colorScheme.outline.copy(alpha = 0.35f)
    val maxVal = points.maxOfOrNull { maxOf(it.income, it.expense) }?.coerceAtLeast(1L) ?: 1L
    val animProgress by animateFloatAsState(
        targetValue = 1f,
        animationSpec = tween(durationMillis = 550),
        label = "bar_chart_anim",
    )

    Surface(
        shape = MaterialTheme.shapes.large,
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(
            modifier = Modifier.padding(18.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = stringResource(R.string.report_monthly_flow),
                    style = MaterialTheme.typography.titleMedium,
                )
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    LegendDot(color = semantic.income, label = "Masuk")
                    LegendDot(color = semantic.expense, label = "Keluar")
                }
            }

            Canvas(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(170.dp),
            ) {
                val count = points.size.coerceAtLeast(1)
                val slotWidth = size.width / count
                val barWidth = (slotWidth * 0.36f).coerceIn(3f, 14f)

                // Horizontal reference lines
                listOf(0.25f, 0.5f, 0.75f, 1f).forEach { ratio ->
                    val y = size.height * (1f - ratio)
                    drawLine(
                        color = gridColor,
                        start = Offset(0f, y),
                        end = Offset(size.width, y),
                        strokeWidth = 1f,
                    )
                }

                points.forEachIndexed { idx, point ->
                    val centerX = idx * slotWidth + slotWidth / 2f
                    if (point.income > 0L) {
                        val h = (point.income.toFloat() / maxVal.toFloat()) * size.height * animProgress
                        drawRoundRect(
                            color = semantic.income,
                            topLeft = Offset(centerX - barWidth - 1f, size.height - h),
                            size = Size(barWidth, h),
                            cornerRadius = CornerRadius(4f, 4f),
                        )
                    }
                    if (point.expense > 0L) {
                        val h = (point.expense.toFloat() / maxVal.toFloat()) * size.height * animProgress
                        drawRoundRect(
                            color = semantic.expense,
                            topLeft = Offset(centerX + 1f, size.height - h),
                            size = Size(barWidth, h),
                            cornerRadius = CornerRadius(4f, 4f),
                        )
                    }
                }
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Text(
                    text = "Tgl 1",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Text(
                    text = "Tgl ${points.size / 2}",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Text(
                    text = "Tgl ${points.size}",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

@Composable
private fun CategoryDonutCard(
    totalExpense: Long,
    categories: List<CategorySummary>,
) {
    val palette = LocalArusKasColors.current.chartColors
    val animProgress by animateFloatAsState(
        targetValue = 1f,
        animationSpec = tween(durationMillis = 600),
        label = "donut_chart_anim",
    )

    Surface(
        shape = MaterialTheme.shapes.large,
        color = MaterialTheme.colorScheme.surface,
        tonalElevation = 1.dp,
        modifier = Modifier.fillMaxWidth(),
    ) {
        Column(
            modifier = Modifier.padding(18.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Text(
                text = stringResource(R.string.report_category_breakdown),
                style = MaterialTheme.typography.titleMedium,
            )

            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(190.dp),
                contentAlignment = Alignment.Center,
            ) {
                Canvas(modifier = Modifier.size(164.dp)) {
                    val strokeWidth = 28.dp.toPx()
                    var startAngle = -90f
                    categories.forEachIndexed { idx, item ->
                        val sweep = (item.percentage * 360f) * animProgress
                        if (sweep > 0.5f) {
                            drawArc(
                                color = palette[idx % palette.size],
                                startAngle = startAngle,
                                sweepAngle = (sweep - 2f).coerceAtLeast(1f),
                                useCenter = false,
                                style = Stroke(width = strokeWidth, cap = StrokeCap.Butt),
                            )
                        }
                        startAngle += sweep
                    }
                }

                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = "Total Keluar",
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                    Text(
                        text = formatRupiahCompact(totalExpense),
                        style = MonetaryAmountStyle.copy(fontSize = 15.sp, fontWeight = FontWeight.Bold),
                        color = MaterialTheme.colorScheme.onSurface,
                    )
                }
            }

            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                categories.forEachIndexed { idx, item ->
                    val color = palette[idx % palette.size]
                    val pctText = "${(item.percentage * 100f).toInt()}%"
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween,
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                            modifier = Modifier.weight(1f),
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(12.dp)
                                    .clip(CircleShape)
                                    .background(color),
                            )
                            Text(
                                text = item.category,
                                style = MaterialTheme.typography.bodyMedium,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                        }
                        Row(
                            horizontalArrangement = Arrangement.spacedBy(10.dp),
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            Text(
                                text = pctText,
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                            )
                            Text(
                                text = formatRupiah(item.totalAmount),
                                style = MonetaryAmountStyle.copy(fontSize = 13.sp),
                                color = MaterialTheme.colorScheme.onSurface,
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun LegendDot(
    color: androidx.compose.ui.graphics.Color,
    label: String,
) {
    Row(
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp),
    ) {
        Box(
            modifier = Modifier
                .size(9.dp)
                .clip(CircleShape)
                .background(color),
        )
        Text(
            text = label,
            style = MaterialTheme.typography.labelSmall,
            color = MaterialTheme.colorScheme.onSurfaceVariant,
        )
    }
}
