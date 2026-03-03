import 'package:cloud_firestore/cloud_firestore.dart';

class Medicine {
  final String? id;
  final String userId;
  final String name;
  final String dosage;
  final List<DateTime> times;
  final List<int> daysOfWeek; // 1 = Monday, 7 = Sunday
  final bool isSerious;
  final String? instructions;
  final int? preReminderMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int version;
  final int currentInventory;
  final int refillThreshold;

  Medicine({
    this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.times,
    required this.daysOfWeek,
    this.isSerious = false,
    this.instructions,
    this.preReminderMinutes,

    DateTime? createdAt,
    DateTime? updatedAt,
    this.version = 1,
    this.currentInventory = 0,
    this.refillThreshold = 5,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'dosage': dosage,
      'times': times.map((time) => Timestamp.fromDate(time)).toList(),
      'daysOfWeek': daysOfWeek,
      'isSerious': isSerious,
      'instructions': instructions,
      'preReminderMinutes': preReminderMinutes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'version': version,
      'currentInventory': currentInventory,
      'refillThreshold': refillThreshold,
    };
  }

  static DateTime _parseDate(dynamic date) {
    if (date is Timestamp) return date.toDate();
    if (date is String) return DateTime.parse(date);
    return DateTime.now();
  }

  factory Medicine.fromMap(Map<String, dynamic> map) {
    return Medicine(
      id: map['id'],
      userId: map['userId'],
      name: map['name'],
      dosage: map['dosage'],
      times: (map['times'] as List<dynamic>).map((time) => _parseDate(time)).toList(),
      daysOfWeek: List<int>.from(map['daysOfWeek']),
      isSerious: map['isSerious'] ?? false,
      instructions: map['instructions'],
      preReminderMinutes: map['preReminderMinutes'],
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      version: map['version'] ?? 1,
      currentInventory: map['currentInventory'] ?? 0,
      refillThreshold: map['refillThreshold'] ?? 5,
    );
  }

  Medicine copyWith({
    String? id,
    String? userId,
    String? name,
    String? dosage,
    List<DateTime>? times,
    List<int>? daysOfWeek,
    bool? isSerious,
    String? instructions,
    int? preReminderMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? version,
    int? currentInventory,
    int? refillThreshold,
  }) {
    return Medicine(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      times: times ?? this.times,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      isSerious: isSerious ?? this.isSerious,
      instructions: instructions ?? this.instructions,
      preReminderMinutes: preReminderMinutes ?? this.preReminderMinutes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      version: version ?? this.version,
      currentInventory: currentInventory ?? this.currentInventory,
      refillThreshold: refillThreshold ?? this.refillThreshold,
    );
  }
}

class MedicineRecord {
  final String? id;
  final String userId;
  final String medicineId;
  final DateTime scheduledTime;
  final DateTime? takenAt;
  final bool isTaken;
  final bool isMissed;
  final bool updatedManually;
  final DateTime? updatedManuallyAt;
  final String? medicineName; // Snapshot
  final String? medicineDosage; // Snapshot
  final int? medicineVersion; // Version tracking
  final DateTime? lastNotificationSentAt;

  MedicineRecord({
    this.id,
    required this.userId,
    required this.medicineId,
    required this.scheduledTime,
    this.takenAt,
    this.isTaken = false,
    this.isMissed = false,
    this.updatedManually = false,
    this.updatedManuallyAt,
    this.medicineName,
    this.medicineDosage,
    this.medicineVersion,
    this.lastNotificationSentAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'medicineId': medicineId,
      'scheduledTime': Timestamp.fromDate(scheduledTime),
      'takenAt': takenAt != null ? Timestamp.fromDate(takenAt!) : null,
      'isTaken': isTaken,
      'isMissed': isMissed,
      'updatedManually': updatedManually,
      'updatedManuallyAt': updatedManuallyAt != null ? Timestamp.fromDate(updatedManuallyAt!) : null,
      'medicineName': medicineName,
      'medicineDosage': medicineDosage,
      'medicineVersion': medicineVersion,
      'lastNotificationSentAt': lastNotificationSentAt != null ? Timestamp.fromDate(lastNotificationSentAt!) : null,
    };
  }

  factory MedicineRecord.fromMap(Map<String, dynamic> map) {
    return MedicineRecord(
      id: map['id'],
      userId: map['userId'],
      medicineId: map['medicineId'],
      scheduledTime: Medicine._parseDate(map['scheduledTime']),
      takenAt: map['takenAt'] != null ? Medicine._parseDate(map['takenAt']) : (map['takenTime'] != null ? Medicine._parseDate(map['takenTime']) : null),
      isTaken: map['isTaken'] ?? false,
      isMissed: map['isMissed'] ?? false,
      updatedManually: map['updatedManually'] ?? false,
      updatedManuallyAt: map['updatedManuallyAt'] != null ? Medicine._parseDate(map['updatedManuallyAt']) : null,
      medicineName: map['medicineName'],
      medicineDosage: map['medicineDosage'],
      medicineVersion: map['medicineVersion'],
      lastNotificationSentAt: map['lastNotificationSentAt'] != null ? Medicine._parseDate(map['lastNotificationSentAt']) : null,
    );
  }

  MedicineRecord copyWith({
    String? id,
    String? userId,
    String? medicineId,
    DateTime? scheduledTime,
    DateTime? takenAt,
    bool? isTaken,
    bool? isMissed,
    bool? updatedManually,
    DateTime? updatedManuallyAt,
    String? medicineName,
    String? medicineDosage,
    int? medicineVersion,
    DateTime? lastNotificationSentAt,
  }) {
    return MedicineRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      medicineId: medicineId ?? this.medicineId,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      takenAt: takenAt ?? this.takenAt,
      isTaken: isTaken ?? this.isTaken,
      isMissed: isMissed ?? this.isMissed,
      updatedManually: updatedManually ?? this.updatedManually,
      updatedManuallyAt: updatedManuallyAt ?? this.updatedManuallyAt,
      medicineName: medicineName ?? this.medicineName,
      medicineDosage: medicineDosage ?? this.medicineDosage,
      medicineVersion: medicineVersion ?? this.medicineVersion,
      lastNotificationSentAt: lastNotificationSentAt ?? this.lastNotificationSentAt,
    );
  }
}
