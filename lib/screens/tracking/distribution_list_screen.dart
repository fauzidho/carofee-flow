import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_card.dart';
import '../return/add_return_screen.dart';
import '../../utils/date_helper.dart';
import '../../services/auth_service.dart';

class DistributionListScreen extends StatefulWidget {
  const DistributionListScreen({super.key});

  @override
  State<DistributionListScreen> createState() => _DistributionListScreenState();
}

class _DistributionListScreenState extends State<DistributionListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showActiveOnly = true; // true: Aktif Dipajang, false: Selesai / Riwayat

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

  @override
  Widget build(BuildContext context) {
    final store = DataStore();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Distribusi & Retur'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // Filter by active state
          final filteredByState = store.distributions.where((d) {
            return _showActiveOnly ? !d.isSoldOut : d.isSoldOut;
          }).toList();

          // Filter by search query
          final filteredDistributions = filteredByState.where((item) {
            final query = _searchQuery.toLowerCase();
            return item.productName.toLowerCase().contains(query) ||
                item.storeName.toLowerCase().contains(query) ||
                (item.batchCode != null && item.batchCode!.toLowerCase().contains(query));
          }).toList();

          // Calculate totals for active/selected tab
          final totalKirim = filteredDistributions.fold<int>(
            0,
            (sum, item) => sum + item.quantity,
          );
          final uniqueStores = filteredDistributions.map((d) => d.storeName).toSet().length;

          // Group by store name
          final Map<String, List<DistributionReport>> groupedByStore = {};
          for (var item in filteredDistributions) {
            groupedByStore.putIfAbsent(item.storeName, () => []).add(item);
          }

          // Sort store names alphabetically
          final sortedStores = groupedByStore.keys.toList()..sort();

          return Column(
            children: [
              // Compact Header: Tabs + Stat Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                        label: Center(
                          child: Text(
                            'Aktif Dipajang (${_showActiveOnly ? "$totalKirim Pcs" : ""})'.replaceAll(' ()', ''),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                        selected: _showActiveOnly,
                        selectedColor: AppColors.secondaryBrown,
                        backgroundColor: AppColors.lightCream,
                        labelStyle: TextStyle(
                          color: _showActiveOnly ? Colors.white : AppColors.darkBrown,
                        ),
                        onSelected: (val) {
                          if (val) {
                            setState(() {
                              _showActiveOnly = true;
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
                          child: Text(
                            'Riwayat Selesai (!${!_showActiveOnly ? "$totalKirim Pcs" : ""})'.replaceAll(' (!)', '').replaceAll(' (!', ' ('),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                        selected: !_showActiveOnly,
                        selectedColor: AppColors.secondaryBrown,
                        backgroundColor: AppColors.lightCream,
                        labelStyle: TextStyle(
                          color: !_showActiveOnly ? Colors.white : AppColors.darkBrown,
                        ),
                        onSelected: (val) {
                          if (val) {
                            setState(() {
                              _showActiveOnly = false;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Compact Search Bar + Subtitle Pill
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
                            hintText: 'Cari produk, outlet, batch...',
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
                          Text(
                            '$uniqueStores Outlet',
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

              // Grouped Distribution list
              Expanded(
                child: Builder(
                  builder: (context) {
                    debugPrint('[DistributionList] total distributions: ${store.distributions.length}, '
                        'filteredByState: ${filteredByState.length}, '
                        'filteredDistributions: ${filteredDistributions.length}, '
                        'sortedStores: ${sortedStores.length}');

                    if (sortedStores.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                      itemCount: sortedStores.length,
                      itemBuilder: (context, index) {
                        final storeName = sortedStores[index];
                        final items = groupedByStore[storeName]!;
                        try {
                          return Padding(
                            padding: EdgeInsets.only(top: index > 0 ? 16 : 0),
                            child: _buildStoreGroup(context, storeName, items, store),
                          );
                        } catch (e, stack) {
                          debugPrint('[DistributionList] ERROR rendering store group "$storeName": $e\n$stack');
                          return Container(
                            margin: EdgeInsets.only(top: index > 0 ? 16 : 0),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.dangerBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Error rendering $storeName: $e',
                              style: const TextStyle(color: AppColors.danger, fontSize: 12),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStoreGroup(
    BuildContext context,
    String storeName,
    List<DistributionReport> items,
    DataStore store,
  ) {
    final totalDistributed = items.fold<int>(0, (sum, item) => sum + item.quantity);
    final totalReturned = items.fold<int>(0, (sum, item) => sum + store.getReturnedQuantityForDistribution(item));
    final totalRemaining = totalDistributed - totalReturned;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.lightCream.withOpacity(0.4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.darkBrown.withOpacity(0.08),
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Store Header Row with Storefront Icon & Outlet Badge Tag
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF00796B).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: Color(0xFF00796B),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00796B).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'TOKO / OUTLET',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF004D40),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            storeName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _showActiveOnly
                          ? 'Terkirim: $totalDistributed | Dipajang: $totalRemaining | Retur: $totalReturned Pcs'
                          : 'Terkirim: $totalDistributed | Terjual: $totalRemaining | Retur: $totalReturned Pcs',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondaryBrown.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 12, color: AppColors.secondaryBrown),
                    const SizedBox(width: 4),
                    Text(
                      '${items.length} Batch',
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
          const Divider(height: 20, thickness: 0.8),
          
          // List of distributions for this store
          ...items.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            try {
              return Padding(
                padding: EdgeInsets.only(top: idx > 0 ? 12 : 0),
                child: _buildDistributionItem(context, item, store),
              );
            } catch (e, stack) {
              debugPrint('[DistributionList] ERROR rendering item ${item.id} (${item.productName}): $e\n$stack');
              return Container(
                margin: EdgeInsets.only(top: idx > 0 ? 12 : 0),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Error: ${item.productName} — $e',
                  style: const TextStyle(color: AppColors.danger, fontSize: 11),
                ),
              );
            }
          }),
        ],
      ),
    );
  }

  Widget _buildDistributionItem(
    BuildContext context,
    DistributionReport item,
    DataStore store,
  ) {
    final returnedQty = store.getReturnedQuantityForDistribution(item);
    final canAddRet = store.canAddReturn(item);
    final remainingQty = item.quantity - returnedQty;

    // Expiry calculations
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final expDate = DateHelper.parseDate(item.expiredDate);
    final daysLeft = expDate != null ? expDate.difference(todayDate).inDays : 99;
    final hasActiveStock = !item.isSoldOut && remainingQty > 0;
    final isExpired = hasActiveStock && daysLeft < 0;
    final isH1Expired = hasActiveStock && (daysLeft == 0 || daysLeft == 1);

    // Filter inline returns for this distribution
    final inlineReturns = store.returns.where((r) {
      if (r.distributionId != null && r.distributionId!.isNotEmpty) {
        return r.distributionId == item.id;
      }
      return r.productName == item.productName && r.outletName == item.storeName;
    }).toList();

    return CustomCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Expiry Banner if relevant
          if (isExpired)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: const BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 14),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'EXPIRED / KADALUWARSA — Harap retur sisa barang!',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (isH1Expired)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: const BoxDecoration(
                color: AppColors.warningBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.access_time_rounded, color: AppColors.warning, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      daysLeft == 1
                          ? 'PERINGATAN: Kadaluwarsa Besok (H-1)'
                          : 'PERINGATAN: Kadaluwarsa Hari Ini (H-0)',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Name, Batch Badge & Store Tag
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          // Distinct Batch Badge Tag & Outlet Tag
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              // BATCH BADGE (Amber / Brown styling with QR code icon)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.darkBrown.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppColors.darkBrown.withOpacity(0.2)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.qr_code_2_rounded, size: 12, color: AppColors.darkBrown),
                                    const SizedBox(width: 4),
                                    Text(
                                      'BATCH: ${item.batchCode ?? "N/A"}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.darkBrown,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // TOKO / OUTLET BADGE (Teal styling with storefront icon)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00796B).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFF00796B).withOpacity(0.25)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.storefront_rounded, size: 12, color: Color(0xFF00796B)),
                                    const SizedBox(width: 4),
                                    Text(
                                      'OUTLET: ${item.storeName}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF004D40),
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Kirim: ${item.quantity} Pcs',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBrown,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'PJ: ${item.senderName}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Tgl Kirim: ${item.distributionDate}',
                      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Exp: ${item.expiredDate}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: isExpired ? AppColors.danger : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      item.isSoldOut ? 'Status: Selesai / Habis' : 'Status: Dipajang',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: item.isSoldOut ? AppColors.success : AppColors.dipajang,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),

                // Visual Progress Bar for active display vs return/sold
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          item.isSoldOut ? 'Terjual: $remainingQty Pcs' : 'Stok Dipajang: $remainingQty Pcs',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: item.isSoldOut ? AppColors.success : AppColors.dipajang,
                          ),
                        ),
                        Text(
                          'Diretur: $returnedQty Pcs',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.danger),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Container(
                        height: 6,
                        width: double.infinity,
                        color: Colors.grey.shade200,
                        child: Row(
                          children: [
                            if (remainingQty > 0)
                              Expanded(
                                flex: remainingQty,
                                child: Container(
                                  color: item.isSoldOut ? AppColors.success : AppColors.dipajang,
                                ),
                              ),
                            if (returnedQty > 0)
                              Expanded(
                                flex: returnedQty,
                                child: Container(color: AppColors.danger),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // Inline Return List (if there are return reports)
                if (inlineReturns.isNotEmpty) ...[
                  const Divider(height: 16),
                  const Text(
                    'Riwayat Barang Kembali (Retur):',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.darkBrown),
                  ),
                  const SizedBox(height: 4),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: inlineReturns.length,
                    separatorBuilder: (context, idx) => const SizedBox(height: 4),
                    itemBuilder: (context, idx) {
                      final ret = inlineReturns[idx];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.assignment_return_rounded, color: AppColors.danger, size: 14),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ret.quantity} Pcs — Alasan: ${ret.reason}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                  if (ret.notes.isNotEmpty)
                                    Text(
                                      'Memo: ${ret.notes}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontStyle: FontStyle.italic,
                                        color: AppColors.danger.withOpacity(0.8),
                                      ),
                                    ),
                                  Text(
                                    'Tgl: ${ret.returnDate} | PJ: ${ret.responsiblePerson}',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: AppColors.danger.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 16),
                              onPressed: () {
                                _showConfirmDeleteReturnDialog(context, store, ret);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                // Action Buttons at the bottom of card (only if Active/not marked sold out)
                if (!item.isSoldOut) ...[
                  const Divider(height: 16),
                  Row(
                    children: [
                      // Habis Terjual Button
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.success,
                            side: const BorderSide(color: AppColors.success, width: 1.2),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            _showConfirmSoldOutDialog(context, store, item);
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline_rounded, size: 14),
                              SizedBox(width: 4),
                              Text('Habis Terjual', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Tambah Retur Button
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondaryBrown,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: canAddRet
                              ? () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (context) => AddReturnScreen(
                                        initialDistribution: item,
                                      ),
                                    ),
                                  );
                                }
                              : null,
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.assignment_return_outlined, size: 14),
                              SizedBox(width: 4),
                              Text('Tambah Retur', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Kembalikan ke Gudang Button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.info,
                        side: const BorderSide(color: AppColors.info, width: 1.0),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {
                        _showReturnToWarehouseDialog(context, store, item, returnedQty);
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.warehouse_outlined, size: 14),
                          SizedBox(width: 4),
                          Text('Kembalikan ke Gudang', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  const Divider(height: 16),
                  Row(
                    children: [
                      // Re-open Distribution Button
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            side: BorderSide(color: AppColors.textSecondary.withOpacity(0.4), width: 1.0),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            _showConfirmReopenDialog(context, store, item);
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.lock_open_rounded, size: 12),
                              SizedBox(width: 4),
                              Text('Buka Kembali Pajangan', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showConfirmSoldOutDialog(
    BuildContext context,
    DataStore store,
    DistributionReport item,
  ) {
    final returnedQty = store.getReturnedQuantityForDistribution(item);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.stars_rounded, color: AppColors.success, size: 24),
            SizedBox(width: 8),
            Text(
              'Konfirmasi Selesai',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBrown,
              ),
            ),
          ],
        ),
        content: Text(
          returnedQty > 0
              ? 'Tandai sisa barang "${item.productName}" (${item.quantity - returnedQty} Pcs) telah habis terjual? ($returnedQty Pcs sudah diretur)'
              : 'Tandai 100% barang "${item.productName}" (${item.quantity} Pcs) telah habis terjual tanpa retur?',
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
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              store.markAsSoldOut(item.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Distribusi ${item.productName} ditandai selesai!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Ya, Selesai'),
          ),
        ],
      ),
    );
  }

  void _showConfirmReopenDialog(
    BuildContext context,
    DataStore store,
    DistributionReport item,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.lock_open_rounded, color: AppColors.warning, size: 24),
            SizedBox(width: 8),
            Text(
              'Buka Kembali Pajangan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.darkBrown,
              ),
            ),
          ],
        ),
        content: Text(
          'Apakah Anda ingin mengaktifkan kembali distribusi "${item.productName}" ke "${item.storeName}" agar dapat diretur atau diedit lagi?',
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
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              store.setSoldOutStatus(item.id, false);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Status pajangan diaktifkan kembali!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Ya, Buka'),
          ),
        ],
      ),
    );
  }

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

  void _showReturnToWarehouseDialog(
    BuildContext context,
    DataStore store,
    DistributionReport item,
    int currentReturnedQty,
  ) {
    final maxReturnable = item.quantity - currentReturnedQty;
    final qtyController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warehouse_rounded, color: AppColors.info, size: 24),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Kembalikan ke Gudang',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBrown,
                    ),
                  ),
                ),
              ],
            ),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.info,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Outlet: ${item.storeName}',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        Text(
                          'Total Kirim: ${item.quantity} Pcs | Diretur: $currentReturnedQty Pcs',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                        Text(
                          'Maks. dapat dikembalikan: $maxReturnable Pcs',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.info,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Jumlah yang dikembalikan ke gudang:',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Masukkan jumlah (maks. $maxReturnable)',
                      suffixText: 'Pcs',
                      prefixIcon: const Icon(Icons.inventory_rounded, size: 18, color: AppColors.info),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Jumlah wajib diisi';
                      }
                      final qty = int.tryParse(value.trim());
                      if (qty == null || qty <= 0) {
                        return 'Jumlah harus berupa angka positif';
                      }
                      if (qty > maxReturnable) {
                        return 'Tidak boleh melebihi $maxReturnable Pcs';
                      }
                      return null;
                    },
                  ),
                ],
              ),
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
                  backgroundColor: AppColors.info,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    final qty = int.parse(qtyController.text.trim());
                    Navigator.pop(ctx);
                    try {
                      await store.returnToWarehouse(
                        distribution: item,
                        returnQty: qty,
                        currentReturnedQty: currentReturnedQty,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '$qty Pcs ${item.productName} berhasil dikembalikan ke gudang!',
                            ),
                            backgroundColor: AppColors.success,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Gagal mengembalikan ke gudang: $e'),
                            backgroundColor: AppColors.danger,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  }
                },
                child: const Text('Kembalikan'),
              ),
            ],
          );
        },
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
              Icons.local_shipping_outlined,
              size: 64,
              color: AppColors.textSecondary.withOpacity(0.2),
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Tidak ada hasil pencarian yang cocok'
                  : (_showActiveOnly ? 'Belum Ada Distribusi Aktif' : 'Tidak Ada Riwayat Selesai'),
              textAlign: TextAlign.center,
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
