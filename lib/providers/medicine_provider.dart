import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import '../models/medicine.dart';
import '../config/backend_config.dart';
import '../services/data_service.dart';
import '../services/notification_service.dart';
import '../services/record_generator_service.dart';

class MedicineProvider with ChangeNotifier {
  final Logger _logger = Logger('MedicineProvider');
  final DataService _dataService = BackendConfig.dataService;
  final NotificationService _notificationService = NotificationService();
  final RecordGeneratorService _recordGeneratorService = RecordGeneratorService();

  List<Medicine> _medicines = [];
  List<MedicineRecord> _todaysRecords = [];
  bool _isLoading = false;

  List<Medicine> get medicines => _medicines;
  List<MedicineRecord> get todaysRecords => _todaysRecords;
  bool get isLoading => _isLoading;

  Future<void> loadMedicines(String userId, {String? soundUri}) async {

    _isLoading = true;
    // Removed notifyListeners() here to avoid 'setState() during build' error if called from initState


    try {
      // 1. Initial Quick Fetch (Critical Path)
      _medicines = await _dataService.getMedicines(userId);
      await loadTodaysRecords(userId);
      
      // 2. Unblock UI immediately
      _isLoading = false;
      notifyListeners();

      // 3. Background Tasks (Non-blocking)
      _runBackgroundMaintenance(userId, soundUri: soundUri);

      
    } catch (e) {
      _logger.severe('Error loading medicines: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _runBackgroundMaintenance(String userId, {String? soundUri}) async {
    try {
      _logger.info('Starting background maintenance tasks...');
      
      // Generate records for next 7 days for all medicines
      await _recordGeneratorService.generateRecordsForAllMedicines(_medicines, 7);
      
      // Auto-mark missed doses
      await _recordGeneratorService.markMissedDoses(userId);
      
      // Reload today's records silently if background tasks might have added something
      await loadTodaysRecords(userId);
      
      await _scheduleNotifications();
      await scheduleAlarmsForTodaysRecords(userId, soundUri: soundUri);

      
      _logger.info('Background maintenance tasks completed.');
    } catch (e) {
      _logger.warning('Error in background maintenance: $e');
    }
  }


  Future<void> loadTodaysRecords(String userId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    _todaysRecords = await _dataService.getMedicineRecords(
      userId,
      startOfDay,
      endOfDay,
    );
    notifyListeners();
  }

  Future<void> addMedicine(Medicine medicine, {String? soundUri}) async {
    try {
      _isLoading = true;
      notifyListeners();

      debugPrint('Before Firestore save');
      final id = await _dataService.addMedicine(medicine);
      debugPrint('After Firestore save. ID: $id');
      
      final newMedicine = medicine.copyWith(id: id);
      _medicines.add(newMedicine);
      
      // Generate records for next 7 days for this medicine
      await _recordGeneratorService.generateRecordsForMedicine(newMedicine, 7);
      
      debugPrint('Before scheduling notifications');
      // Schedule notifications asynchronously to avoid blocking UI
      _scheduleNotifications();
      await scheduleAlarmsForTodaysRecords(medicine.userId, soundUri: soundUri);
      debugPrint('After scheduling notifications');

      notifyListeners();
    } catch (e, s) {
      debugPrint('Create medicine error: $e');
      debugPrintStack(stackTrace: s);
      rethrow;
    } finally {
      if (_isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> updateMedicine(Medicine medicine, {String? soundUri}) async {
    // Increment version to ensure history integrity
    final versionedMedicine = medicine.copyWith(version: medicine.version + 1);
    
    await _dataService.updateMedicine(versionedMedicine);
    final index = _medicines.indexWhere((m) => m.id == versionedMedicine.id);
    if (index != -1) {
      _medicines[index] = versionedMedicine;
    }
    
    // Regenerate records for next 7 days since schedule may have changed
    await _recordGeneratorService.generateRecordsForMedicine(versionedMedicine, 7);
    
    // Schedule notifications asynchronously to avoid blocking UI
    _scheduleNotifications();
    scheduleAlarmsForTodaysRecords(versionedMedicine.userId, soundUri: soundUri);
    notifyListeners();
  }

  Future<void> updateMedicineInventory(String medicineId, int newInventory) async {
    final index = _medicines.indexWhere((m) => m.id == medicineId);
    if (index != -1) {
      final medicine = _medicines[index];
      final updatedMedicine = medicine.copyWith(currentInventory: newInventory);
      
      // Update only inventory, no version increment, no record regeneration
      await _dataService.updateMedicine(updatedMedicine);
      _medicines[index] = updatedMedicine;
      notifyListeners();
    }
  }

  Future<void> deleteMedicine(String medicineId) async {
    try {
      _logger.info('Deleting medicine: $medicineId');
      await _dataService.deleteMedicine(medicineId);
      _logger.info('Medicine deleted from database. Updating local lists.');
      _medicines.removeWhere((m) => m.id == medicineId);
      _todaysRecords.removeWhere((r) => r.medicineId == medicineId);
      _logger.info('Local lists updated. Rescheduling notifications.');
      await _scheduleNotifications();
      _logger.info('Notifications rescheduled. Notifying listeners.');
      notifyListeners();
      _logger.info('Deletion complete.');
    } catch (e, stack) {
      _logger.severe('Error deleting medicine: $e', e, stack);
      rethrow;
    }
  }



  Future<void> markRecordTaken(String recordId) async {
    final record = _todaysRecords.firstWhere((r) => r.id == recordId, orElse: () => throw Exception('Record not found'));
    if (record.isTaken) return; // Prevent double decrement
    
    final now = DateTime.now();
    final updatedRecord = record.copyWith(isTaken: true, takenAt: now, updatedManually: true, updatedManuallyAt: now);
    await _dataService.updateMedicineRecord(updatedRecord);
    final index = _todaysRecords.indexWhere((r) => r.id == recordId);
    if (index != -1) {
      _todaysRecords[index] = updatedRecord;
    }

    // Decrement inventory
    await _decrementInventory(record.medicineId);

    notifyListeners();
  }

  Future<void> markRecordMissed(String recordId) async {
    final record = _todaysRecords.firstWhere((r) => r.id == recordId);
    final updatedRecord = record.copyWith(isMissed: true);
    await _dataService.updateMedicineRecord(updatedRecord);
    final index = _todaysRecords.indexWhere((r) => r.id == recordId);
    if (index != -1) {
      _todaysRecords[index] = updatedRecord;
    }
    notifyListeners();
  }

  Future<void> updateRecordStatus(MedicineRecord record, {required bool isTaken}) async {
    final now = DateTime.now();
    final updatedRecord = record.copyWith(
      isTaken: isTaken,
      isMissed: isTaken ? false : (record.scheduledTime.isBefore(now) ? true : record.isMissed),
      takenAt: isTaken ? now : null,
      updatedManually: true,
      updatedManuallyAt: now,
    );
    await _dataService.updateMedicineRecord(updatedRecord);
    final index = _todaysRecords.indexWhere((r) => r.id == record.id);
    if (index != -1) {
      _todaysRecords[index] = updatedRecord;
    }
    notifyListeners();
  }

  Future<List<MedicineRecord>> getWeeklyRecords(String userId) async {
    return await _dataService.getWeeklyRecords(userId);
  }

  Future<List<MedicineRecord>> getMonthlyRecords(String userId) async {
    return await _dataService.getMonthlyRecords(userId);
  }

  Future<List<MedicineRecord>> getMedicineRecordsForMedicine(String medicineId, DateTime startDate, DateTime endDate) async {
    return await _dataService.getMedicineRecordsForMedicine(medicineId, startDate, endDate);
  }

  Future<void> _scheduleNotifications() async {
    await _notificationService.cancelAllNotifications();
    for (final medicine in _medicines) {
      for (final time in medicine.times) {
        await _notificationService.scheduleNotification(
          medicine.id!,
          medicine.name,
          'Time to take ${medicine.name}',
          time,
          medicine.daysOfWeek,
        );
      }
    }
  }

  Future<void> scheduleAlarmsForTodaysRecords(String userId, {String? soundUri}) async {

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final todaysRecords = await _dataService.getMedicineRecords(
      userId,
      today,
      tomorrow,
    );

    for (final record in todaysRecords) {
      if (!record.isTaken && !record.isMissed && record.scheduledTime.isAfter(now)) {
        final medicineIndex = _medicines.indexWhere((m) => m.id == record.medicineId);
        if (medicineIndex == -1) continue;
        
        final medicine = _medicines[medicineIndex];
        
        // Use the custom alarm tone if available from the user model
        // Note: In a real app, you might want to inject AuthProvider or use a listener
        // For this task, we'll assume we can pass the soundUri if we had a ref, 
        // but for simplicity in this method, let's look at how to get it.
        // I'll update this method to accept an optional soundUri.
        
        await _notificationService.scheduleAlarm(
          record.medicineId,
          record.id!,
          medicine.name,
          'Time to take ${medicine.name} (${medicine.dosage})',
          record.scheduledTime,
          soundUri: soundUri,
        );



        // Schedule pre-reminder if configured
        if (medicine.preReminderMinutes != null && medicine.preReminderMinutes! > 0) {
          final reminderTime = record.scheduledTime.subtract(Duration(minutes: medicine.preReminderMinutes!));
          if (reminderTime.isAfter(now)) {
             await _notificationService.schedulePreReminder(
              record.medicineId,
              record.id!,
              'Upcoming Medicine',
              'Take ${medicine.name} in ${medicine.preReminderMinutes} minutes',
              reminderTime,
            );
          }
        }
      }
    }
  }

  Future<void> markDoseAsTakenFromAlarm(String recordId) async {
    final record = _todaysRecords.firstWhere((r) => r.id == recordId, orElse: () => throw Exception('Record not found'));
    if (record.isTaken) return; // Prevent double decrement

    final now = DateTime.now();
    final updatedRecord = record.copyWith(
      isTaken: true,
      takenAt: now,
      isMissed: false,
    );
    await _dataService.updateMedicineRecord(updatedRecord);
    final index = _todaysRecords.indexWhere((r) => r.id == recordId);
    if (index != -1) {
      _todaysRecords[index] = updatedRecord;
    }

    // Cancel any pending alarms for this record
    final initialAlarmId = _notificationService.generateAlarmId(record.medicineId, recordId, 'initial');
    final repeatAlarmId = _notificationService.generateAlarmId(record.medicineId, recordId, 'repeat');
    await _notificationService.cancelNotification(initialAlarmId.toString());
    await _notificationService.cancelNotification(repeatAlarmId.toString());

    // Decrement inventory
    await _decrementInventory(record.medicineId);

    notifyListeners();
  }

  Future<void> markDoseAsMissedFromAlarm(String recordId) async {
    final record = _todaysRecords.firstWhere((r) => r.id == recordId);
    final updatedRecord = record.copyWith(
      isMissed: true,
      isTaken: false,
    );
    await _dataService.updateMedicineRecord(updatedRecord);
    final index = _todaysRecords.indexWhere((r) => r.id == recordId);
    if (index != -1) {
      _todaysRecords[index] = updatedRecord;
    }

    // Cancel any pending alarms for this record
    final initialAlarmId = _notificationService.generateAlarmId(record.medicineId, recordId, 'initial');
    final repeatAlarmId = _notificationService.generateAlarmId(record.medicineId, recordId, 'repeat');
    await _notificationService.cancelNotification(initialAlarmId.toString());
    await _notificationService.cancelNotification(repeatAlarmId.toString());

    notifyListeners();
  }

  Future<List<MedicineRecord>> getRecordsByDateRange(String userId, DateTime start, DateTime end) async {
    return await _dataService.getMedicineRecords(userId, start, end);
  }

  Future<void> testTriggerAlarm({String? soundUri}) async {
    await _notificationService.scheduleAlarm(
      'test_med_id',
      'test_record_id',
      'Test Alarm',
      'This is a test alarm to verify sound',
      DateTime.now().add(const Duration(seconds: 10)),
      soundUri: soundUri,
    );
  }

  Future<void> _decrementInventory(String medicineId) async {
    final index = _medicines.indexWhere((m) => m.id == medicineId);
    if (index != -1) {
      final medicine = _medicines[index];
      final currentInventory = medicine.currentInventory ?? 0;
      
      // Validate inventory before decrementing
      if (currentInventory <= 0) {
        throw Exception('Cannot mark as taken: ${medicine.name} inventory is empty. Please refill.');
      }
      
      // Safe decrement with clamping
      final newInventory = (currentInventory - 1).clamp(0, currentInventory);
      final updatedMedicine = medicine.copyWith(currentInventory: newInventory);
      
      // Update ONLY in DB and local list, DO NOT regenerate records or increment version
      await _dataService.updateMedicine(updatedMedicine);
      _medicines[index] = updatedMedicine;
      
      // Check for low stock
      if (newInventory <= medicine.refillThreshold) {
         _logger.info('Low stock warning for ${medicine.name}: $newInventory remaining');
         // In a real app, trigger a local notification or UI badge here
         // For now we just log it, or we could add a 'lowStock' flag to the state if we had one
      }
    }
  }

}
