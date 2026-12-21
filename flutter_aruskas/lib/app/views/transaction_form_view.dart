import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/auth_controller.dart';
import '../controllers/finance_controller.dart';
import '../controllers/transaction_form_controller.dart';
import '../models/transaction_model.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';
import '../utils/format_utils.dart';

class TransactionFormView extends StatefulWidget {
  const TransactionFormView({
    super.key,
    required this.databaseService,
    required this.ocrService,
    required this.authController,
    required this.financeController,
    this.initialTransaction,
    this.openCameraOnStart = false,
  });

  final DatabaseService databaseService;
  final OcrService ocrService;
  final AuthController authController;
  final FinanceController financeController;
  final TransactionModel? initialTransaction;
  final bool openCameraOnStart;

  @override
  State<TransactionFormView> createState() => _TransactionFormViewState();
}

class _TransactionFormViewState extends State<TransactionFormView> {
  late final TransactionFormController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TransactionFormController(
      databaseService: widget.databaseService,
      ocrService: widget.ocrService,
      authController: widget.authController,
      financeController: widget.financeController,
      initialTransaction: widget.initialTransaction,
      openCameraOnStart: widget.openCameraOnStart,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final result = await _controller.saveTransaction();
    if (!mounted) return;
    if (result.saved) {
      Navigator.of(context).pop(result.message);
    } else if (result.message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final isEditing = _controller.editingId != null;
        final selectedType = _controller.type;
        final categories = ArusKasCategories.forType(selectedType);
        final receiptPath = _controller.receiptImagePath;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              isEditing
                  ? 'Edit Transaksi'
                  : (receiptPath != null ? 'Hasil Scan Nota' : 'Catat Transaksi'),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Pengeluaran'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Pemasukan'),
                  ),
                ],
                selected: {selectedType},
                onSelectionChanged: (set) => _controller.setType(set.first),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.receipt_long_rounded),
                          SizedBox(width: 8),
                          Text(
                            'Pindai Nota / Struk (OCR Offline)',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _controller.pickAndScanReceipt(
                                ImageSource.camera,
                              ),
                              icon: const Icon(Icons.camera_alt_rounded),
                              label: const Text('Kamera'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _controller.pickAndScanReceipt(
                                ImageSource.gallery,
                              ),
                              icon: const Icon(Icons.photo_library_rounded),
                              label: const Text('Galeri'),
                            ),
                          ),
                        ],
                      ),
                      if (_controller.isScanningOcr) ...[
                        const SizedBox(height: 10),
                        const LinearProgressIndicator(),
                        const SizedBox(height: 6),
                        const Text('Membaca teks nota secara offline…'),
                      ],
                      if (_controller.ocrFeedback != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _controller.ocrFeedback!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                      if (receiptPath != null &&
                          File(receiptPath).existsSync()) ...[
                        const SizedBox(height: 10),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(receiptPath),
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          ),
                          title: const Text('Bukti nota terlampir'),
                          subtitle: const Text('Tersimpan lokal di perangkat'),
                          trailing: IconButton(
                            onPressed: _controller.clearReceipt,
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Hapus lampiran nota',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller.amountController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixText: 'Rp ',
                  errorText: _controller.amountError,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller.titleController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Judul / Merchant',
                  hintText: 'Contoh: Warung Makan, Indomaret, Gaji',
                  errorText: _controller.titleError,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Kategori',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: categories.map((cat) {
                  return FilterChip(
                    selected: _controller.category == cat,
                    onSelected: (_) => _controller.setCategory(cat),
                    avatar: Icon(ArusKasCategories.iconFor(cat), size: 16),
                    label: Text(cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_today_rounded),
                  title: const Text('Tanggal'),
                  subtitle: Text(
                    FormatUtils.formatDateFull(_controller.transactionDate),
                  ),
                  trailing: const Text('Ubah'),
                  onTap: () async {
                    final current = DateTime.fromMillisecondsSinceEpoch(
                      _controller.transactionDate,
                    );
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: current,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      _controller.setDate(picked);
                    }
                  },
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller.notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                  hintText: 'Tambahkan detail item atau keterangan…',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _controller.isSaving || _controller.isScanningOcr
                    ? null
                    : _handleSave,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: _controller.isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(isEditing ? 'Perbarui Transaksi' : 'Simpan Transaksi'),
              ),
            ],
          ),
        );
      },
    );
  }
}
