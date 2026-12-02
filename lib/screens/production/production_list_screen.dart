import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_card.dart';
import 'add_production_screen.dart';
import '../tracking/add_distribution_screen.dart';

class ProductionListScreen extends StatefulWidget {
  const ProductionListScreen({super.key});

  @override
  State<ProductionListScreen> createState() => _ProductionListScreenState();
}

class _ProductionListScreenState extends State<ProductionListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedDateIndex = 0;
  String? _manuallyPickedDate;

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

  String getFriendlyDate(String dateStr) {
    try {
      final parts = dateStr.split('-');
      if (parts.length != 3) return dateStr;
      final date = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));

      if (date.isAtSameMomentAs(today)) {
        return 'Hari Ini';
      } else if (date.isAtSameMomentAs(yesterday)) {
        return 'Kemarin';
      }

      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
      const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
      final dayName = days[date.weekday - 1];
      final monthName = months[date.month - 1];
      return '$dayName, ${date.day} $monthName';
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = DataStore();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Produksi Roti'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // Extract unique production dates
          final uniqueDates = store.productions.map((p) => p.productionDate).toSet().toList();
          final todayStr = DateTime.now().toIso8601String().substring(0, 10);
          if (!uniqueDates.contains(todayStr)) {
            uniqueDates.add(todayStr);
          }
          if (_manuallyPickedDate != null && !uniqueDates.contains(_manuallyPickedDate)) {
            uniqueDates.add(_manuallyPickedDate!);
          }
          uniqueDates.sort((a, b) => b.compareTo(a));

          // Sanitize selection index
          if (_selectedDateIndex >= uniqueDates.length) {
            _selectedDateIndex = 0;
          }

          final selectedDate = uniqueDates[_selectedDateIndex];

          // Filter productions by selected date
          final dailyProductions = store.productions.where((p) => p.productionDate == selectedDate).toList();

          // Calculations for selected date
          final totalProduksi = dailyProductions.fold<int>(0, (sum, item) => sum + item.quantity);
          final totalBatch = dailyProductions.length;

          // Filter by search query
          final filteredProductions = dailyProductions.where((item) {
            return item.productName.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

          return Column(
            children: [
              // Date Navigation Bar with Integrated Stat Pill
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left_rounded, color: AppColors.darkBrown, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Tanggal Sebelumnya',
                      onPressed: _selectedDateIndex < uniqueDates.length - 1
                          ? () {
                              setState(() {
                                _selectedDateIndex++;
                              });
                            }
                          : null,
                    ),
                    Expanded(
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: uniqueDates.length,
                        itemBuilder: (context, index) {
                          final dateStr = uniqueDates[index];
                          final isSelected = index == _selectedDateIndex;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3.0, vertical: 4.0),
                            child: ChoiceChip(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                              label: Text(
                                getFriendlyDate(dateStr),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected ? Colors.white : AppColors.darkBrown,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.secondaryBrown,
                              backgroundColor: AppColors.lightCream,
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedDateIndex = index;
                                  });
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right_rounded, color: AppColors.darkBrown, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      tooltip: 'Tanggal Sesudahnya',
                      onPressed: _selectedDateIndex > 0
                          ? () {
                              setState(() {
                                _selectedDateIndex--;
                              });
                            }
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.calendar_month_rounded, color: AppColors.primary, size: 20),
                      padding: const EdgeInsets.only(left: 4),
                      constraints: const BoxConstraints(),
                      tooltip: 'Pilih Tanggal',
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime.tryParse(selectedDate) ?? DateTime.now(),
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
                          final dateStr = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
                          setState(() {
                            _manuallyPickedDate = dateStr;
                            if (!uniqueDates.contains(dateStr)) {
                              uniqueDates.add(dateStr);
                              uniqueDates.sort((a, b) => b.compareTo(a));
                            }
                            _selectedDateIndex = uniqueDates.indexOf(dateStr);
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),

              // Compact Search Bar + Stats Pill Row
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(fontSize: 12),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            hintText: 'Cari nama produk...',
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
                    const SizedBox(width: 8),
                    Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryBrown.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.bakery_dining_rounded, size: 14, color: AppColors.secondaryBrown),
                          const SizedBox(width: 4),
                          Text(
                            '$totalProduksi Pcs ($totalBatch Bch)',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.secondaryBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),

              // Productions list
              Expanded(
                child: filteredProductions.isEmpty
                    ? _buildEmptyState(selectedDate)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                        itemCount: filteredProductions.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = filteredProductions[index];
                          final remainingWarehouse = store.getWarehouseStockForProduction(item);
                          final linkedDistCount = store.distributions.where((d) {
                            if (d.productionId != null && d.productionId!.isNotEmpty) {
                              return d.productionId == item.id;
                            } else if (d.batchCode != null && d.batchCode!.isNotEmpty) {
                              return d.batchCode == item.batchCode;
                            }
                            return false;
                          }).length;

                          return Dismissible(
                            key: ValueKey(item.id),
                            direction: DismissDirection.endToStart,
                            confirmDismiss: (_) => _confirmDeleteProduction(context, item, linkedDistCount),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppColors.danger.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 22),
                                  SizedBox(width: 6),
                                  Text(
                                    'Hapus',
                                    style: TextStyle(
                                      color: AppColors.danger,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            child: CustomCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header Row: Icon + Product Title + Batch Code Badge + Delete
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: AppColors.lightCream,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.bakery_dining_rounded,
                                          color: AppColors.secondaryBrown,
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
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.darkBrown.withOpacity(0.08),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        item.batchCode,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.darkBrown,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    SizedBox(
                                      width: 32,
                                      height: 32,
                                      child: IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                        color: AppColors.danger,
                                        padding: EdgeInsets.zero,
                                        tooltip: 'Hapus Produksi',
                                        onPressed: () => _confirmDeleteProduction(context, item, linkedDistCount),
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 20),

                                // Vertical Information Section (Stacked line-by-line)
                                // 1. Tgl Produksi
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_rounded, size: 14, color: AppColors.textSecondary),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 110,
                                      child: Text(
                                        'Tgl Produksi',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Text(
                                      item.productionDate,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),

                                // 2. Tgl Expired
                                Row(
                                  children: [
                                    const Icon(Icons.event_busy_rounded, size: 14, color: AppColors.danger),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 110,
                                      child: Text(
                                        'Tgl Expired',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Text(
                                      item.expiredDate,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.danger),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),

                                // 3. Total Hasil Produksi
                                Row(
                                  children: [
                                    const Icon(Icons.inventory_2_outlined, size: 14, color: AppColors.secondaryBrown),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 110,
                                      child: Text(
                                        'Total Hasil',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Text(
                                      '${item.quantity} Pcs',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),

                                // 4. Sisa Stok Gudang
                                Row(
                                  children: [
                                    Icon(
                                      Icons.warehouse_rounded,
                                      size: 14,
                                      color: remainingWarehouse > 0 ? AppColors.success : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 8),
                                    const SizedBox(
                                      width: 110,
                                      child: Text(
                                        'Stok di Gudang',
                                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ),
                                    const Text(': ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: remainingWarehouse > 0 ? AppColors.successBg : AppColors.neutralBg,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '$remainingWarehouse Pcs',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: remainingWarehouse > 0 ? AppColors.success : AppColors.neutral,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (item.responsiblePerson.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.person_outline_rounded, size: 14, color: AppColors.textSecondary),
                                      const SizedBox(width: 8),
                                      const SizedBox(
                                        width: 110,
                                        child: Text(
                                          'PJ Produksi',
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
                                const Divider(height: 20, thickness: 0.8),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: remainingWarehouse > 0
                                        ? () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (context) => AddDistributionScreen(
                                                  initialProduction: item,
                                                ),
                                              ),
                                            );
                                          }
                                        : null,
                                    icon: const Icon(Icons.local_shipping_outlined, size: 16),
                                    label: const Text('Kirim ke Outlet'),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
          // Extract current active date to pass as initial date
          final store = DataStore();
          final uniqueDates = store.productions.map((p) => p.productionDate).toSet().toList();
          final todayStr = DateTime.now().toIso8601String().substring(0, 10);
          if (!uniqueDates.contains(todayStr)) {
            uniqueDates.add(todayStr);
          }
          if (_manuallyPickedDate != null && !uniqueDates.contains(_manuallyPickedDate)) {
            uniqueDates.add(_manuallyPickedDate!);
          }
          uniqueDates.sort((a, b) => b.compareTo(a));
          if (_selectedDateIndex >= uniqueDates.length) {
            _selectedDateIndex = 0;
          }
          final selectedDate = uniqueDates[_selectedDateIndex];

          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => AddProductionScreen(initialDate: selectedDate),
            ),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.darkBrown,
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<bool> _confirmDeleteProduction(BuildContext context, ProductionReport item, int linkedDistCount) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Hapus Produksi?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.5),
                  children: [
                    const TextSpan(text: 'Anda akan menghapus produksi '),
                    TextSpan(
                      text: '"${item.productName}"',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(text: ' dengan batch '),
                    TextSpan(
                      text: item.batchCode,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              if (linkedDistCount > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$linkedDistCount distribusi terkait juga akan ikut terhapus!',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Tindakan ini tidak dapat dibatalkan.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text(
                'Batal',
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text('Ya, Hapus'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await DataStore().deleteProduction(item);
        if (!context.mounted) return true;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Produksi "${item.productName}" [${item.batchCode}] berhasil dihapus'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return true;
      } catch (e) {
        if (!context.mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menghapus: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
          ),
        );
        return false;
      }
    }
    return false;
  }

  Widget _buildEmptyState(String selectedDate) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.bakery_dining_outlined,
              size: 64,
              color: AppColors.textSecondary.withOpacity(0.2),
            ),
            const SizedBox(height: 12),
            Text(
              'Belum Ada Laporan Produksi pada tanggal $selectedDate',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.darkBrown,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => AddProductionScreen(initialDate: selectedDate),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Tambah Produksi Tanggal Ini'),
            ),
          ],
        ),
      ),
    );
  }
}
