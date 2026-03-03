import '../models/medicine.dart';
import '../config/backend_config.dart';
import '../services/data_service.dart';

/// Service to automatically generate MedicineRecord entries based on medicine schedules
class RecordGeneratorService {
  final DataService _dataService = BackendConfig.dataService;

  /// Generate MedicineRecord entries for a medicine for the next N days
  Future<void> generateRecordsForMedicine(Medicine medicine, int daysAhead) async {
    final now = DateTime.now();
    final endDate = now.add(Duration(days: daysAhead));
    
    // BATCH FETCH: Get all existing records for this medicine in the target range at once
    final existingRecordsInRange = await _dataService.getMedicineRecordsForMedicine(
      medicine.id!,
      now.subtract(const Duration(minutes: 5)),
      endDate.add(const Duration(days: 1)),
    );

    final recordsToCreate = <MedicineRecord>[];

    for (int dayOffset = 0; dayOffset < daysAhead; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final dayOfWeek = targetDate.weekday; // 1 = Monday, 7 = Sunday

      // Check if medicine is scheduled for this day of week
      if (medicine.daysOfWeek.contains(dayOfWeek)) {
        // Create a record for each scheduled time on this day
        for (final scheduledTime in medicine.times) {
          final recordDateTime = DateTime(
            targetDate.year,
            targetDate.month,
            targetDate.day,
            scheduledTime.hour,
            scheduledTime.minute,
          );

          // Only create if in the future (or today but not past)
          if (recordDateTime.isAfter(now.subtract(const Duration(minutes: 5)))) {
            // Check if record already exists using the buffered list
            final alreadyExists = existingRecordsInRange.any((r) =>
                r.scheduledTime.year == recordDateTime.year &&
                r.scheduledTime.month == recordDateTime.month &&
                r.scheduledTime.day == recordDateTime.day &&
                r.scheduledTime.hour == recordDateTime.hour &&
                r.scheduledTime.minute == recordDateTime.minute);

            if (!alreadyExists) {
              final record = MedicineRecord(
                userId: medicine.userId,
                medicineId: medicine.id!,
                scheduledTime: recordDateTime,
                isTaken: false,
                isMissed: false,
                medicineName: medicine.name,
                medicineDosage: medicine.dosage,
                medicineVersion: medicine.version,
              );
              recordsToCreate.add(record);
            }
          }
        }
      }
    }

    // Batch create all records
    for (final record in recordsToCreate) {
      await _dataService.addMedicineRecord(record);
    }
  }


  /// Generate records for all medicines for the next N days
  Future<void> generateRecordsForAllMedicines(
    List<Medicine> medicines,
    int daysAhead,
  ) async {
    for (final medicine in medicines) {
      if (medicine.id != null) {
        await generateRecordsForMedicine(medicine, daysAhead);
      }
    }
  }

  /// Auto-mark missed doses (doses scheduled in the past that weren't taken)
  Future<void> markMissedDoses(String userId) async {
    final now = DateTime.now();
    final startOfYesterday = DateTime(now.year, now.month, now.day - 1);

    final recentRecords = await _dataService.getMedicineRecords(
      userId,
      startOfYesterday,
      now,
    );

    for (final record in recentRecords) {
      // If scheduled time has passed and not taken and not already marked missed
      if (record.scheduledTime.isBefore(now) &&
          !record.isTaken &&
          !record.isMissed) {
        final updatedRecord = record.copyWith(isMissed: true);
        await _dataService.updateMedicineRecord(updatedRecord);
      }
    }
  }
}
