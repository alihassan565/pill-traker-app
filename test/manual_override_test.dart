import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medicine_tracker/models/medicine.dart';

void main() {
  group('Manual Override Feature Tests', () {
    test('MedicineRecord fromMap handles updatedManually null', () {
      final map = {
        'id': '1',
        'userId': 'user1',
        'medicineId': 'med1',
        'scheduledTime': Timestamp.fromDate(DateTime.now()),
        'isTaken': false,
        'isMissed': false,
        // updatedManually is null
      };

      final record = MedicineRecord.fromMap(map);

      expect(record.updatedManually, false);
      expect(record.updatedManuallyAt, null);
    });

    test('MedicineRecord fromMap handles updatedManuallyAt null', () {
      final map = {
        'id': '1',
        'userId': 'user1',
        'medicineId': 'med1',
        'scheduledTime': Timestamp.fromDate(DateTime.now()),
        'isTaken': false,
        'isMissed': false,
        'updatedManually': true,
        // updatedManuallyAt is null
      };

      final record = MedicineRecord.fromMap(map);

      expect(record.updatedManually, true);
      expect(record.updatedManuallyAt, null);
    });

    test('MedicineRecord toMap includes updatedManuallyAt', () {
      final now = DateTime.now();
      final record = MedicineRecord(
        id: '1',
        userId: 'user1',
        medicineId: 'med1',
        scheduledTime: now,
        updatedManually: true,
        updatedManuallyAt: now,
      );

      final map = record.toMap();

      expect(map['updatedManually'], true);
      expect(map['updatedManuallyAt'], isNotNull);
    });

    test('MedicineRecord copyWith preserves updatedManuallyAt', () {
      final now = DateTime.now();
      final record = MedicineRecord(
        id: '1',
        userId: 'user1',
        medicineId: 'med1',
        scheduledTime: now,
        updatedManually: true,
        updatedManuallyAt: now,
      );

      final copied = record.copyWith(updatedManually: false);

      expect(copied.updatedManually, false);
      expect(copied.updatedManuallyAt, now);
    });

    test('MedicineRecord backward compatibility with takenTime', () {
      final now = DateTime.now();
      final map = {
        'id': '1',
        'userId': 'user1',
        'medicineId': 'med1',
        'scheduledTime': Timestamp.fromDate(now),
        'takenTime': Timestamp.fromDate(now), // old field
        'isTaken': true,
        'isMissed': false,
        'updatedManually': false,
      };

      final record = MedicineRecord.fromMap(map);

      expect(record.takenAt, now);
      expect(record.isTaken, true);
    });
  });
}
