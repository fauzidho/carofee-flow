import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/models.dart';
import '../utils/date_helper.dart';
import '../services/audio_service.dart';

/// Central Firestore data repository.
/// Holds real-time stream subscriptions for productions, distributions, and returns.
/// Call [reinitialize] after user authentication to start streams with valid credentials.
class DataStore extends ChangeNotifier {
  static final DataStore _instance = DataStore._internal();
  factory DataStore() => _instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  StreamSubscription? _productionsSub;
  StreamSubscription? _distributionsSub;
  StreamSubscription? _returnsSub;
  StreamSubscription? _notificationsSub;

  bool _notificationsInitialized = false;
  final StreamController<BroadcastNotification> _onNewNotificationController = StreamController<BroadcastNotification>.broadcast();
  Stream<BroadcastNotification> get onNewNotificationStream => _onNewNotificationController.stream;

  DataStore._internal();

  List<String> get availableProducts {
    final products = <String>{};
    for (var prod in _productions) {
      if (prod.productName.trim().isNotEmpty) {
        products.add(prod.productName.trim());
      }
    }
    for (var dist in _distributions) {
      if (dist.productName.trim().isNotEmpty) {
        products.add(dist.productName.trim());
      }
    }
    for (var ret in _returns) {
      if (ret.productName.trim().isNotEmpty) {
        products.add(ret.productName.trim());
      }
    }
    return products.toList();
  }

  final List<ProductionReport> _productions = [];
  final List<DistributionReport> _distributions = [];
  final List<ReturnReport> _returns = [];
  final List<BroadcastNotification> _notifications = [];

  List<ProductionReport> get productions => List.unmodifiable(_productions);
  List<DistributionReport> get distributions => List.unmodifiable(_distributions);
  List<ReturnReport> get returns => List.unmodifiable(_returns);
  List<BroadcastNotification> get notifications => List.unmodifiable(_notifications);

  /// Call this after the user has successfully authenticated.
  /// Cancels any old subscriptions first to avoid duplicate listeners.
  void reinitialize() {
    _cancelSubscriptions();
    _productions.clear();
    _distributions.clear();
    _returns.clear();
    _notifications.clear();
    _notificationsInitialized = false;
    _initFirebase();
  }

  /// Cancels all active subscriptions and clears all cached data.
  /// Call this on user logout.
  void clear() {
    _cancelSubscriptions();
    _productions.clear();
    _distributions.clear();
    _returns.clear();
    _notifications.clear();
    _notificationsInitialized = false;
    notifyListeners();
  }

  void _cancelSubscriptions() {
    _productionsSub?.cancel();
    _distributionsSub?.cancel();
    _returnsSub?.cancel();
    _notificationsSub?.cancel();
    _productionsSub = null;
    _distributionsSub = null;
    _returnsSub = null;
    _notificationsSub = null;
  }

  void _initFirebase() {
    // Listen to productions
    _productionsSub = _firestore.collection('productions').snapshots().listen((snapshot) {
      _productions.clear();
      for (var doc in snapshot.docs) {
        try {
          _productions.add(ProductionReport.fromMap(doc.data()));
        } catch (e) {
          debugPrint('[DataStore] Skipped bad production doc ${doc.id}: $e');
        }
      }
      _productions.sort((a, b) => b.productionDate.compareTo(a.productionDate));
      debugPrint('[DataStore] Productions loaded: ${_productions.length}');
      notifyListeners();
    }, onError: (error) {
      debugPrint('Firestore Productions subscription error: $error');
    });

    // Listen to distributions
    _distributionsSub = _firestore.collection('distributions').snapshots().listen((snapshot) {
      _distributions.clear();
      for (var doc in snapshot.docs) {
        try {
          _distributions.add(DistributionReport.fromMap(doc.data()));
        } catch (e) {
          debugPrint('[DataStore] Skipped bad distribution doc ${doc.id}: $e');
        }
      }
      _distributions.sort((a, b) => b.distributionDate.compareTo(a.distributionDate));
      debugPrint('[DataStore] Distributions loaded: ${_distributions.length}');
      notifyListeners();
    }, onError: (error) {
      debugPrint('Firestore Distributions subscription error: $error');
    });

    // Listen to returns
    _returnsSub = _firestore.collection('returns').snapshots().listen((snapshot) {
      _returns.clear();
      for (var doc in snapshot.docs) {
        try {
          _returns.add(ReturnReport.fromMap(doc.data()));
        } catch (e) {
          debugPrint('[DataStore] Skipped bad return doc ${doc.id}: $e');
        }
      }
      _returns.sort((a, b) => b.returnDate.compareTo(a.returnDate));
      debugPrint('[DataStore] Returns loaded: ${_returns.length}');
      notifyListeners();
    }, onError: (error) {
      debugPrint('Firestore Returns subscription error: $error');
    });

    // Listen to broadcast notifications
    _notificationsSub = _firestore.collection('notifications').snapshots().listen((snapshot) {
      final newlyAddedNotifs = <BroadcastNotification>[];
      for (var change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          try {
            newlyAddedNotifs.add(BroadcastNotification.fromMap(change.doc.data() as Map<String, dynamic>));
          } catch (e) {
            debugPrint('[DataStore] Error parsing added notification: $e');
          }
        }
      }

      _notifications.clear();
      for (var doc in snapshot.docs) {
        try {
          _notifications.add(BroadcastNotification.fromMap(doc.data()));
        } catch (e) {
          debugPrint('[DataStore] Skipped bad notification doc ${doc.id}: $e');
        }
      }
      _notifications.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      debugPrint('[DataStore] Notifications loaded: ${_notifications.length}');

      if (_notificationsInitialized) {
        for (var notif in newlyAddedNotifs) {
          AudioNotificationService().playNotificationSound();
          _onNewNotificationController.add(notif);
        }
      } else {
        _notificationsInitialized = true;
      }

      notifyListeners();
    }, onError: (error) {
      debugPrint('Firestore Notifications subscription error: $error');
    });
  }

  Future<void> sendBroadcastNotification(BroadcastNotification notification) async {
    try {
      await _firestore.collection('notifications').doc(notification.id).set(notification.toMap());
    } catch (e) {
      debugPrint('Error sending notification: $e');
      rethrow;
    }
  }

  Future<void> markNotificationAsRead(String notificationId, String userUid) async {
    try {
      final docRef = _firestore.collection('notifications').doc(notificationId);
      await docRef.update({
        'readBy': FieldValue.arrayUnion([userUid]),
      });
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> addProduction(ProductionReport report) async {
    try {
      await _firestore.collection('productions').doc(report.id).set(report.toMap());
    } catch (e) {
      debugPrint('Error adding production: $e');
      rethrow;
    }
  }

  /// Deletes a production record and cascades deletion to related distributions and returns.
  /// Use this when the user needs to revise/correct an incorrectly entered production.
  Future<void> deleteProduction(ProductionReport production) async {
    try {
      final batch = _firestore.batch();

      // Find all distributions linked to this production
      final linkedDistributions = _distributions.where((d) {
        if (d.productionId != null && d.productionId!.isNotEmpty) {
          return d.productionId == production.id;
        } else if (d.batchCode != null && d.batchCode!.isNotEmpty) {
          return d.batchCode == production.batchCode;
        }
        return false;
      }).toList();

      // Delete all returns linked to those distributions
      for (final dist in linkedDistributions) {
        final linkedReturns = _returns.where((r) {
          if (r.distributionId != null && r.distributionId!.isNotEmpty) {
            return r.distributionId == dist.id;
          } else if (r.batchCode != null && r.batchCode!.isNotEmpty) {
            return r.batchCode == dist.batchCode;
          }
          return false;
        });
        for (final ret in linkedReturns) {
          batch.delete(_firestore.collection('returns').doc(ret.id));
        }
        // Delete the distribution itself
        batch.delete(_firestore.collection('distributions').doc(dist.id));
      }

      // Delete the production document
      batch.delete(_firestore.collection('productions').doc(production.id));

      await batch.commit();
      debugPrint('[DataStore] Deleted production ${production.id} and ${linkedDistributions.length} linked distributions');
    } catch (e) {
      debugPrint('Error deleting production: $e');
      rethrow;
    }
  }

  Future<void> addDistribution(DistributionReport report) async {
    try {
      await _firestore.collection('distributions').doc(report.id).set(report.toMap());
    } catch (e) {
      debugPrint('Error adding distribution: $e');
      rethrow;
    }
  }

  Future<void> addReturn(ReturnReport report) async {
    try {
      await _firestore.collection('returns').doc(report.id).set(report.toMap());
      // Auto-check if distribution has 0 remaining returnable quantity
      if (report.distributionId != null) {
        final distIndex = _distributions.indexWhere((d) => d.id == report.distributionId);
        if (distIndex != -1) {
          final dist = _distributions[distIndex];
          if (getMaxReturnableQuantity(dist) == 0) {
            markAsSoldOut(dist.id);
          }
        }
      }
    } catch (e) {
      debugPrint('Error adding return: $e');
      rethrow;
    }
  }

  void markAsSoldOut(String distributionId) {
    setSoldOutStatus(distributionId, true);
  }

  void setSoldOutStatus(String distributionId, bool status) {
    _firestore.collection('distributions').doc(distributionId).update({'isSoldOut': status}).catchError((e) {
      debugPrint('Error setting sold out status: $e');
    });
  }

  Future<void> deleteReturn(ReturnReport report) async {
    try {
      await _firestore.collection('returns').doc(report.id).delete();
      if (report.distributionId != null) {
        final distIndex = _distributions.indexWhere((d) => d.id == report.distributionId);
        if (distIndex != -1) {
          final dist = _distributions[distIndex];
          // Unmark sold out status if it was marked
          if (dist.isSoldOut) {
            setSoldOutStatus(dist.id, false);
          }
        }
      }
    } catch (e) {
      debugPrint('Error deleting return: $e');
      rethrow;
    }
  }

  Future<void> returnToWarehouse({
    required DistributionReport distribution,
    required int returnQty,
    required int currentReturnedQty,
  }) async {
    try {
      if (returnQty >= distribution.quantity) {
        // Hapus dokumen distribusi jika semua kuantitas dikembalikan
        await _firestore.collection('distributions').doc(distribution.id).delete();
        
        // Hapus juga semua retur terkait demi konsistensi
        final batch = _firestore.batch();
        final matchingReturns = _returns.where((r) {
          if (r.distributionId != null && r.distributionId!.isNotEmpty) {
            return r.distributionId == distribution.id;
          }
          return r.productName == distribution.productName && r.outletName == distribution.storeName;
        });
        for (final r in matchingReturns) {
          batch.delete(_firestore.collection('returns').doc(r.id));
        }
        await batch.commit();
      } else {
        // Kurangi kuantitas pengiriman
        final newQuantity = distribution.quantity - returnQty;
        final isCompleted = newQuantity <= currentReturnedQty;
        await _firestore.collection('distributions').doc(distribution.id).update({
          'quantity': newQuantity,
          'isSoldOut': isCompleted,
        });
      }
    } catch (e) {
      debugPrint('Error returning to warehouse: $e');
      rethrow;
    }
  }

  /// Calculates remaining stock of a production batch in main warehouse
  int getWarehouseStockForProduction(ProductionReport production) {
    int totalDistributed = 0;
    for (final d in _distributions) {
      bool isMatch = false;
      if (d.productionId != null && d.productionId!.isNotEmpty) {
        isMatch = d.productionId == production.id;
      } else if (d.batchCode != null && d.batchCode!.isNotEmpty) {
        isMatch = d.batchCode == production.batchCode;
      } else {
        // Fallback for legacy data without IDs
        isMatch = d.productName == production.productName &&
            d.distributionDate == production.productionDate;
      }

      if (isMatch) {
        totalDistributed += d.quantity;
      }
    }
    final remaining = production.quantity - totalDistributed;
    return remaining < 0 ? 0 : remaining;
  }

  /// Calculates total quantity returned for a specific distribution record
  int getReturnedQuantityForDistribution(DistributionReport distribution) {
    int total = 0;
    for (final r in _returns) {
      bool isMatch = false;
      if (r.distributionId != null && r.distributionId!.isNotEmpty) {
        isMatch = r.distributionId == distribution.id;
      } else if (r.batchCode != null && r.batchCode!.isNotEmpty) {
        isMatch = r.batchCode == distribution.batchCode;
      } else {
        // Fallback for legacy data
        isMatch = r.productName == distribution.productName &&
            r.outletName == distribution.storeName;
      }

      if (isMatch) {
        total += r.quantity;
      }
    }
    return total;
  }

  /// Calculates maximum remaining quantity that can be returned for a distribution
  int getMaxReturnableQuantity(DistributionReport distribution) {
    if (distribution.isSoldOut) return 0;
    final returned = getReturnedQuantityForDistribution(distribution);
    final maxQty = distribution.quantity - returned;
    return maxQty < 0 ? 0 : maxQty;
  }

  /// Checks if a distribution can accept additional return reports
  bool canAddReturn(DistributionReport distribution) {
    if (distribution.isSoldOut) return false;
    return getMaxReturnableQuantity(distribution) > 0;
  }

  /// Calculates batch settlement reports dynamically
  List<BatchSettlementReport> getSettlementReports() {
    final List<BatchSettlementReport> list = [];
    for (final dist in _distributions) {
      final matchingReturns = _returns.where((r) {
        if (r.distributionId != null && r.distributionId!.isNotEmpty) {
          return r.distributionId == dist.id;
        } else if (r.batchCode != null && r.batchCode!.isNotEmpty) {
          return r.batchCode == dist.batchCode;
        } else {
          return r.productName == dist.productName && r.outletName == dist.storeName;
        }
      }).toList();

      final totalReturned = matchingReturns.fold<int>(0, (total, item) => total + item.quantity);
      final reasons = matchingReturns
          .map((r) => '${r.reason} (${r.quantity} Pcs)')
          .toSet()
          .toList();

      list.add(
        BatchSettlementReport(
          distributionId: dist.id,
          batchCode: dist.batchCode ?? 'BTC-STD-${dist.id}',
          productName: dist.productName,
          storeName: dist.storeName,
          totalDistributed: dist.quantity,
          totalReturned: totalReturned,
          distributionDate: dist.distributionDate,
          expiredDate: dist.expiredDate,
          returnReasons: reasons,
          isSoldOut: dist.isSoldOut,
        ),
      );
    }
    return list;
  }

  /// Calculates aggregated analytics per store/outlet
  List<StoreAnalyticsReport> getStoreAnalyticsReports() {
    final Map<String, List<DistributionReport>> grouped = {};
    for (final d in _distributions) {
      grouped.putIfAbsent(d.storeName, () => []).add(d);
    }

    final List<StoreAnalyticsReport> result = [];
    grouped.forEach((storeName, items) {
      final totalDistributed = items.fold<int>(0, (acc, item) => acc + item.quantity);
      final totalReturned = items.fold<int>(0, (acc, item) => acc + getReturnedQuantityForDistribution(item));
      
      int activeRemaining = 0;
      int completedSold = 0;
      int activeCount = 0;
      int completedCount = 0;

      for (final item in items) {
        final ret = getReturnedQuantityForDistribution(item);
        final rem = item.quantity - ret;
        if (item.isSoldOut) {
          completedCount++;
          completedSold += (rem > 0 ? rem : 0);
        } else {
          activeCount++;
          activeRemaining += (rem > 0 ? rem : 0);
        }
      }

      result.add(
        StoreAnalyticsReport(
          storeName: storeName,
          totalDistributed: totalDistributed,
          totalReturned: totalReturned,
          totalActiveRemaining: activeRemaining,
          totalCompletedSold: completedSold,
          activeBatchesCount: activeCount,
          completedBatchesCount: completedCount,
        ),
      );
    });

    result.sort((a, b) => b.totalDistributed.compareTo(a.totalDistributed));
    return result;
  }

  /// Calculates aggregated analytics per product
  List<ProductAnalyticsReport> getProductAnalyticsReports() {
    final Set<String> productNames = {};
    for (final p in _productions) {
      if (p.productName.trim().isNotEmpty) productNames.add(p.productName.trim());
    }
    for (final d in _distributions) {
      if (d.productName.trim().isNotEmpty) productNames.add(d.productName.trim());
    }

    final List<ProductAnalyticsReport> result = [];
    for (final name in productNames) {
      final totalProduced = _productions
          .where((p) => p.productName.trim() == name)
          .fold<int>(0, (acc, p) => acc + p.quantity);

      final matchingDists = _distributions.where((d) => d.productName.trim() == name).toList();
      final totalDistributed = matchingDists.fold<int>(0, (acc, d) => acc + d.quantity);
      final totalReturned = matchingDists.fold<int>(0, (acc, d) => acc + getReturnedQuantityForDistribution(d));

      int activeRemaining = 0;
      int completedSold = 0;

      for (final d in matchingDists) {
        final ret = getReturnedQuantityForDistribution(d);
        final rem = d.quantity - ret;
        if (d.isSoldOut) {
          completedSold += (rem > 0 ? rem : 0);
        } else {
          activeRemaining += (rem > 0 ? rem : 0);
        }
      }

      result.add(
        ProductAnalyticsReport(
          productName: name,
          totalProduced: totalProduced,
          totalDistributed: totalDistributed,
          totalReturned: totalReturned,
          totalActiveRemaining: activeRemaining,
          totalCompletedSold: completedSold,
        ),
      );
    }

    result.sort((a, b) => b.totalDistributed.compareTo(a.totalDistributed));
    return result;
  }

  /// Returns distributions that are expiring today, tomorrow (H-1),
  /// or already past expired — and have NO matching return record and NOT marked sold out.
  List<DistributionReport> get alertDistributions {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    return _distributions.where((d) {
      if (d.isSoldOut) return false;

      final expDate = DateHelper.parseDate(d.expiredDate);
      if (expDate == null) return false;
      final daysLeft = expDate.difference(todayDate).inDays;
      final isNearExpiry = daysLeft <= 1;

      // Check if already returned
      final returnedQty = getReturnedQuantityForDistribution(d);
      final isFullyReturned = returnedQty >= d.quantity;

      return isNearExpiry && !isFullyReturned;
    }).toList();
  }
}
