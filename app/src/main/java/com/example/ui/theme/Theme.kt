package com.example.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp

@Immutable
data class ArusKasSemanticColors(
    val income: Color,
    val incomeContainer: Color,
    val onIncomeContainer: Color,
    val expense: Color,
    val expenseContainer: Color,
    val onExpenseContainer: Color,
    val warning: Color,
    val warningContainer: Color,
    val chartColors: List<Color>,
)

val LocalArusKasColors = staticCompositionLocalOf {
    ArusKasSemanticColors(
        income = EmeraldPrimaryLight,
        incomeContainer = EmeraldContainerLight,
        onIncomeContainer = OnEmeraldContainerLight,
        expense = ExpenseCoralLight,
        expenseContainer = ExpenseContainerLight,
        onExpenseContainer = OnExpenseContainerLight,
        warning = AmberTertiaryLight,
        warningContainer = AmberContainerLight,
        chartColors = ChartPalette,
    )
}

private val LightColorScheme = lightColorScheme(
    primary = EmeraldPrimaryLight,
    onPrimary = OnEmeraldLight,
    primaryContainer = EmeraldContainerLight,
    onPrimaryContainer = OnEmeraldContainerLight,
    secondary = SlateSecondaryLight,
    onSecondary = OnSlateSecondaryLight,
    secondaryContainer = SlateContainerLight,
    onSecondaryContainer = OnSlateContainerLight,
    tertiary = AmberTertiaryLight,
    onTertiary = OnAmberTertiaryLight,
    tertiaryContainer = AmberContainerLight,
    onTertiaryContainer = OnAmberContainerLight,
    error = ExpenseCoralLight,
    onError = OnExpenseCoralLight,
    errorContainer = ExpenseContainerLight,
    onErrorContainer = OnExpenseContainerLight,
    background = AlabasterBackgroundLight,
    onBackground = InkOnSurfaceLight,
    surface = SurfaceElevatedLight,
    onSurface = InkOnSurfaceLight,
    surfaceVariant = SurfaceVariantWarmLight,
    onSurfaceVariant = MutedInkLight,
    surfaceContainerLow = SurfaceContainerLowLight,
    surfaceContainer = SurfaceElevatedLight,
    surfaceContainerHigh = SurfaceContainerHighLight,
    outline = SubtleOutlineLight,
)

private val DarkColorScheme = darkColorScheme(
    primary = EmeraldPrimaryDark,
    onPrimary = OnEmeraldDark,
    primaryContainer = EmeraldContainerDark,
    onPrimaryContainer = OnEmeraldContainerDark,
    secondary = SlateSecondaryDark,
    onSecondary = OnSlateSecondaryDark,
    secondaryContainer = SlateContainerDark,
    onSecondaryContainer = OnSlateContainerDark,
    tertiary = AmberTertiaryDark,
    onTertiary = OnAmberTertiaryDark,
    tertiaryContainer = AmberContainerDark,
    onTertiaryContainer = OnAmberContainerDark,
    error = ExpenseCoralDark,
    onError = OnExpenseCoralDark,
    errorContainer = ExpenseContainerDark,
    onErrorContainer = OnExpenseContainerDark,
    background = DeepSlateBackgroundDark,
    onBackground = InkOnSurfaceDark,
    surface = SurfaceElevatedDark,
    onSurface = InkOnSurfaceDark,
    surfaceVariant = SurfaceVariantDark,
    onSurfaceVariant = MutedInkDark,
    surfaceContainerLow = SurfaceContainerLowDark,
    surfaceContainer = SurfaceElevatedDark,
    surfaceContainerHigh = SurfaceContainerHighDark,
    outline = SubtleOutlineDark,
)

private val LightSemanticColors = ArusKasSemanticColors(
    income = EmeraldPrimaryLight,
    incomeContainer = EmeraldContainerLight,
    onIncomeContainer = OnEmeraldContainerLight,
    expense = ExpenseCoralLight,
    expenseContainer = ExpenseContainerLight,
    onExpenseContainer = OnExpenseContainerLight,
    warning = AmberTertiaryLight,
    warningContainer = AmberContainerLight,
    chartColors = ChartPalette,
)

private val DarkSemanticColors = ArusKasSemanticColors(
    income = EmeraldPrimaryDark,
    incomeContainer = EmeraldContainerDark,
    onIncomeContainer = OnEmeraldContainerDark,
    expense = ExpenseCoralDark,
    expenseContainer = ExpenseContainerDark,
    onExpenseContainer = OnExpenseContainerDark,
    warning = AmberTertiaryDark,
    warningContainer = AmberContainerDark,
    chartColors = ChartPalette,
)

val ArusKasShapes = Shapes(
    small = RoundedCornerShape(10.dp),
    medium = RoundedCornerShape(16.dp),
    large = RoundedCornerShape(22.dp),
    extraLarge = RoundedCornerShape(28.dp),
)

@Composable
fun ArusKasTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit,
) {
    val colorScheme = if (darkTheme) DarkColorScheme else LightColorScheme
    val semanticColors = if (darkTheme) DarkSemanticColors else LightSemanticColors

    CompositionLocalProvider(LocalArusKasColors provides semanticColors) {
        MaterialTheme(
            colorScheme = colorScheme,
            typography = AppTypography,
            shapes = ArusKasShapes,
            content = content,
        )
    }
}
