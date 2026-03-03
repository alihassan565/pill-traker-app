import '../models/user.dart';
import '../models/medicine.dart';

abstract class DataService {
  // User operations
  Future<void> createUser(User user);
  Future<User?> getUser(String uid);
  Future<void> updateUser(User user);

  // Medicine operations
  Future<String> addMedicine(Medicine medicine);
  Future<List<Medicine>> getMedicines(String userId);
  Future<void> updateMedicine(Medicine medicine);
  Future<void> deleteMedicine(String medicineId);

  // Medicine Record operations
  Future<String> addMedicineRecord(MedicineRecord record);
  Future<List<MedicineRecord>> getMedicineRecords(String userId, DateTime startDate, DateTime endDate);
  Future<void> updateMedicineRecord(MedicineRecord record);
  Future<List<MedicineRecord>> getTodaysRecords(String userId);
  Future<List<MedicineRecord>> getWeeklyRecords(String userId);
  Future<List<MedicineRecord>> getMonthlyRecords(String userId);
  Future<List<MedicineRecord>> getMedicineRecordsForMedicine(String medicineId, DateTime startDate, DateTime endDate);
  Future<List<MedicineRecord>> getFutureUntakenRecords(String userId);
}
