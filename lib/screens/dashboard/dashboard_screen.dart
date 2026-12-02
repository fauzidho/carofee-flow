import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../../models/models.dart';
import '../../widgets/custom_card.dart';
import '../../services/excel_export_service.dart';
import '../../services/auth_service.dart';
import '../../services/audio_service.dart';
import '../../utils/date_helper.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateToTab;

  const DashboardScreen({super.key, this.onNavigateToTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final store = DataStore();

  void _showExportDialog() {
    DateTime startDate = DateTime.now().subtract(const Duration(days: 30));
    DateTime endDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            String formatDate(DateTime d) =>
                '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

            Future<void> pickDate({required bool isStart}) async {
              final picked = await showDatePicker(
                context: context,
                initialDate: isStart ? startDate : endDate,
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
                setModalState(() {
                  if (isStart) {
                    startDate = picked;
                    if (startDate.isAfter(endDate)) {
                      endDate = startDate;
                    }
                  } else {
                    endDate = picked;
                    if (endDate.isBefore(startDate)) {
                      startDate = endDate;
                    }
                  }
                });
              }
            }

            return Container(
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textSecondary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.download_rounded,
                          color: AppColors.secondaryBrown,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Download Laporan Excel',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.darkBrown,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Pilih rentang waktu untuk di-export',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Date Range Pickers
                  Row(
                    children: [
                      Expanded(
                        child: _buildDatePickerField(
                          label: 'Tanggal Mulai',
                          value: formatDate(startDate),
                          onTap: () => pickDate(isStart: true),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                      Expanded(
                        child: _buildDatePickerField(
                          label: 'Tanggal Akhir',
                          value: formatDate(endDate),
                          onTap: () => pickDate(isStart: false),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Info: data count preview
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.lightCream.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.2),
                      ),
                    ),
                    child: Builder(
                      builder: (context) {
                        final fmtStart = formatDate(startDate);
                        final fmtEnd = formatDate(endDate);

                        final prodCount = store.productions
                            .where(
                              (p) => _isInDateRange(
                                p.productionDate,
                                fmtStart,
                                fmtEnd,
                              ),
                            )
                            .length;
                        final distCount = store.distributions
                            .where(
                              (d) => _isInDateRange(
                                d.distributionDate,
                                fmtStart,
                                fmtEnd,
                              ),
                            )
                            .length;
                        final retCount = store.returns
                            .where(
                              (r) => _isInDateRange(
                                r.returnDate,
                                fmtStart,
                                fmtEnd,
                              ),
                            )
                            .length;

                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildCountChip(
                              'Produksi',
                              prodCount,
                              const Color(0xFFE8A817),
                            ),
                            _buildCountChip(
                              'Distribusi',
                              distCount,
                              AppColors.info,
                            ),
                            _buildCountChip(
                              'Retur',
                              retCount,
                              AppColors.danger,
                            ),
                          ],
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Download Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        // Capture context-dependent objects BEFORE any await
                        final nav = Navigator.of(context);
                        final messenger = ScaffoldMessenger.of(this.context);
                        try {
                          final bytes = ExcelExportService.exportToExcel(
                            productions: store.productions,
                            distributions: store.distributions,
                            returns: store.returns,
                            startDate: startDate,
                            endDate: endDate,
                          );

                          final filename =
                              'Laporan_Carofee_${formatDate(startDate)}_sd_${formatDate(endDate)}.xlsx';
                          await ExcelExportService.downloadFile(
                            bytes,
                            filename,
                          );

                          nav.pop();

                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'File $filename berhasil di-download!',
                              ),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } catch (e) {
                          nav.pop();
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Gagal export: $e'),
                              backgroundColor: AppColors.danger,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },

                      icon: const Icon(Icons.download_rounded, size: 20),
                      label: const Text('Download Excel'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.darkBrown,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSendNotificationModal([List<DistributionReport>? alerts]) {
    final userProfile = AuthService().currentUserProfile;
    final senderName = userProfile?.name ?? 'Admin';

    final alertItems = alerts ?? store.alertDistributions;
    String defaultMsg = '';
    if (alertItems.isNotEmpty) {
      final summary = alertItems.map((a) => '${a.productName} (${a.storeName})').take(5).join(', ');
      defaultMsg = 'Perhatian! Terdapat ${alertItems.length} batch roti yang memasuki masa kadaluwarsa/H-1: $summary. Mohon segera dicek dan diretur.';
    } else {
      defaultMsg = 'Perhatian untuk seluruh staf & kurir: Harap cek tanggal kadaluwarsa roti dipajang di masing-masing outlet hari ini.';
    }

    final messageController = TextEditingController(text: defaultMsg);
    String selectedOutlet = 'Semua Outlet';

    final outlets = ['Semua Outlet', ...store.distributions.map((d) => d.storeName).toSet()];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalContext).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.textSecondary.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            color: AppColors.danger,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Kirim Peringatan Expired',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.darkBrown,
                                ),
                              ),
                              Text(
                                'Broadcast notifikasi ke seluruh staf/kurir',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.volume_up_rounded, color: AppColors.danger),
                          tooltip: 'Tes Suara Notifikasi',
                          onPressed: () => AudioNotificationService().playNotificationSound(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Target Outlet / Toko',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedOutlet,
                      isExpanded: true,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.lightCream.withOpacity(0.3),
                        prefixIcon: const Icon(Icons.storefront_rounded, size: 18, color: Color(0xFF00796B)),
                      ),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedOutlet = val;
                          });
                        }
                      },
                      items: outlets.map((out) {
                        return DropdownMenuItem<String>(
                          value: out,
                          child: Text(out, style: const TextStyle(fontSize: 13)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Pesan Peringatan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: messageController,
                      maxLines: 3,
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Tuliskan instruksi atau pesan untuk staf...',
                        filled: true,
                        fillColor: AppColors.lightCream.withOpacity(0.3),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final msg = messageController.text.trim();
                          if (msg.isEmpty) return;

                          final notif = BroadcastNotification(
                            id: 'NTF-${DateTime.now().millisecondsSinceEpoch}',
                            title: '🚨 Peringatan Expired Roti',
                            message: msg,
                            senderName: senderName,
                            targetStore: selectedOutlet,
                            createdAt: DateTime.now().toIso8601String(),
                            alertCount: alertItems.length,
                          );

                          try {
                            await store.sendBroadcastNotification(notif);
                            if (modalContext.mounted) {
                              Navigator.pop(modalContext);
                              ScaffoldMessenger.of(modalContext).showSnackBar(
                                const SnackBar(
                                  content: Text('Peringatan expired berhasil dikirim ke seluruh staf!'),
                                  backgroundColor: AppColors.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          } catch (e) {
                            if (modalContext.mounted) {
                              ScaffoldMessenger.of(modalContext).showSnackBar(
                                SnackBar(
                                  content: Text('Gagal mengirim: $e'),
                                  backgroundColor: AppColors.danger,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: const Text('Kirim Peringatan Sekarang'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showNotificationCenterModal() {
    final currentUid = AuthService().currentUser?.uid ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            final notifications = store.notifications;

            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.textSecondary.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded, color: AppColors.danger, size: 24),
                      const SizedBox(width: 10),
                      const Text(
                        'Pusat Notifikasi & Peringatan', 
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBrown,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${notifications.length} Pesan',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Expanded(
                    child: notifications.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.notifications_none_rounded, size: 48, color: AppColors.textSecondary),
                                SizedBox(height: 8),
                                Text(
                                  'Belum ada notifikasi dari Admin',
                                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: notifications.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final notif = notifications[index];
                              final isRead = notif.readBy.contains(currentUid);

                              if (!isRead && currentUid.isNotEmpty) {
                                store.markNotificationAsRead(notif.id, currentUid);
                              }

                              return Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isRead ? AppColors.lightCream.withOpacity(0.3) : AppColors.dangerBg.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isRead ? AppColors.darkBrown.withOpacity(0.08) : AppColors.danger.withOpacity(0.3),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.campaign_rounded,
                                          size: 16,
                                          color: isRead ? AppColors.darkBrown : AppColors.danger,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            notif.title,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: isRead ? AppColors.textPrimary : AppColors.danger,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF00796B).withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            notif.targetStore,
                                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF004D40)),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      notif.message,
                                      style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.4),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Oleh: ${notif.senderName}',
                                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                                        ),
                                        Text(
                                          notif.createdAt.length >= 10 ? notif.createdAt.substring(0, 10) : notif.createdAt,
                                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  bool _isInDateRange(String dateStr, String startStr, String endStr) {
    return dateStr.compareTo(startStr) >= 0 && dateStr.compareTo(endStr) <= 0;
  }

  Widget _buildDatePickerField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.lightCream.withOpacity(0.3),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.textSecondary.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: AppColors.secondaryBrown,
                ),
                const SizedBox(width: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCountChip(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final totalProduksi = store.productions.fold<int>(
            0,
            (sum, e) => sum + e.quantity,
          );
          final totalDistribusi = store.distributions.fold<int>(
            0,
            (sum, e) => sum + e.quantity,
          );
          final totalRetur = store.returns.fold<int>(
            0,
            (sum, e) => sum + e.quantity,
          );
          final totalBatch = store.productions.length;
          final totalOutlet = store.distributions
              .map((d) => d.storeName)
              .toSet()
              .length;
          final totalLaporanRetur = store.returns.length;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header Greeting
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, Color(0xFFE8A817)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.bakery_dining_rounded,
                            color: AppColors.darkBrown,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Carofee Flow',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.darkBrown,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Management System',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Notification Bell Button
                      Builder(
                        builder: (context) {
                          final currentUid = AuthService().currentUser?.uid ?? '';
                          final unreadNotifCount = store.notifications.where((n) => !n.readBy.contains(currentUid)).length;

                          return GestureDetector(
                            onTap: _showNotificationCenterModal,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: unreadNotifCount > 0 ? AppColors.dangerBg : AppColors.primary.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: unreadNotifCount > 0 ? AppColors.danger.withOpacity(0.3) : AppColors.primary.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Icon(
                                    unreadNotifCount > 0 ? Icons.notifications_active_rounded : Icons.notifications_outlined,
                                    color: unreadNotifCount > 0 ? AppColors.danger : AppColors.secondaryBrown,
                                    size: 22,
                                  ),
                                ),
                                if (unreadNotifCount > 0)
                                  Positioned(
                                    top: -4,
                                    right: -4,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: AppColors.danger,
                                        shape: BoxShape.circle,
                                      ),
                                      constraints: const BoxConstraints(
                                        minWidth: 18,
                                        minHeight: 18,
                                      ),
                                      child: Text(
                                        '$unreadNotifCount',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),

                      // Download Excel Button
                      GestureDetector(
                        onTap: _showExportDialog,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.primary.withOpacity(0.3),
                            ),
                          ),
                          child: const Icon(
                            Icons.download_rounded,
                            color: AppColors.secondaryBrown,
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Expiry Alert Section ──────────────────────────────
                  if (store.alertDistributions.isNotEmpty) ...[
                    _buildExpiryAlertSection(store.alertDistributions),
                    const SizedBox(height: 20),
                  ],

                  // Overview Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.darkBrown, AppColors.secondaryBrown],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.darkBrown.withOpacity(0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.insights_rounded,
                              color: Colors.white70,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Ringkasan',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildBannerStat(
                                label: 'Produksi',
                                value: '$totalProduksi',
                                unit: 'Pcs',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: Colors.white24,
                            ),
                            Expanded(
                              child: _buildBannerStat(
                                label: 'Distribusi',
                                value: '$totalDistribusi',
                                unit: 'Pcs',
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 40,
                              color: Colors.white24,
                            ),
                            Expanded(
                              child: _buildBannerStat(
                                label: 'Retur',
                                value: '$totalRetur',
                                unit: 'Pcs',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Quick Stats Grid
                  const Text(
                    'Statistik',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _buildStatTile(
                          icon: Icons.bakery_dining_rounded,
                          iconBgColor: const Color(0xFFFFF3E0),
                          iconColor: const Color(0xFFE8A817),
                          label: 'Total Batch',
                          value: '$totalBatch',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatTile(
                          icon: Icons.storefront_rounded,
                          iconBgColor: const Color(0xFFE8F5E9),
                          iconColor: AppColors.success,
                          label: 'Outlet Aktif',
                          value: '$totalOutlet',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatTile(
                          icon: Icons.assignment_return_rounded,
                          iconBgColor: AppColors.dangerBg,
                          iconColor: AppColors.danger,
                          label: 'Laporan Retur',
                          value: '$totalLaporanRetur',
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // Quick Actions
                  const Text(
                    'Aksi Cepat',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  _buildActionCard(
                    icon: Icons.bakery_dining_rounded,
                    iconBgColor: const Color(0xFFFFF3E0),
                    iconColor: const Color(0xFFE8A817),
                    title: 'Produksi',
                    subtitle: 'Kelola data produksi roti',
                    onTap: () => widget.onNavigateToTab?.call(1),
                  ),
                  const SizedBox(height: 10),
                  _buildActionCard(
                    icon: Icons.local_shipping_rounded,
                    iconBgColor: const Color(0xFFE3F2FD),
                    iconColor: AppColors.info,
                    title: 'Distribusi',
                    subtitle: 'Kelola pengiriman ke outlet',
                    onTap: () => widget.onNavigateToTab?.call(2),
                  ),
                  const SizedBox(height: 10),
                  _buildActionCard(
                    icon: Icons.assignment_return_rounded,
                    iconBgColor: AppColors.dangerBg,
                    iconColor: AppColors.danger,
                    title: 'Retur',
                    subtitle: 'Kelola barang retur dari outlet',
                    onTap: () => widget.onNavigateToTab?.call(2),
                  ),
                  const SizedBox(height: 10),
                  _buildActionCard(
                    icon: Icons.campaign_rounded,
                    iconBgColor: AppColors.dangerBg,
                    iconColor: AppColors.danger,
                    title: '📢 Broadcast Peringatan Expired',
                    subtitle: 'Kirim notifikasi pengingat expired ke seluruh staf & kurir',
                    onTap: () => _showSendNotificationModal(),
                  ),
                  const SizedBox(height: 10),
                  _buildActionCard(
                    icon: Icons.assessment_rounded,
                    iconBgColor: AppColors.primary.withOpacity(0.15),
                    iconColor: AppColors.secondaryBrown,
                    title: 'Rekap Penjualan & Retur',
                    subtitle: 'Lihat data barang terjual vs retur per batch',
                    onTap: () => widget.onNavigateToTab?.call(3),
                  ),

                  const SizedBox(height: 28),

                  // Recent Activity
                  const Text(
                    'Aktivitas Terakhir',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  ..._buildRecentActivities(store),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpiryAlertSection(List<DistributionReport> alerts) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.dangerBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.danger.withOpacity(0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.12),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(13),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${alerts.length} Produk Butuh Perhatian',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.danger,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${alerts.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Alert rows
          ...alerts.map((d) {
            final expDate = DateHelper.parseDate(d.expiredDate) ?? todayDate;
            final daysLeft = expDate.difference(todayDate).inDays;
            final isExpired = daysLeft < 0;
            final label = isExpired
                ? '${daysLeft.abs()} hari lalu'
                : daysLeft == 0
                ? 'Hari ini'
                : 'Besok (H-1)';
            final labelColor = isExpired
                ? AppColors.danger
                : const Color(0xFFE65100);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.danger.withOpacity(0.1)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: labelColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      isExpired ? Icons.error_outline : Icons.schedule_rounded,
                      color: labelColor,
                      size: 17,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.productName,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          d.storeName,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: labelColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          isExpired ? '⚠ Sudah Expired' : '🕐 $label',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: labelColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Exp: ${d.expiredDate}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),

          // Footer action
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.08),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(13),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _showSendNotificationModal(alerts),
                    icon: const Icon(Icons.campaign_rounded, size: 16, color: AppColors.danger),
                    label: const Text(
                      'Kirim Peringatan Ke Staf',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 18, color: AppColors.danger.withOpacity(0.2)),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => widget.onNavigateToTab?.call(2),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.textSecondary),
                    label: const Text(
                      'Lihat Distribusi',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerStat({
    required String label,
    required String value,
    required String unit,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$unit · $label',
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white60,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatTile({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.darkBrown.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: AppColors.darkBrown.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return CustomCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
            size: 22,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildRecentActivities(DataStore store) {
    // Combine recent items from all 3 data sources
    final List<_ActivityItem> activities = [];

    for (final p in store.productions.take(3)) {
      activities.add(
        _ActivityItem(
          icon: Icons.bakery_dining_rounded,
          iconColor: const Color(0xFFE8A817),
          iconBgColor: const Color(0xFFFFF3E0),
          title: 'Produksi: ${p.productName}',
          subtitle: '${p.quantity} Pcs · ${p.productionDate}',
        ),
      );
    }

    for (final d in store.distributions.take(3)) {
      activities.add(
        _ActivityItem(
          icon: Icons.local_shipping_rounded,
          iconColor: AppColors.info,
          iconBgColor: const Color(0xFFE3F2FD),
          title: 'Distribusi: ${d.productName}',
          subtitle: '${d.quantity} Pcs → ${d.storeName}',
        ),
      );
    }

    for (final r in store.returns.take(2)) {
      activities.add(
        _ActivityItem(
          icon: Icons.assignment_return_rounded,
          iconColor: AppColors.danger,
          iconBgColor: AppColors.dangerBg,
          title: 'Retur: ${r.productName}',
          subtitle: '${r.quantity} Pcs · ${r.reason}',
        ),
      );
    }

    if (activities.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32.0),
          child: Center(
            child: Text(
              'Belum ada aktivitas',
              style: TextStyle(
                color: AppColors.textSecondary.withOpacity(0.6),
                fontSize: 13,
              ),
            ),
          ),
        ),
      ];
    }

    return activities.map((item) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: CustomCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.iconBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(item.icon, color: item.iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }
}

class _ActivityItem {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;

  _ActivityItem({
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
  });
}
