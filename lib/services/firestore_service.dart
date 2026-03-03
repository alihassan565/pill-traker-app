import 'package:cloud_firestore/cloud_firestore.dart';
import 'data_service.dart';
import '../models/user.dart';
import '../models/medicine.dart';

class FirestoreService implements DataService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // User operations
  @override
  Future<void> createUser(User user) async {
    await _firestore.collection('users').doc(user.uid).set(user.toMap());
  }

  @override
  Future<User?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return User.fromMap(doc.data()!);
    }
    return null;
  }

  @override
  Future<void> updateUser(User user) async {
    await _firestore.collection('users').doc(user.uid).update(user.toMap());
  }

  // Medicine operations
  @override
  Future<String> addMedicine(Medicine medicine) async {
    final docRef = await _firestore.collection('medicines').add(medicine.toMap());
    return docRef.id;
  }

  @override
  Future<List<Medicine>> getMedicines(String userId) async {
    final querySnapshot = await _firestore
        .collection('medicines')
        .where('userId', isEqualTo: userId)
        .get();
    return querySnapshot.docs.map((doc) => Medicine.fromMap({...doc.data(), 'id': doc.id})).toList();
  }

  @override
  Future<void> updateMedicine(Medicine medicine) async {
    await _firestore.collection('medicines').doc(medicine.id).update(medicine.toMap());
  }

  @override
  Future<void> deleteMedicine(String medicineId) async {
    // Step 1: Query all records associated with this medicine
    final recordsQuery = await _firestore
        .collection('medicine_records')
        .where('medicineId', isEqualTo: medicineId)
        .get();
    
    // Step 2: Batch delete records (Firestore limit: 500 operations per batch)
    if (recordsQuery.docs.isNotEmpty) {
      WriteBatch batch = _firestore.batch();
      int count = 0;
      
      for (final doc in recordsQuery.docs) {
        batch.delete(doc.reference);
        count++;
        
        // Commit batch when reaching limit and create new batch
        if (count == 450) {  // Use 450 to stay safely under 500 limit
          await batch.commit();
          batch = _firestore.batch();
          count = 0;
        }
      }
      
      // Commit remaining operations
      if (count > 0) {
        await batch.commit();
      }
    }
    
    // Step 3: Delete the medicine document itself
    await _firestore.collection('medicines').doc(medicineId).delete();
  }

  // Medicine Record operations
  @override
  Future<String> addMedicineRecord(MedicineRecord record) async {
    final docRef = await _firestore.collection('medicine_records').add(record.toMap());
    return docRef.id;
  }

  @override
  Future<List<MedicineRecord>> getMedicineRecords(String userId, DateTime startDate, DateTime endDate) async {
    // Uses composite index: userId + scheduledTime
    final querySnapshot = await _firestore
        .collection('medicine_records')
        .where('userId', isEqualTo: userId)
        .where('scheduledTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('scheduledTime', isLessThan: Timestamp.fromDate(endDate))
        .orderBy('scheduledTime')
        .get();
    
    return querySnapshot.docs.map((doc) => MedicineRecord.fromMap({...doc.data(), 'id': doc.id})).toList();
  }

  @override
  Future<void> updateMedicineRecord(MedicineRecord record) async {
    await _firestore.collection('medicine_records').doc(record.id).update(record.toMap());
  }

  @override
  Future<List<MedicineRecord>> getTodaysRecords(String userId) async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return getMedicineRecords(userId, startOfDay, endOfDay);
  }

  @override
  Future<List<MedicineRecord>> getWeeklyRecords(String userId) async {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final startOfDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
    final endOfWeek = startOfDay.add(const Duration(days: 7));
    return getMedicineRecords(userId, startOfDay, endOfWeek);
  }

  @override
  Future<List<MedicineRecord>> getMonthlyRecords(String userId) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 1);
    return getMedicineRecords(userId, startOfMonth, endOfMonth);
  }

  @override
  Future<List<MedicineRecord>> getMedicineRecordsForMedicine(String medicineId, DateTime startDate, DateTime endDate) async {
    final querySnapshot = await _firestore
        .collection('medicine_records')
        .where('medicineId', isEqualTo: medicineId)
        .where('scheduledTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .where('scheduledTime', isLessThan: Timestamp.fromDate(endDate))
        .orderBy('scheduledTime') // Changed to ASC to match existing index
        .get();

    return querySnapshot.docs.map((doc) => MedicineRecord.fromMap(doc.data())).toList();
  }

  @override
  Future<List<MedicineRecord>> getFutureUntakenRecords(String userId) async {
    final now = DateTime.now();
    final querySnapshot = await _firestore
        .collection('medicine_records')
        .where('userId', isEqualTo: userId)
        .where('scheduledTime', isGreaterThan: Timestamp.fromDate(now))
        .get();

    // Filter isTaken in memory to avoid needing a new composite index (userId + scheduledTime + isTaken)
    final records = querySnapshot.docs.map((doc) => MedicineRecord.fromMap({...doc.data(), 'id': doc.id})).toList();
    return records.where((r) => !r.isTaken).toList();
  }
}
