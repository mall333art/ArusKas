package com.example

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.AccountCircle
import androidx.compose.material.icons.outlined.BarChart
import androidx.compose.material.icons.outlined.History
import androidx.compose.material.icons.outlined.Home
import androidx.compose.material.icons.rounded.AccountCircle
import androidx.compose.material.icons.rounded.Add
import androidx.compose.material.icons.rounded.BarChart
import androidx.compose.material.icons.rounded.History
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationRail
import androidx.compose.material3.NavigationRailItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.credentials.CredentialManager
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.example.auth.signOutFromFirebase
import com.example.data.local.ArusKasDatabase
import com.example.data.model.TransactionEntity
import com.example.data.model.TransactionType
import com.example.data.repository.TransactionRepository
import com.example.service.NetworkMonitor
import com.example.ui.screens.CameraCaptureScreen
import com.example.ui.screens.HistoryScreen
import com.example.ui.screens.HomeScreen
import com.example.ui.screens.ProfileScreen
import com.example.ui.screens.ReportScreen
import com.example.ui.screens.TransactionDetailScreen
import com.example.ui.screens.TransactionFormScreen
import com.example.ui.theme.ArusKasTheme
import com.example.ui.viewmodel.ArusKasViewModel
import com.google.firebase.Firebase
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.FirebaseUser
import com.google.firebase.auth.auth

private enum class ArusKasTab(
    val labelRes: Int,
    val selectedIcon: ImageVector,
    val unselectedIcon: ImageVector,
    val testTag: String,
) {
    HOME(R.string.nav_home, Icons.Rounded.Home, Icons.Outlined.Home, "nav_tab_home"),
    HISTORY(R.string.nav_history, Icons.Rounded.History, Icons.Outlined.History, "nav_tab_history"),
    REPORT(R.string.nav_report, Icons.Rounded.BarChart, Icons.Outlined.BarChart, "nav_tab_report"),
    PROFILE(R.string.nav_profile, Icons.Rounded.AccountCircle, Icons.Outlined.AccountCircle, "nav_tab_profile"),
}

private sealed interface ActiveOverlay {
    data object None : ActiveOverlay
    data object TransactionForm : ActiveOverlay
    data object CameraScanner : ActiveOverlay
    data class TransactionDetail(val transactionId: Long) : ActiveOverlay
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            ArusKasTheme {
                AppContent()
            }
        }
    }
}

@Composable
fun AppContent() {
    val context = LocalContext.current
    val isOnline by NetworkMonitor.observeOnlineStatus(context)
        .collectAsStateWithLifecycle(initialValue = NetworkMonitor.isOnline(context))

    val repository = remember(context) {
        val db = ArusKasDatabase.getInstance(context)
        TransactionRepository(db.transactionDao())
    }

    var currentUser by remember { mutableStateOf<FirebaseUser?>(Firebase.auth.currentUser) }
    var currentTab by remember { mutableStateOf(ArusKasTab.HOME) }
    val snackbarHostState = remember { SnackbarHostState() }

    DisposableEffect(Unit) {
        val listener = FirebaseAuth.AuthStateListener { auth ->
            currentUser = auth.currentUser
        }
        Firebase.auth.addAuthStateListener(listener)
        onDispose { Firebase.auth.removeAuthStateListener(listener) }
    }

    // Automatically merge any local guest transactions into the newly signed-in Google account
    LaunchedEffect(currentUser?.uid) {
        val uid = currentUser?.uid ?: return@LaunchedEffect
        repository.migrateGuestTransactionsToUser(uid).onSuccess { migratedCount ->
            if (migratedCount > 0) {
                snackbarHostState.showSnackbar(
                    "$migratedCount catatan lokal digabungkan ke akun Google Anda.",
                )
            }
        }
    }

    val activeUserId = currentUser?.uid ?: TransactionRepository.LOCAL_GUEST_USER_ID

    key(activeUserId) {
        ArusKasShell(
            activeUserId = activeUserId,
            currentUser = currentUser,
            isOnline = isOnline,
            repository = repository,
            currentTab = currentTab,
            onTabChange = { currentTab = it },
            snackbarHostState = snackbarHostState,
            onAuthStateRefreshed = { currentUser = Firebase.auth.currentUser },
            onSignedOutToHome = {
                currentUser = null
                currentTab = ArusKasTab.HOME
            },
        )
    }
}

@Composable
private fun ArusKasShell(
    activeUserId: String,
    currentUser: FirebaseUser?,
    isOnline: Boolean,
    repository: TransactionRepository,
    currentTab: ArusKasTab,
    onTabChange: (ArusKasTab) -> Unit,
    snackbarHostState: SnackbarHostState,
    onAuthStateRefreshed: () -> Unit,
    onSignedOutToHome: () -> Unit,
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val credentialManager = remember(context) { CredentialManager.create(context) }

    val viewModel: ArusKasViewModel = viewModel(
        key = activeUserId,
        factory = viewModelFactory {
            initializer {
                ArusKasViewModel(userId = activeUserId, repository = repository)
            }
        },
    )

    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val formState by viewModel.formState.collectAsStateWithLifecycle()
    val snackbarMessage by viewModel.snackbarMessage.collectAsStateWithLifecycle()

    var activeOverlay by remember { mutableStateOf<ActiveOverlay>(ActiveOverlay.None) }

    LaunchedEffect(snackbarMessage) {
        val message = snackbarMessage ?: return@LaunchedEffect
        snackbarHostState.showSnackbar(message)
        viewModel.consumeSnackbar()
    }

    BoxWithConstraints(modifier = Modifier.fillMaxSize()) {
        val useNavigationRail = maxWidth >= 600.dp

        Scaffold(
            contentWindowInsets = WindowInsets.safeDrawing,
            snackbarHost = { SnackbarHost(hostState = snackbarHostState) },
            bottomBar = {
                if (!useNavigationRail && activeOverlay == ActiveOverlay.None) {
                    NavigationBar {
                        ArusKasTab.entries.forEach { tab ->
                            val selected = currentTab == tab
                            NavigationBarItem(
                                selected = selected,
                                onClick = { onTabChange(tab) },
                                icon = {
                                    Icon(
                                        imageVector = if (selected) tab.selectedIcon else tab.unselectedIcon,
                                        contentDescription = stringResource(tab.labelRes),
                                    )
                                },
                                label = { Text(stringResource(tab.labelRes)) },
                                modifier = Modifier.testTag(tab.testTag),
                            )
                        }
                    }
                }
            },
            floatingActionButton = {
                if (activeOverlay == ActiveOverlay.None && currentTab != ArusKasTab.PROFILE) {
                    FloatingActionButton(
                        onClick = {
                            viewModel.startNewTransaction(TransactionType.EXPENSE)
                            activeOverlay = ActiveOverlay.TransactionForm
                        },
                        containerColor = MaterialTheme.colorScheme.primary,
                        contentColor = MaterialTheme.colorScheme.onPrimary,
                        modifier = Modifier.testTag("fab_add_transaction"),
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Add,
                            contentDescription = stringResource(R.string.entry_title_add),
                        )
                    }
                }
            },
        ) { innerPadding ->
            Row(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding),
            ) {
                if (useNavigationRail) {
                    NavigationRail(modifier = Modifier.fillMaxHeight()) {
                        ArusKasTab.entries.forEach { tab ->
                            val selected = currentTab == tab
                            NavigationRailItem(
                                selected = selected,
                                onClick = { onTabChange(tab) },
                                icon = {
                                    Icon(
                                        imageVector = if (selected) tab.selectedIcon else tab.unselectedIcon,
                                        contentDescription = stringResource(tab.labelRes),
                                    )
                                },
                                label = { Text(stringResource(tab.labelRes)) },
                                modifier = Modifier.testTag(tab.testTag),
                            )
                        }
                    }
                }

                Box(
                    modifier = Modifier.fillMaxSize(),
                    contentAlignment = Alignment.TopCenter,
                ) {
                    val contentModifier = Modifier
                        .widthIn(max = 840.dp)
                        .fillMaxSize()

                    val openDetail: (TransactionEntity) -> Unit = { tx ->
                        activeOverlay = ActiveOverlay.TransactionDetail(tx.id)
                    }

                    val greetingName = currentUser?.displayName?.takeIf { it.isNotBlank() }
                        ?: currentUser?.email?.takeIf { it.isNotBlank() }
                        ?: "Pengguna"

                    when (currentTab) {
                        ArusKasTab.HOME -> HomeScreen(
                            uiState = uiState,
                            userDisplayName = greetingName,
                            isOnline = isOnline,
                            onPreviousMonth = { viewModel.shiftMonth(-1) },
                            onNextMonth = { viewModel.shiftMonth(1) },
                            onScanReceiptClick = {
                                viewModel.startNewTransaction(TransactionType.EXPENSE)
                                activeOverlay = ActiveOverlay.CameraScanner
                            },
                            onManualEntryClick = {
                                viewModel.startNewTransaction(TransactionType.EXPENSE)
                                activeOverlay = ActiveOverlay.TransactionForm
                            },
                            onSeeAllHistoryClick = { onTabChange(ArusKasTab.HISTORY) },
                            onTransactionClick = openDetail,
                            modifier = contentModifier,
                        )

                        ArusKasTab.HISTORY -> HistoryScreen(
                            uiState = uiState,
                            onPreviousMonth = { viewModel.shiftMonth(-1) },
                            onNextMonth = { viewModel.shiftMonth(1) },
                            onSearchQueryChange = viewModel::updateSearchQuery,
                            onTypeFilterChange = viewModel::updateTypeFilter,
                            onCategoryFilterChange = viewModel::updateCategoryFilter,
                            onTransactionClick = openDetail,
                            modifier = contentModifier,
                        )

                        ArusKasTab.REPORT -> ReportScreen(
                            uiState = uiState,
                            onPreviousMonth = { viewModel.shiftMonth(-1) },
                            onNextMonth = { viewModel.shiftMonth(1) },
                            onShowMessage = viewModel::showMessage,
                            modifier = contentModifier,
                        )

                        ArusKasTab.PROFILE -> ProfileScreen(
                            user = currentUser,
                            uiState = uiState,
                            isOnline = isOnline,
                            onSignInSuccess = onAuthStateRefreshed,
                            onSignOutClick = {
                                signOutFromFirebase(
                                    credentialManager = credentialManager,
                                    scope = scope,
                                    onSignOutComplete = onSignedOutToHome,
                                )
                            },
                            modifier = contentModifier,
                        )
                    }
                }
            }
        }

        AnimatedVisibility(
            visible = activeOverlay is ActiveOverlay.TransactionDetail,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            val detailOverlay = activeOverlay as? ActiveOverlay.TransactionDetail
            val tx = detailOverlay?.let { target ->
                uiState.monthlyTransactions.firstOrNull { it.id == target.transactionId }
                    ?: uiState.filteredHistory.firstOrNull { it.id == target.transactionId }
            }
            if (tx != null) {
                TransactionDetailScreen(
                    transaction = tx,
                    onEditClick = {
                        viewModel.startEditTransaction(tx)
                        activeOverlay = ActiveOverlay.TransactionForm
                    },
                    onDeleteConfirm = {
                        viewModel.deleteTransaction(tx) {
                            activeOverlay = ActiveOverlay.None
                        }
                    },
                    onClose = { activeOverlay = ActiveOverlay.None },
                )
            }
        }

        AnimatedVisibility(
            visible = activeOverlay == ActiveOverlay.TransactionForm,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            TransactionFormScreen(
                formState = formState,
                onTypeChange = viewModel::updateFormType,
                onTitleChange = viewModel::updateFormTitle,
                onAmountChange = viewModel::updateFormAmount,
                onCategoryChange = viewModel::updateFormCategory,
                onDateChange = viewModel::updateFormDate,
                onNotesChange = viewModel::updateFormNotes,
                onOpenCameraClick = { activeOverlay = ActiveOverlay.CameraScanner },
                onGalleryImagePicked = { uri -> viewModel.processReceiptUri(context, uri) },
                onClearReceipt = viewModel::clearReceiptFromForm,
                onSaveClick = {
                    viewModel.saveCurrentForm {
                        activeOverlay = ActiveOverlay.None
                    }
                },
                onClose = { activeOverlay = ActiveOverlay.None },
            )
        }

        AnimatedVisibility(
            visible = activeOverlay == ActiveOverlay.CameraScanner,
            enter = fadeIn(),
            exit = fadeOut(),
        ) {
            CameraCaptureScreen(
                onImageCaptured = { uri ->
                    viewModel.processReceiptUri(context, uri)
                    activeOverlay = ActiveOverlay.TransactionForm
                },
                onClose = { activeOverlay = ActiveOverlay.TransactionForm },
            )
        }
    }
}
