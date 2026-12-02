import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_card.dart';
import '../../services/auth_service.dart';

class AddReturnScreen extends StatefulWidget {
  final DistributionReport? initialDistribution;

  const AddReturnScreen({super.key, this.initialDistribution});

  @override
  State<AddReturnScreen> createState() => _AddReturnScreenState();
}

class _AddReturnScreenState extends State<AddReturnScreen> {
  final _formKey = GlobalKey<FormState>();
  final store = DataStore();

  DistributionReport? _selectedDistribution;
  final _qtyController = TextEditingController();
  late String _selectedReason;
  final _dateController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = false;

  final List<String> _reasons = [
    'Kadaluwarsa',
    'Kemasan Rusak',
    'Rasa Asam',
    'Salah Kirim',
    'Lainnya'
  ];

  @override
  void initState() {
    super.initState();
    _selectedReason = _reasons.first;

    final now = DateTime.now();
    _dateController.text = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    if (widget.initialDistribution != null) {
      _selectedDistribution = widget.initialDistribution;
    } else if (store.distributions.isNotEmpty) {
      final active = store.distributions.where((d) => store.canAddReturn(d)).toList();
      if (active.isNotEmpty) {
        _selectedDistribution = active.first;
      }
    }
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _dateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _kirimRetur() async {
    if (_formKey.currentState!.validate() && _selectedDistribution != null) {
      setState(() {
        _isLoading = true;
      });

      final userProfile = AuthService().currentUserProfile;
      final operatorName = userProfile?.name ?? 'Staf';
      final creatorUid = userProfile?.uid ?? AuthService().currentUser?.uid;

      final newReturn = ReturnReport(
        id: 'RET-${DateTime.now().millisecondsSinceEpoch}',
        distributionId: _selectedDistribution!.id,
        batchCode: _selectedDistribution!.batchCode,
        productName: _selectedDistribution!.productName,
        outletName: _selectedDistribution!.storeName,
        quantity: int.parse(_qtyController.text),
        reason: _selectedReason,
        returnDate: _dateController.text,
        notes: _notesController.text.trim(),
        responsiblePerson: operatorName,
        creatorUid: creatorUid,
      );

      try {
        await store.addReturn(newReturn);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Retur ${_selectedDistribution!.productName} (${_qtyController.text} Pcs) dari ${_selectedDistribution!.storeName} berhasil disimpan!'),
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
              content: Text('Gagal menyimpan retur: $e'),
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
    final returnedQty = _selectedDistribution != null
        ? store.getReturnedQuantityForDistribution(_selectedDistribution!)
        : 0;
    final maxReturnQty = _selectedDistribution != null
        ? (_selectedDistribution!.quantity - returnedQty)
        : 0;

    final activeDistributions = store.distributions.where((d) => store.canAddReturn(d)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Retur Produk'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // If initialDistribution wasn't provided, allow picking distribution
                if (widget.initialDistribution == null && activeDistributions.isNotEmpty) ...[
                  const Text(
                    'Pilih Barang Yang Diretur:',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<DistributionReport?>(
                    value: _selectedDistribution,
                    isExpanded: true,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      prefixIcon: const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.secondaryBrown),
                    ),
                    onChanged: (newDist) {
                      setState(() {
                        _selectedDistribution = newDist;
                      });
                    },
                    items: activeDistributions.map((dist) {
                      final rem = store.getMaxReturnableQuantity(dist);
                      return DropdownMenuItem<DistributionReport?>(
                        value: dist,
                        child: Text(
                          '${dist.productName} — ${dist.storeName} (Sisa: $rem Pcs)',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],

                // Streamlined Context Banner (Compact Product & Outlet Card)
                if (_selectedDistribution != null) ...[
                  CustomCard(
                    color: AppColors.lightCream,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _selectedDistribution!.productName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkBrown,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Maks. Retur: $maxReturnQty Pcs',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.storefront_rounded, size: 13, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              'Outlet: ${_selectedDistribution!.storeName}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.qr_code_rounded, size: 13, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              _selectedDistribution!.batchCode ?? 'N/A',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Streamlined Form Inputs (Only Qty & Reason!)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 1,
                      child: CustomTextField(
                        label: 'Jumlah Retur (Pcs)',
                        hintText: 'Maks $maxReturnQty',
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Wajib diisi';
                          }
                          final parsed = int.tryParse(value.trim());
                          if (parsed == null || parsed <= 0) {
                            return 'Harus > 0';
                          }
                          if (parsed > maxReturnQty) {
                            return 'Maks $maxReturnQty Pcs';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Alasan Retur',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: _selectedReason,
                            isExpanded: true,
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                              filled: true,
                              fillColor: AppColors.lightCream.withOpacity(0.15),
                            ),
                            onChanged: (newValue) {
                              if (newValue != null) {
                                setState(() {
                                  _selectedReason = newValue;
                                });
                              }
                            },
                            items: _reasons.map((reason) {
                              return DropdownMenuItem<String>(
                                value: reason,
                                child: Text(reason, style: const TextStyle(fontSize: 12)),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Notes Field (Optional, 1 line)
                CustomTextField(
                  label: 'Catatan / Memo (Opsional)',
                  hintText: 'Misal: Kemasan agak sobek',
                  controller: _notesController,
                  maxLines: 1,
                ),
                const SizedBox(height: 24),

                CustomButton(
                  text: 'Simpan Retur',
                  isLoading: _isLoading,
                  onPressed: _kirimRetur,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
