class User {
  final String uid;
  final String email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final DateTime? dateOfBirth;
  final String? medicalConditions;
  final String? alarmToneUri;
  final bool isVoiceEnabled;

  User({
    required this.uid,
    required this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.dateOfBirth,
    this.medicalConditions,
    this.alarmToneUri,
    this.isVoiceEnabled = false,
  });


  String? get name => firstName != null && lastName != null ? '$firstName $lastName' : null;

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'dateOfBirth': dateOfBirth?.toIso8601String(),
      'medicalConditions': medicalConditions,
      'alarmToneUri': alarmToneUri,
      'isVoiceEnabled': isVoiceEnabled,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      uid: map['uid'],
      email: map['email'],
      firstName: map['firstName'],
      lastName: map['lastName'],
      phone: map['phone'],
      dateOfBirth: map['dateOfBirth'] != null ? DateTime.parse(map['dateOfBirth']) : null,
      medicalConditions: map['medicalConditions'],
      alarmToneUri: map['alarmToneUri'],
      isVoiceEnabled: map['isVoiceEnabled'] ?? false,
    );
  }

}
