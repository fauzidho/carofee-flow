import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../models/models.dart';
import 'dashboard/dashboard_screen.dart';
import 'production/production_list_screen.dart';
import 'tracking/distribution_list_screen.dart';
import 'settlement/batch_settlement_screen.dart';
import 'profile/profile_screen.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;
  
  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _currentIndex;
  StreamSubscription<BroadcastNotification>? _notifSub;

  void _navigateToTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    _notifSub = DataStore().onNewNotificationStream.listen((notif) {
      if (mounted) {
        _showVisualNotificationPopup(notif);
      }
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  void _showVisualNotificationPopup(BroadcastNotification notif) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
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
                child: const Icon(Icons.campaign_rounded, color: AppColors.danger, size: 24),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  notif.title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.danger),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00796B).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Target: ${notif.targetStore}',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF004D40)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                notif.message,
                style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.4),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Dari: ${notif.senderName}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    notif.createdAt.length >= 10 ? notif.createdAt.substring(0, 10) : notif.createdAt,
                    style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Mengerti / OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = DataStore();

    final screens = <Widget>[
      DashboardScreen(onNavigateToTab: _navigateToTab),
      const ProductionListScreen(),
      const DistributionListScreen(),
      const BatchSettlementScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final alertCount = store.alertDistributions.length;

          return Container(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: AppColors.darkBrown.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              backgroundColor: AppColors.background,
              selectedItemColor: AppColors.secondaryBrown,
              unselectedItemColor: AppColors.textSecondary.withOpacity(0.6),
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 10),
              type: BottomNavigationBarType.fixed,
              elevation: 0,
              items: [
                const BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard_rounded, color: AppColors.secondaryBrown),
                  label: 'Dashboard',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.bakery_dining_rounded),
                  activeIcon: Icon(Icons.bakery_dining, color: AppColors.secondaryBrown),
                  label: 'Produksi',
                ),
                BottomNavigationBarItem(
                  icon: alertCount > 0
                      ? Badge(
                          label: Text('$alertCount'),
                          backgroundColor: AppColors.danger,
                          child: const Icon(Icons.local_shipping_outlined),
                        )
                      : const Icon(Icons.local_shipping_outlined),
                  activeIcon: alertCount > 0
                      ? Badge(
                          label: Text('$alertCount'),
                          backgroundColor: AppColors.danger,
                          child: const Icon(Icons.local_shipping, color: AppColors.secondaryBrown),
                        )
                      : const Icon(Icons.local_shipping, color: AppColors.secondaryBrown),
                  label: 'Distribusi',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.assessment_outlined),
                  activeIcon: Icon(Icons.assessment_rounded, color: AppColors.secondaryBrown),
                  label: 'Rekap',
                ),
                const BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline),
                  activeIcon: Icon(Icons.person, color: AppColors.secondaryBrown),
                  label: 'Profil',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
