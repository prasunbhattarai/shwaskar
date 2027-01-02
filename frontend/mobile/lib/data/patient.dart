enum Sex { female, male, other }

class Patient {
  const Patient({
    required this.id,
    required this.fullName,
    required this.dateOfBirth,
    required this.dobApproximate,
    required this.sex,
    required this.village,
    required this.createdAt,
    this.phone,
    this.heightCm,
    this.version = 0,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    final born = DateTime.parse(json['dateOfBirth'] as String);
    return Patient(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      dateOfBirth: DateTime(born.year, born.month, born.day),
      dobApproximate: json['dobApproximate'] as bool? ?? false,
      sex: Sex.values.byName(json['sex'] as String),
      village: json['village'] as String,
      phone: json['phone'] as String?,
      heightCm: (json['heightCm'] as num?)?.toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      version: (json['version'] as num).toInt(),
    );
  }

  final String id;
  final String fullName;
  final DateTime dateOfBirth;
  final bool dobApproximate;
  final Sex sex;
  final String village;
  final String? phone;
  final int? heightCm;
  final DateTime createdAt;
  final int version;

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'dateOfBirth': DateTime.utc(
      dateOfBirth.year,
      dateOfBirth.month,
      dateOfBirth.day,
    ).toIso8601String(),
    'dobApproximate': dobApproximate,
    'sex': sex.name,
    'village': village,
    'phone': phone,
    'heightCm': heightCm,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'baseVersion': version,
  };
}
