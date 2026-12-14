import 'package:admissions/domain/models/programs.dart';

class User {
  User({
    this.id = '',
    this.name = '',
    this.email = '',
    this.password = '',
    this.educations = '',
    this.experiences = '',
    this.phoneNumber = '',
    this.dateOfBirth,
    this.highSchool = '',
    this.gpa = 0.0,
    List<String>? programIds,
  }) : programIds = programIds ?? <String>[];

  String id;
  String name;
  String email;
  String password;
  String educations;
  String experiences;
  String phoneNumber;
  DateTime? dateOfBirth;
  String highSchool;
  double gpa;

  /// Ids of the programs this applicant applied to, stored as a plain list
  /// because shared_database keeps one JSON document per record.
  final List<String> programIds;

  void apply(Program program) {
    if (!programIds.contains(program.id)) programIds.add(program.id);
  }

  void cancel(Program program) {
    programIds.remove(program.id);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'password': password,
    'educations': educations,
    'experiences': experiences,
    'phoneNumber': phoneNumber,
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'highSchool': highSchool,
    'gpa': gpa,
    'programIds': programIds,
  };

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    password: json['password'] as String? ?? '',
    educations: json['educations'] as String? ?? '',
    experiences: json['experiences'] as String? ?? '',
    phoneNumber: json['phoneNumber'] as String? ?? '',
    dateOfBirth: json['dateOfBirth'] == null
        ? null
        : DateTime.tryParse(json['dateOfBirth'] as String),
    highSchool: json['highSchool'] as String? ?? '',
    gpa: (json['gpa'] as num?)?.toDouble() ?? 0.0,
    programIds: [
      for (final id in json['programIds'] as List? ?? const []) '$id',
    ],
  );
}
