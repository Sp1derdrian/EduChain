typedef JsonMap = Map<String, dynamic>;

JsonMap asJsonMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return <String, dynamic>{};
}

List<JsonMap> asJsonList(dynamic value) {
  if (value is! List) return const [];
  return value.map(asJsonMap).toList(growable: false);
}

class UserProfile {
  const UserProfile({required this.raw});

  final JsonMap raw;

  int get id => (raw['id'] as num?)?.toInt() ?? 0;
  String get email => raw['email'] as String? ?? '';
  String get fullName =>
      '${raw['nombre'] ?? ''} ${raw['apellido'] ?? ''}'.trim();
  JsonMap? get student =>
      raw['estudiante'] == null ? null : asJsonMap(raw['estudiante']);
  JsonMap? get instructor =>
      raw['instructor'] == null ? null : asJsonMap(raw['instructor']);
  bool get isStudent => student != null;
  bool get isInstructor => instructor != null;
}

class CourseOffer {
  const CourseOffer({required this.raw});

  final JsonMap raw;

  int get id => (raw['id'] as num?)?.toInt() ?? 0;
  JsonMap get course => asJsonMap(raw['curso']);
  String get title => course['titulo'] as String? ?? 'Curso';
  String get description => course['descripcion_general'] as String? ?? '';
  String get level => course['nivel'] as String? ?? '';
  int get durationHours => (course['duracion_horas'] as num?)?.toInt() ?? 0;
  String get currency => raw['moneda_precio'] as String? ?? '';
  num get price {
    final value = raw['precio'];
    if (value is num) return value;
    return num.tryParse('$value') ?? 0;
  }

  String get institution =>
      asJsonMap(course['institucion'])['nombre'] as String? ?? '';
  List<JsonMap> get modules => asJsonList(course['modulos']);
  List<JsonMap> get agreements => asJsonList(course['acuerdosVinculados']);
}

class ActivityRecord {
  const ActivityRecord({required this.raw});

  final JsonMap raw;

  int get id => (raw['id'] as num?)?.toInt() ?? 0;
  String get title => raw['titulo'] as String? ?? '';
  String? get description => raw['descripcion'] as String?;
  String? get type => raw['tipo'] as String?;
  List<JsonMap> get resources => asJsonList(raw['recursos']);
}

class EnrollmentRecord {
  const EnrollmentRecord({required this.raw});

  final JsonMap raw;

  int get id => (raw['id'] as num?)?.toInt() ?? 0;
  int get progress => (raw['progreso_porcentaje'] as num?)?.toInt() ?? 0;
  int get offerId => (raw['oferta_curso_id'] as num?)?.toInt() ?? 0;
  String get state => raw['estado'] as String? ?? '';
  JsonMap get offer => asJsonMap(raw['oferta']);
  JsonMap get course => asJsonMap(offer['curso']);
  String get title => course['titulo'] as String? ?? 'Curso';
}

class CertificateRecord {
  const CertificateRecord({required this.raw});

  final JsonMap raw;

  int get id => (raw['id'] as num?)?.toInt() ?? 0;
  String get number => raw['numero_certificado'] as String? ?? '';
  String get hash => raw['hash_sha256'] as String? ?? '';
  String get transactionId => raw['blockchain_tx_id'] as String? ?? '';
  String get network => raw['blockchain_red'] as String? ?? '';
  String get qrData => raw['qr_code_data'] as String? ?? '';
  JsonMap get enrollment => asJsonMap(raw['inscripcion']);
  JsonMap get student => asJsonMap(enrollment['estudiante']);
  JsonMap get user => asJsonMap(student['usuario']);
  JsonMap get offer => asJsonMap(enrollment['oferta']);
  JsonMap get course => asJsonMap(offer['curso']);
  JsonMap get institution => asJsonMap(course['institucion']);
}
