import '../utils/date_helper.dart';

class ProductionReport {
  final String id;
  final String batchCode;
  final String productName;
  final String productionDate;
  final String expiredDate;
  final int quantity;
  final String responsiblePerson;

  ProductionReport({
    required this.id,
    required this.batchCode,
    required this.productName,
    required this.productionDate,
    required this.expiredDate,
    required this.quantity,
    required this.responsiblePerson,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'batchCode': batchCode,
      'productName': productName,
      'productionDate': productionDate,
      'expiredDate': expiredDate,
      'quantity': quantity,
      'responsiblePerson': responsiblePerson,
    };
  }

  factory ProductionReport.fromMap(Map<String, dynamic> map) {
    return ProductionReport(
      id: map['id'] ?? '',
      batchCode: map['batchCode'] ?? '',
      productName: map['productName'] ?? '',
      productionDate: map['productionDate'] ?? '',
      expiredDate: map['expiredDate'] ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      responsiblePerson: map['responsiblePerson'] ?? '',
    );
  }
}

class DistributionReport { 
  final String id;
  final String? productionId;
  final String? batchCode;
  final String productName;
  final String storeName;
  final String senderName;
  final int quantity;
  final String distributionDate;
  final String expiredDate;
  bool isSoldOut;

  DistributionReport({
    required this.id,
    this.productionId,
    this.batchCode,
    required this.productName,
    required this.storeName,
    required this.senderName,
    required this.quantity,
    required this.distributionDate,
    required this.expiredDate,
    this.isSoldOut = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productionId': productionId,
      'batchCode': batchCode,
      'productName': productName,
      'storeName': storeName,
      'senderName': senderName,
      'quantity': quantity,
      'distributionDate': distributionDate,
      'expiredDate': expiredDate,
      'isSoldOut': isSoldOut,
    };
  }

  factory DistributionReport.fromMap(Map<String, dynamic> map) {
    return DistributionReport(
      id: map['id'] ?? '',
      productionId: map['productionId'],
      batchCode: map['batchCode'],
      productName: map['productName'] ?? '',
      storeName: map['storeName'] ?? '',
      senderName: map['senderName'] ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      distributionDate: map['distributionDate'] ?? '',
      expiredDate: map['expiredDate'] ?? '',
      isSoldOut: map['isSoldOut'] ?? false,
    );
  }
}

class ReturnReport {
  final String id;
  final String? distributionId;
  final String? batchCode;
  final String productName;
  final String outletName;
  final int quantity;
  final String reason;
  final String returnDate;
  final String notes;
  final String responsiblePerson;
  final String? creatorUid;

  ReturnReport({
    required this.id,
    this.distributionId,
    this.batchCode,
    required this.productName,
    required this.outletName,
    required this.quantity,
    required this.reason,
    required this.returnDate,
    required this.notes,
    required this.responsiblePerson,
    this.creatorUid,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'distributionId': distributionId,
      'batchCode': batchCode,
      'productName': productName,
      'outletName': outletName,
      'quantity': quantity,
      'reason': reason,
      'returnDate': returnDate,
      'notes': notes,
      'responsiblePerson': responsiblePerson,
      'creatorUid': creatorUid,
    };
  }

  factory ReturnReport.fromMap(Map<String, dynamic> map) {
    return ReturnReport(
      id: map['id'] ?? '',
      distributionId: map['distributionId'],
      batchCode: map['batchCode'],
      productName: map['productName'] ?? '',
      outletName: map['outletName'] ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      reason: map['reason'] ?? '',
      returnDate: map['returnDate'] ?? '',
      notes: map['notes'] ?? '',
      responsiblePerson: map['responsiblePerson'] ?? '',
      creatorUid: map['creatorUid'],
    );
  }
}

class BatchSettlementReport {
  final String distributionId;
  final String batchCode;
  final String productName;
  final String storeName;
  final int totalDistributed;
  final int totalReturned;
  final String distributionDate;
  final String expiredDate;
  final List<String> returnReasons;
  final bool isSoldOut;

  BatchSettlementReport({
    required this.distributionId,
    required this.batchCode,
    required this.productName,
    required this.storeName,
    required this.totalDistributed,
    required this.totalReturned,
    required this.distributionDate,
    required this.expiredDate,
    required this.returnReasons,
    this.isSoldOut = false,
  });

  int get totalSold {
    if (isSoldOut && totalReturned == 0) return totalDistributed;
    final sold = totalDistributed - totalReturned;
    return sold < 0 ? 0 : sold;
  }

  double get sellThroughPercentage {
    if (totalDistributed == 0) return 0.0;
    return (totalSold / totalDistributed) * 100;
  }

  double get returnPercentage {
    if (totalDistributed == 0) return 0.0;
    return (totalReturned / totalDistributed) * 100;
  }

  bool get isExpired {
    final exp = DateHelper.parseDate(expiredDate);
    if (exp == null) return false;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final expCompareDate = DateTime(exp.year, exp.month, exp.day);
    return todayDate.isAfter(expCompareDate) || todayDate.isAtSameMomentAs(expCompareDate);
  }

  bool get isSettled => isSoldOut || isExpired || totalReturned >= totalDistributed;
}

class StoreAnalyticsReport {
  final String storeName;
  final int totalDistributed;
  final int totalReturned;
  final int totalActiveRemaining;
  final int totalCompletedSold;
  final int activeBatchesCount;
  final int completedBatchesCount;

  StoreAnalyticsReport({
    required this.storeName,
    required this.totalDistributed,
    required this.totalReturned,
    required this.totalActiveRemaining,
    required this.totalCompletedSold,
    required this.activeBatchesCount,
    required this.completedBatchesCount,
  });

  double get sellThroughPercentage {
    if (totalDistributed == 0) return 0.0;
    return (totalCompletedSold / totalDistributed) * 100;
  }

  double get returnPercentage {
    if (totalDistributed == 0) return 0.0;
    return (totalReturned / totalDistributed) * 100;
  }
}

class ProductAnalyticsReport {
  final String productName;
  final int totalProduced;
  final int totalDistributed;
  final int totalReturned;
  final int totalActiveRemaining;
  final int totalCompletedSold;

  ProductAnalyticsReport({
    required this.productName,
    required this.totalProduced,
    required this.totalDistributed,
    required this.totalReturned,
    required this.totalActiveRemaining,
    required this.totalCompletedSold,
  });

  double get sellThroughPercentage {
    if (totalDistributed == 0) return 0.0;
    return (totalCompletedSold / totalDistributed) * 100;
  }

  double get returnPercentage {
    if (totalDistributed == 0) return 0.0;
    return (totalReturned / totalDistributed) * 100;
  }
}

class BroadcastNotification {
  final String id;
  final String title;
  final String message;
  final String senderName;
  final String targetStore;
  final String createdAt;
  final int alertCount;
  final List<String> readBy;

  BroadcastNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.senderName,
    required this.targetStore,
    required this.createdAt,
    required this.alertCount,
    this.readBy = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'senderName': senderName,
      'targetStore': targetStore,
      'createdAt': createdAt,
      'alertCount': alertCount,
      'readBy': readBy,
    };
  }

  factory BroadcastNotification.fromMap(Map<String, dynamic> map) {
    return BroadcastNotification(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      message: map['message'] ?? '',
      senderName: map['senderName'] ?? '',
      targetStore: map['targetStore'] ?? 'Semua Outlet',
      createdAt: map['createdAt'] ?? '',
      alertCount: (map['alertCount'] as num?)?.toInt() ?? 0,
      readBy: List<String>.from(map['readBy'] ?? []),
    );
  }
}
