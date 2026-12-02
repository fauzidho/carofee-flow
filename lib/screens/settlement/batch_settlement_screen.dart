import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_card.dart';
import '../../services/excel_export_service.dart';

class BatchSettlementScreen extends StatefulWidget {
  const BatchSettlementScreen({super.key});

  @override
  State<BatchSettlementScreen> createState() => _BatchSettlementScreenState();
}

class _BatchSettlementScreenState extends State<BatchSettlementScreen> {
  int _selectedTab = 0; // 0: Performa Outlet, 1: Performa Produk
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _exportExcel(DataStore store) async {
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, 1);
    final endDate = now;

    try {
      final bytes = ExcelExportService.exportToExcel(
        productions: store.productions,
        distributions: store.distributions,
        returns: store.returns,
        startDate: startDate,
        endDate: endDate,
      );

      final filename = 'Laporan_Performa_Carofee_${now.year}-${now.month.toString().padLeft(2, '0')}.xlsx';
      await ExcelExportService.downloadFile(bytes, filename);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Laporan $filename berhasil di-download!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal export laporan: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DataStore();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan & Performa Bisnis'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: AppColors.darkBrown),
            tooltip: 'Download Laporan Excel',
            onPressed: () => _exportExcel(store),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final storeReports = store.getStoreAnalyticsReports();
          final productReports = store.getProductAnalyticsReports();

          // Overall Global KPI Summary — 4 statuses only
          final totalProduksi = store.productions.fold<int>(0, (acc, p) => acc + p.quantity);
          final totalDistribusi = storeReports.fold<int>(0, (sum, r) => sum + r.totalDistributed);
          final totalTerjual = storeReports.fold<int>(0, (sum, r) => sum + r.totalCompletedSold);
          final totalRetur = storeReports.fold<int>(0, (sum, r) => sum + r.totalReturned);

          final filteredStores = storeReports.where((s) {
            return s.storeName.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

          final filteredProducts = productReports.where((p) {
            return p.productName.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

          return Column(
            children: [
              // Top KPI Summary Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryBrown,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text('Produksi', style: TextStyle(fontSize: 10, color: Colors.white70)),
                            FittedBox(fit: BoxFit.scaleDown, child: Text('$totalProduksi Pcs', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white))),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 24, color: Colors.white24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text('Distribusi', style: TextStyle(fontSize: 10, color: Colors.white70)),
                            FittedBox(fit: BoxFit.scaleDown, child: Text('$totalDistribusi Pcs', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary))),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 24, color: Colors.white24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text('Terjual', style: TextStyle(fontSize: 10, color: Colors.white70)),
                            FittedBox(fit: BoxFit.scaleDown, child: Text('$totalTerjual Pcs', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFA5D6A7)))),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 24, color: Colors.white24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text('Retur', style: TextStyle(fontSize: 10, color: Colors.white70)),
                            FittedBox(fit: BoxFit.scaleDown, child: Text('$totalRetur Pcs', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFEF9A9A)))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Segmented Tab Toggle (Outlet vs Produk)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        label: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Performa Outlet (${storeReports.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                        selected: _selectedTab == 0,
                        selectedColor: AppColors.secondaryBrown,
                        backgroundColor: AppColors.lightCream,
                        labelStyle: TextStyle(
                          color: _selectedTab == 0 ? Colors.white : AppColors.darkBrown,
                        ),
                        onSelected: (val) {
                          if (val) {
                            setState(() {
                              _selectedTab = 0;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        label: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Performa Produk (${productReports.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                        ),
                        selected: _selectedTab == 1,
                        selectedColor: AppColors.secondaryBrown,
                        backgroundColor: AppColors.lightCream,
                        labelStyle: TextStyle(
                          color: _selectedTab == 1 ? Colors.white : AppColors.darkBrown,
                        ),
                        onSelected: (val) {
                          if (val) {
                            setState(() {
                              _selectedTab = 1;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Compact Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: SizedBox(
                  height: 38,
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(fontSize: 12),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      hintText: _selectedTab == 0 ? 'Cari nama outlet/toko...' : 'Cari nama varian produk...',
                      hintStyle: const TextStyle(fontSize: 12),
                      prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 16, color: AppColors.textSecondary),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // Analytics Content List
              Expanded(
                child: _selectedTab == 0
                    ? _buildStoreAnalyticsList(filteredStores, store)
                    : _buildProductAnalyticsList(filteredProducts),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStoreAnalyticsList(List<StoreAnalyticsReport> stores, DataStore store) {
    if (stores.isEmpty) {
      return _buildEmptyState('Belum ada data performa outlet');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
      itemCount: stores.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = stores[index];
        final sellRate = item.sellThroughPercentage;
        final returnRate = item.returnPercentage;
        final isOnlyActive = item.activeBatchesCount > 0 && item.completedBatchesCount == 0;

        return CustomCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store Header Row
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.secondaryBrown,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.storeName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${item.activeBatchesCount} Batch Dipajang · ${item.completedBatchesCount} Batch Selesai',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isOnlyActive
                          ? AppColors.dipajangBg
                          : (sellRate >= 80
                              ? AppColors.success.withOpacity(0.15)
                              : (sellRate >= 50
                                  ? AppColors.dipajang.withOpacity(0.15)
                                  : AppColors.danger.withOpacity(0.15))),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isOnlyActive
                              ? Icons.storefront_rounded
                              : (sellRate >= 80
                                  ? Icons.check_circle_rounded
                                  : (sellRate >= 50
                                      ? Icons.timelapse_rounded
                                      : Icons.warning_amber_rounded)),
                          size: 11,
                          color: isOnlyActive
                              ? AppColors.dipajang
                              : (sellRate >= 80
                                  ? AppColors.success
                                  : (sellRate >= 50 ? AppColors.dipajang : AppColors.danger)),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isOnlyActive
                              ? 'Dipajang'
                              : (sellRate >= 80
                                  ? 'Selesai Terjual'
                                  : (sellRate >= 50 ? 'Sebagian Terjual' : 'Risiko Tinggi')),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isOnlyActive
                                ? AppColors.dipajang
                                : (sellRate >= 80
                                    ? AppColors.success
                                    : (sellRate >= 50 ? AppColors.dipajang : AppColors.danger)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Metrics Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMetricCell('Terkirim', '${item.totalDistributed} Pcs', AppColors.textPrimary),
                  _buildMetricCell('Dipajang', '${item.totalActiveRemaining} Pcs', AppColors.dipajang),
                  _buildMetricCell('Terjual Selesai', '${item.totalCompletedSold} Pcs', AppColors.success),
                  _buildMetricCell('Diretur', '${item.totalReturned} Pcs (${returnRate.toStringAsFixed(0)}%)', AppColors.danger),
                ],
              ),
              const SizedBox(height: 10),

              // Visual Progress Bar (Dipajang Yellow | Terjual Green | Retur Red)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 6,
                  width: double.infinity,
                  color: Colors.grey.shade200,
                  child: Row(
                    children: [
                      if (item.totalActiveRemaining > 0)
                        Expanded(
                          flex: item.totalActiveRemaining,
                          child: Container(color: AppColors.dipajang),
                        ),
                      if (item.totalCompletedSold > 0)
                        Expanded(
                          flex: item.totalCompletedSold,
                          child: Container(color: AppColors.success),
                        ),
                      if (item.totalReturned > 0)
                        Expanded(
                          flex: item.totalReturned,
                          child: Container(color: AppColors.danger),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductAnalyticsList(List<ProductAnalyticsReport> products) {
    if (products.isEmpty) {
      return _buildEmptyState('Belum ada data performa produk');
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
      itemCount: products.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = products[index];
        final sellRate = item.sellThroughPercentage;
        final returnRate = item.returnPercentage;

        return CustomCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Header Row
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.lightCream,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.bakery_dining_rounded,
                      color: AppColors.secondaryBrown,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Diproduksi: ${item.totalProduced} Pcs',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (sellRate >= 80 && item.totalCompletedSold > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.star_rounded, size: 12, color: AppColors.success),
                          SizedBox(width: 2),
                          Text(
                            'Best Seller',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.success),
                          ),
                        ],
                      ),
                    )
                  else if (returnRate > 20 && item.totalDistributed > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 12, color: AppColors.danger),
                          SizedBox(width: 2),
                          Text(
                            'High Loss',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.danger),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Metrics Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMetricCell('Didistribusi', '${item.totalDistributed} Pcs', AppColors.textPrimary),
                  _buildMetricCell('Dipajang', '${item.totalActiveRemaining} Pcs', AppColors.dipajang),
                  _buildMetricCell('Terjual Selesai', '${item.totalCompletedSold} Pcs', AppColors.success),
                  _buildMetricCell('Diretur', '${item.totalReturned} Pcs (${returnRate.toStringAsFixed(0)}%)', AppColors.danger),
                ],
              ),
              const SizedBox(height: 10),

              // Visual Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 6,
                  width: double.infinity,
                  color: Colors.grey.shade200,
                  child: Row(
                    children: [
                      if (item.totalActiveRemaining > 0)
                        Expanded(
                          flex: item.totalActiveRemaining,
                          child: Container(color: AppColors.dipajang),
                        ),
                      if (item.totalCompletedSold > 0)
                        Expanded(
                          flex: item.totalCompletedSold,
                          child: Container(color: AppColors.success),
                        ),
                      if (item.totalReturned > 0)
                        Expanded(
                          flex: item.totalReturned,
                          child: Container(color: AppColors.danger),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricCell(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assessment_outlined,
              size: 64,
              color: AppColors.textSecondary.withOpacity(0.2),
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty ? 'Tidak ada hasil pencarian' : message,
              style: const TextStyle(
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
