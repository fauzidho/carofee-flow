import 'package:flutter_test/flutter_test.dart';
import 'package:carofee_management_systm/models/models.dart';

void main() {
  group('BatchSettlementReport Tests', () {
    test('isSettled is false if there is a partial return and it is not expired or sold out', () {
      final futureDate = DateTime.now().add(const Duration(days: 5));
      final expiredDateStr = '${futureDate.year}-${futureDate.month.toString().padLeft(2, '0')}-${futureDate.day.toString().padLeft(2, '0')}';

      final report = BatchSettlementReport(
        distributionId: 'DST-001',
        batchCode: 'BTC-001',
        productName: 'Croissant',
        storeName: 'Outlet A',
        totalDistributed: 10,
        totalReturned: 3, // Partial return
        distributionDate: '2026-08-20',
        expiredDate: expiredDateStr, // Future date
        returnReasons: ['Kemasan Rusak'],
        isSoldOut: false,
      );

      expect(report.isSettled, isFalse);
    });

    test('isSettled is true if isSoldOut is true', () {
      final report = BatchSettlementReport(
        distributionId: 'DST-001',
        batchCode: 'BTC-001',
        productName: 'Croissant',
        storeName: 'Outlet A',
        totalDistributed: 10,
        totalReturned: 3,
        distributionDate: '2026-08-20',
        expiredDate: '2030-12-31',
        returnReasons: ['Kemasan Rusak'],
        isSoldOut: true,
      );

      expect(report.isSettled, isTrue);
    });

    test('isSettled is true if isExpired is true', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 5));
      final expiredDateStr = '${pastDate.year}-${pastDate.month.toString().padLeft(2, '0')}-${pastDate.day.toString().padLeft(2, '0')}';

      final report = BatchSettlementReport(
        distributionId: 'DST-001',
        batchCode: 'BTC-001',
        productName: 'Croissant',
        storeName: 'Outlet A',
        totalDistributed: 10,
        totalReturned: 0,
        distributionDate: '2026-08-10',
        expiredDate: expiredDateStr, // Past date
        returnReasons: [],
        isSoldOut: false,
      );

      expect(report.isSettled, isTrue);
    });

    test('isSettled is true if totalReturned equals totalDistributed', () {
      final report = BatchSettlementReport(
        distributionId: 'DST-001',
        batchCode: 'BTC-001',
        productName: 'Croissant',
        storeName: 'Outlet A',
        totalDistributed: 10,
        totalReturned: 10, // Fully returned
        distributionDate: '2026-08-20',
        expiredDate: '2030-12-31',
        returnReasons: ['Kadaluwarsa'],
        isSoldOut: false,
      );

      expect(report.isSettled, isTrue);
    });
  });

  group('ReturnReport Tests', () {
    test('ReturnReport correctly serializes and deserializes creatorUid', () {
      final report = ReturnReport(
        id: 'RET-101',
        distributionId: 'DST-001',
        productName: 'Brownies',
        outletName: 'Outlet B',
        quantity: 2,
        reason: 'Kemasan Rusak',
        returnDate: '2026-08-31',
        notes: 'Bungkusan robek',
        responsiblePerson: 'Budi',
        creatorUid: 'user-uid-123',
      );

      final map = report.toMap();
      expect(map['creatorUid'], 'user-uid-123');

      final deserialized = ReturnReport.fromMap(map);
      expect(deserialized.creatorUid, 'user-uid-123');
      expect(deserialized.responsiblePerson, 'Budi');
    });
  });
}
