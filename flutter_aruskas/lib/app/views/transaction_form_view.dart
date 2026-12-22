import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/transaction_form_controller.dart';
import '../models/transaction_model.dart';
import '../utils/format_utils.dart';
import '../utils/platform_file_helper.dart';

class TransactionFormView extends GetView<TransactionFormController> {
  const TransactionFormView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isEditing = controller.editingId.value != null;
      final selectedType = controller.type.value;
      final categories = ArusKasCategories.forType(selectedType);
      final receiptPath = controller.receiptImagePath.value;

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
              onSelectionChanged: (set) => controller.setType(set.first),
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
                            onPressed: () => controller
                                .pickAndScanReceipt(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_rounded),
                            label: const Text('Kamera'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => controller
                                .pickAndScanReceipt(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_rounded),
                            label: const Text('Galeri'),
                          ),
                        ),
                      ],
                    ),
                    if (controller.isScanningOcr.value) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 6),
                      const Text('Membaca teks nota secara offline…'),
                    ],
                    if (controller.ocrFeedback.value != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        controller.ocrFeedback.value!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                    if (receiptPath != null &&
                        localFileExists(receiptPath)) ...[
                      const SizedBox(height: 10),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: buildReceiptImageWidget(
                            receiptPath,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                        title: const Text('Bukti nota terlampir'),
                        subtitle: const Text('Tersimpan lokal di perangkat'),
                        trailing: IconButton(
                          onPressed: controller.clearReceipt,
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
              controller: controller.amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Nominal (Rp)',
                prefixText: 'Rp ',
                errorText: controller.amountError.value,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller.titleController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Judul / Merchant',
                hintText: 'Contoh: Warung Makan, Indomaret, Gaji',
                errorText: controller.titleError.value,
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
                  selected: controller.category.value == cat,
                  onSelected: (_) => controller.setCategory(cat),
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
                  FormatUtils.formatDateFull(controller.transactionDate.value),
                ),
                trailing: const Text('Ubah'),
                onTap: () async {
                  final current = DateTime.fromMillisecondsSinceEpoch(
                    controller.transactionDate.value,
                  );
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: current,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
                  );
                  if (picked != null) {
                    controller.setDate(picked);
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller.notesController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan (Opsional)',
                hintText: 'Tambahkan detail item atau keterangan…',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: controller.isSaving.value ||
                      controller.isScanningOcr.value
                  ? null
                  : controller.saveTransaction,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              icon: controller.isSaving.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label:
                  Text(isEditing ? 'Perbarui Transaksi' : 'Simpan Transaksi'),
            ),
          ],
        ),
      );
    });
  }
}
