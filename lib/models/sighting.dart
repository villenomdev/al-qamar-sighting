// Modelo de um registro de visualização da Lua.

import 'dart:convert';

/// Um registro feito pelo usuário para um dia: se a Lua foi vista ou não,
/// o caminho local da foto (se houver) e a posição do registro.
class Sighting {
  /// Data do registro (só dia/mês/ano importam; hora zerada).
  final DateTime date;

  /// true = Lua visualizada; false = Lua não visualizada.
  final bool seen;

  /// Caminho local da foto da Lua, ou null quando não há foto.
  final String? photoPath;

  /// Latitude do local do registro (opcional).
  final double? latitude;

  /// Longitude do local do registro (opcional).
  final double? longitude;

  const Sighting({
    required this.date,
    required this.seen,
    this.photoPath,
    this.latitude,
    this.longitude,
  });

  /// Chave do dia no formato yyyy-MM-dd (usada como chave no armazenamento).
  String get dayKey => '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'seen': seen,
        'photoPath': photoPath,
        'latitude': latitude,
        'longitude': longitude,
      };

  factory Sighting.fromJson(Map<String, dynamic> json) => Sighting(
        date: DateTime.parse(json['date'] as String),
        seen: json['seen'] as bool,
        photoPath: json['photoPath'] as String?,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );

  static String encodeList(List<Sighting> list) =>
      jsonEncode(list.map((s) => s.toJson()).toList());

  static List<Sighting> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Sighting.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Sighting copyWith({
    DateTime? date,
    bool? seen,
    String? photoPath,
    double? latitude,
    double? longitude,
  }) =>
      Sighting(
        date: date ?? this.date,
        seen: seen ?? this.seen,
        photoPath: photoPath ?? this.photoPath,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
      );
}
