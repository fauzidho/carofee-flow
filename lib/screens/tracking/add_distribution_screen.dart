import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../services/auth_service.dart';

class AddDistributionScreen extends StatefulWidget {
  final ProductionReport? initialProduction;
  const AddDistributionScreen({super.key, this.initialProduction});

  @override
  State<AddDistributionScreen> createState() => _AddDistributionScreenState();
}

class _AddDistributionScreenState extends State<AddDistributionScreen> {
  final _formKey = GlobalKey<FormState>();
  final store = DataStore();

  ProductionReport? _selectedProduction;
  final _storeNameController = TextEditingController();
  bool _isLoading = false;
  final _qtyController = TextEditingController();
  final _dateController = TextEditingController();
  final _expiredDateController = TextEditingController();

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    _dateController.text = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final expired = now.add(const Duration(days: 3));
    _expiredDateController.text = "${expired.year}-${expired.month.toString().padLeft(2, '0')}-${expired.day.toString().padLeft(2, '0')}";

    if (widget.initialProduction != null) {
      _applyProduction(widget.initialProduction!);
    } else if (store.productions.isNotEmpty) {
      _applyProduction(store.productions.first);
    }
  }

  void _applyProduction(ProductionReport prod) {
    setState(() {
      _selectedProduction = prod;
      _expiredDateController.text = prod.expiredDate;
    });
  }

  @override
  void dispose() {
    _storeNameController.dispose();
    _qtyController.dispose();
    _dateController.dispose();
    _expiredDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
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
        _dateController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _selectExpiredDate() async {
    final current = DateTime.tryParse(_expiredDateController.text) ?? DateTime.now().add(const Duration(days: 3));
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(DateTime(2025)) ? DateTime.now() : current,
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
        _expiredDateController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

  Future<void> _simpanDistribusi() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final courierName = AuthService().currentUserProfile?.name ?? 'Kurir';
      
      final newDistribution = DistributionReport(
        id: 'DST-${DateTime.now().millisecondsSinceEpoch}',
        productionId: _selectedProduction?.id,
        batchCode: _selectedProduction?.batchCode,
        productName: _selectedProduction!.productName,
        storeName: _storeNameController.text.trim(),
        senderName: courierName,
        quantity: int.parse(_qtyController.text),
        distributionDate: _dateController.text,
        expiredDate: _expiredDateController.text,
      );

      try {
        await store.addDistribution(newDistribution);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Distribusi ${_selectedProduction!.productName} [${_selectedProduction?.batchCode ?? "DST"}] ke ${_storeNameController.text} berhasil disimpan!'),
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
              content: Text('Gagal menyimpan distribusi: $e'),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableStock = _selectedProduction != null
        ? store.getWarehouseStockForProduction(_selectedProduction!)
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Distribusi Baru'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Batch Selection Dropdown
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.qr_code_2_rounded, size: 16, color: AppColors.darkBrown),
                        const SizedBox(width: 6),
                        const Text(
                          'Pilih Batch Produksi (Pabrik)',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<ProductionReport?>(
                      value: _selectedProduction,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.lightCream.withOpacity(0.3),
                        prefixIcon: const Icon(Icons.bakery_dining_rounded, color: AppColors.secondaryBrown),
                      ),
                      validator: (value) {
                        if (value == null) {
                          return 'Pilih batch produksi terlebih dahulu';
                        }
                        return null;
                      },
                      onChanged: widget.initialProduction != null
                          ? null
                          : (newProd) {
                              if (newProd != null) {
                                _applyProduction(newProd);
                              } else {
                                setState(() {
                                  _selectedProduction = null;
                                });
                              }
                            },
                      items: store.productions.map((prod) {
                        final rem = store.getWarehouseStockForProduction(prod);
                        return DropdownMenuItem<ProductionReport?>(
                          value: prod,
                          child: Text(
                            '[${prod.batchCode}] ${prod.productName} (Sisa: $rem Pcs)',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Selected Batch Info Banner
                if (_selectedProduction != null && availableStock != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightCream,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.qr_code_2_rounded, size: 14, color: AppColors.darkBrown),
                                const SizedBox(width: 4),
                                Text(
                                  'BATCH: ${_selectedProduction!.batchCode}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Tgl Produksi: ${_selectedProduction!.productionDate}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Stok Gudang: $availableStock Pcs',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: availableStock > 0 ? AppColors.success : AppColors.danger,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Exp: ${_selectedProduction!.expiredDate}',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.danger),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Store Name Field (With Storefront Icon)
                CustomTextField(
                  label: 'Nama Toko / Outlet Penerima',
                  hintText: 'Masukkan nama outlet (misal: Outlet Sudirman)',
                  controller: _storeNameController,
                  prefixIcon: const Icon(Icons.storefront_rounded, size: 18, color: Color(0xFF00796B)),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama outlet tujuan wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Qty & Date Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: CustomTextField(
                        label: 'Jumlah Kirim (Pcs)',
                        hintText: availableStock != null ? 'Maks: $availableStock Pcs' : 'Misal: 100',
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Jumlah wajib diisi';
                          }
                          final parsed = int.tryParse(value);
                          if (parsed == null || parsed <= 0) {
                            return 'Harus angka positif';
                          }
                          if (availableStock != null && parsed > availableStock) {
                            return 'Maksimal stok gudang: $availableStock Pcs';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        label: 'Tanggal Kirim',
                        controller: _dateController,
                        readOnly: true,
                        suffixIcon: const Icon(Icons.calendar_today, size: 18, color: AppColors.textSecondary),
                        onTap: _selectDate,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Expired Date Field (Full Width)
                CustomTextField(
                  label: 'Tanggal Expired (Klik untuk Mengubah)',
                  controller: _expiredDateController,
                  readOnly: true,
                  suffixIcon: const Icon(Icons.event_busy, size: 18, color: AppColors.danger),
                  onTap: _selectExpiredDate,
                ),
                const SizedBox(height: 32),

                CustomButton(
                  text: 'Simpan Distribusi',
                  isLoading: _isLoading,
                  onPressed: _simpanDistribusi,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
