import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../widgets/custom_card.dart';
import 'add_return_screen.dart';
import '../../models/models.dart';
import '../../services/auth_service.dart';

class ReturnListScreen extends StatefulWidget {
  const ReturnListScreen({super.key});

  @override
  State<ReturnListScreen> createState() => _ReturnListScreenState();
}

class _ReturnListScreenState extends State<ReturnListScreen> {
  void _showConfirmDeleteReturnDialog(
    BuildContext context,
    DataStore store,
    ReturnReport ret,
  ) {
    if (!AuthService().canDeleteReturn(ret)) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: AppColors.warning, size: 24),
              SizedBox(width: 8),
              Text(
                'Akses Ditolak',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBrown,
                ),
              ),
            ],
          ),
          content: Text(
            'Hanya akun yang melakukan retur (${ret.responsiblePerson.isNotEmpty ? ret.responsiblePerson : "pembuat retur"}) dan Admin yang dapat menghapus status retur ini.',
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Mengerti',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 24),
            SizedBox(width: 8),
            Text(
              'Hapus Laporan Retur',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBrown,
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus data retur "${ret.productName}" sebanyak ${ret.quantity} Pcs dari outlet "${ret.outletName}"?\nTindakan ini tidak dapat dibatalkan.',
          style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await store.deleteReturn(ret);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Laporan retur berhasil dihapus!'),
                      backgroundColor: AppColors.success,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menghapus retur: $e'),
                      backgroundColor: AppColors.danger,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DataStore();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Retur Produk'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final returns = store.returns;
          final totalRetur = returns.fold<int>(0, (sum, item) => sum + item.quantity);
          final totalKasus = returns.length;

          return Column(
            children: [
              // Compact Summary Metrics Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryBrown.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.assignment_return_rounded, size: 16, color: AppColors.danger),
                          const SizedBox(width: 6),
                          Text(
                            'Total Retur: $totalRetur Pcs',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                          ),
                        ],
                      ),
                      Text(
                        '$totalKasus Laporan',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondaryBrown),
                      ),
                    ],
                  ),
                ),
              ),

              // Return list
              Expanded(
                child: returns.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        itemCount: returns.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = returns[index];
                          return CustomCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header: Product Name + Qty Badge + Delete Button
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.assignment_return_outlined,
                                          color: AppColors.danger,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        item.productName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                                      ),
                                      child: Text(
                                        '${item.quantity} Pcs',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      constraints: const BoxConstraints(),
                                      padding: const EdgeInsets.only(left: 6),
                                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
                                      onPressed: () {
                                        _showConfirmDeleteReturnDialog(context, store, item);
                                      },
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),

                                // Vertical Details
                                // 1. Outlet Asal
                                Row(
                                  children: [
                                    const Icon(Icons.storefront_rounded, size: 14, color: AppColors.textSecondary),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 100,
                                      child: Text(
                                        'Outlet Asal',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Expanded(
                                      child: Text(
                                        item.outletName,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),

                                // 2. Tgl Retur
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.textSecondary),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 100,
                                      child: Text(
                                        'Tgl Retur',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Text(
                                      item.returnDate,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),

                                // 3. Alasan Retur
                                Row(
                                  children: [
                                    const Icon(Icons.report_problem_rounded, size: 14, color: AppColors.danger),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 100,
                                      child: Text(
                                        'Alasan Retur',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        item.reason,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // 4. Catatan (jika ada)
                                if (item.notes.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.description_outlined, size: 14, color: AppColors.textSecondary),
                                      const SizedBox(width: 8),
                                      const SizedBox(
                                        width: 100,
                                        child: Text(
                                          'Catatan',
                                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                        ),
                                      ),
                                      const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                      Expanded(
                                        child: Text(
                                          item.notes,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontStyle: FontStyle.italic,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                if (item.responsiblePerson.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.textSecondary),
                                      const SizedBox(width: 8),
                                      const SizedBox(
                                        width: 100,
                                        child: Text(
                                          'PJ Retur',
                                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                        ),
                                      ),
                                      const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                      Text(
                                        item.responsiblePerson,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (context) => const AddReturnScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.darkBrown,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_return_outlined,
              size: 64,
              color: AppColors.textSecondary.withOpacity(0.2),
            ),
            const SizedBox(height: 12),
            const Text(
              'Belum Ada Laporan Retur',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
