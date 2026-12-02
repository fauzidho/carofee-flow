import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../services/auth_service.dart';

class AddProductionScreen extends StatefulWidget {
  final String? initialDate;
  const AddProductionScreen({super.key, this.initialDate});

  @override
  State<AddProductionScreen> createState() => _AddProductionScreenState();
}

class _AddProductionScreenState extends State<AddProductionScreen> {
  final _formKey = GlobalKey<FormState>();
  final store = DataStore();

  final _productNameController = TextEditingController();
  final _qtyController = TextEditingController();
  final _dateController = TextEditingController();
  final _expiredDateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    
    // Set initial dates
    final now = DateTime.now();
    if (widget.initialDate != null) {
      _dateController.text = widget.initialDate!;
      final parsed = DateTime.tryParse(widget.initialDate!) ?? now;
      final expired = parsed.add(const Duration(days: 3));
      _expiredDateController.text = "${expired.year}-${expired.month.toString().padLeft(2, '0')}-${expired.day.toString().padLeft(2, '0')}";
    } else {
      _dateController.text = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      final expired = now.add(const Duration(days: 3));
      _expiredDateController.text = "${expired.year}-${expired.month.toString().padLeft(2, '0')}-${expired.day.toString().padLeft(2, '0')}";
    }
  }

  @override
  void dispose() {
    _productNameController.dispose();
    _qtyController.dispose();
    _dateController.dispose();
    _expiredDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate({required bool isExpiry}) async {
    final DateTime initialDate;
    if (isExpiry) {
      DateTime baseDate = DateTime.now();
      try {
        final parts = _dateController.text.split('-');
        if (parts.length == 3) {
          baseDate = DateTime(
            int.parse(parts[0]),
            int.parse(parts[1]),
            int.parse(parts[2]),
          );
        }
      } catch (_) {}
      initialDate = baseDate.add(const Duration(days: 3));
    } else {
      initialDate = DateTime.now();
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: AppColors.darkBrown,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final dateString = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
        if (isExpiry) {
          _expiredDateController.text = dateString;
        } else {
          _dateController.text = dateString;
          // Auto-update expiry date to +3 days from new production date
          final expired = picked.add(const Duration(days: 3));
          _expiredDateController.text = "${expired.year}-${expired.month.toString().padLeft(2, '0')}-${expired.day.toString().padLeft(2, '0')}";
        }
      });
    }
  }

  Future<void> _simpanLaporan() async {
    if (_formKey.currentState!.validate()) {
      final productName = _productNameController.text.trim();
      final dateStr = _dateController.text.replaceAll('-', '');
      final prodShort = productName.replaceAll(' ', '').toUpperCase();
      final shortCode = prodShort.length > 3 ? prodShort.substring(0, 3) : prodShort;
      final generatedBatch = 'BTC-$dateStr-$shortCode';
      final currentUser = AuthService().currentUserProfile?.name ?? 'Staf';

      final newReport = ProductionReport(
        id: 'PRD-${DateTime.now().millisecondsSinceEpoch}',
        batchCode: generatedBatch,
        productName: productName,
        productionDate: _dateController.text,
        expiredDate: _expiredDateController.text,
        quantity: int.parse(_qtyController.text),
        responsiblePerson: currentUser,
      );

      try {
        await store.addProduction(newReport);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Laporan produksi $productName [$generatedBatch] berhasil disimpan!'),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('GAGAL menyimpan: $e'),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Produksi'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Product Field
                CustomTextField(
                  label: 'Nama Produk',
                  hintText: 'Masukkan nama produk (misal: Roti Sobek)',
                  controller: _productNameController,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama produk wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Qty Field
                CustomTextField(
                  label: 'Jumlah Produksi (Pcs)',
                  hintText: 'Masukkan jumlah (misal: 100)',
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Jumlah produksi wajib diisi';
                    }
                    if (int.tryParse(value) == null || int.parse(value) <= 0) {
                      return 'Jumlah produksi harus berupa angka positif';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Date Fields Row
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        label: 'Tanggal Produksi',
                        controller: _dateController,
                        readOnly: true,
                        suffixIcon: const Icon(Icons.calendar_today, size: 18, color: AppColors.textSecondary),
                        onTap: () => _selectDate(isExpiry: false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        label: 'Tanggal Expired',
                        controller: _expiredDateController,
                        readOnly: true,
                        suffixIcon: const Icon(Icons.event_busy, size: 18, color: AppColors.textSecondary),
                        onTap: () => _selectDate(isExpiry: true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                CustomButton(
                  text: 'Simpan Laporan',
                  onPressed: _simpanLaporan,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
