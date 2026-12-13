// Backup das configurações da interface e das fotos do calendário.
//
// O backup é um arquivo JSON com versão, para que uma mudança futura
// de formato seja detectada na importação em vez de restaurar dados
// errados em silêncio:
//
//   {
//     "version": 2,
//     "app": "al-qamar-sighting",
//     "settings": {
//       "languageCode": "pt",
//       "interfaceStyle": "dark",
//       "fontSize": 14,
//       "hijriOffsetDays": 0,
//       "location": {
//         "countryCode": "BR", "countryName": "Brazil",
//         "cityName": "Recife", "latitude": -8.05,
//         "longitude": -34.90, "isCustom": false
//       }
//     },
//     "reminders": {
//       "phaseAlerts": ["crescentSighting", "fullMoon"],
//       "customReminders": [
//         {"id": "...", "dateTime": "2026-12-12T18:00:00.000",
//          "text": "Observar o hilal"}
//       ]
//     },
//     "sightings": [
//       {
//         "date": "2026-12-09T00:00:00.000",
//         "seen": true,
//         "latitude": null, "longitude": null,
//         "photo": "<base64 da foto>", "photoExt": "jpg"
//       }
//     ]
//   }
//
// Cada foto do calendário vai embutida em base64 no registro do seu
// próprio dia (campo "date"), então ao importar o backup cada imagem
// volta atrelada ao seu bloco/data no calendário. A foto é salva num
// arquivo novo dentro do app, com o nome da data (yyyy-MM-dd), e o
// registro aponta para esse caminho novo — o backup nunca depende dos
// caminhos antigos do aparelho de origem.

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../l10n/strings.dart';
import '../models/location.dart';
import 'hijri_calendar.dart';
import '../models/reminder.dart';
import '../models/sighting.dart';
import '../theme/app_theme.dart';

/// Versão atual do formato do backup. Arquivos com versão maior que
/// esta são recusados na importação. A versão 2 acrescentou os
/// lembretes (alertas de fases + lembretes do usuário); backups da
/// versão 1 continuam aceitos, sem lembretes.
const int kBackupFormatVersion = 2;

/// Nome sugerido do arquivo de backup na exportação.
const String kBackupFileName = 'al-qamar-backup.json';

/// Configurações da interface guardadas no backup.
class BackupSettings {
  final String languageCode;
  final String interfaceStyle;
  final double fontSize;
  final AppLocation location;

  /// Ajuste "Cálculo da Hégira" (-2..2 dias, padrão 0; Allyson,
  /// 2026-12-13). Backups antigos sem o campo importam como 0.
  final int hijriOffsetDays;

  const BackupSettings({
    required this.languageCode,
    required this.interfaceStyle,
    required this.fontSize,
    required this.location,
    this.hijriOffsetDays = kHijriOffsetDefault,
  });

  Map<String, dynamic> toJson() => {
        'languageCode': languageCode,
        'interfaceStyle': interfaceStyle,
        'fontSize': fontSize,
        'hijriOffsetDays': clampHijriOffset(hijriOffsetDays),
        'location': location.isUnknown
            ? null
            : {
                'countryCode': location.countryCode,
                'countryName': location.countryName,
                'cityName': location.cityName,
                'latitude': location.latitude,
                'longitude': location.longitude,
                'isCustom': location.isCustom,
                if (location.utcOffsetHours != null)
                  'utcOffsetHours': location.utcOffsetHours,
              },
      };

  /// Lê as configurações de um JSON, caindo para os padrões do app
  /// em qualquer valor ausente ou inválido (idioma desconhecido,
  /// tema desconhecido, fonte fora do limite, coordenadas inválidas).
  factory BackupSettings.fromJson(Map<String, dynamic> json) {
    final language = json['languageCode'] as String?;
    final languageCode =
        (language != null && supportedLanguageCodes.contains(language))
            ? language
            : 'pt';
    final style = json['interfaceStyle'] as String?;
    final interfaceStyle = (style != null && allInterfaceThemes.contains(style))
        ? style
        : themeDefault;
    final fontSize = clampFontSize(
      (json['fontSize'] as num?)?.toDouble() ?? kFontSizeDefault,
    );
    // Backup antigo sem o ajuste da Hégira: padrão 0; valor fora
    // do intervalo da barra é limitado a -2..2.
    final hijriOffsetDays = clampHijriOffset(
      (json['hijriOffsetDays'] as num?)?.round() ?? kHijriOffsetDefault,
    );

    AppLocation location = AppLocation.unknown;
    final rawLocation = json['location'];
    if (rawLocation is Map<String, dynamic>) {
      final lat = (rawLocation['latitude'] as num?)?.toDouble();
      final lon = (rawLocation['longitude'] as num?)?.toDouble();
      final cityName = rawLocation['cityName'] as String?;
      if (lat != null &&
          lon != null &&
          lat >= -90 &&
          lat <= 90 &&
          lon >= -180 &&
          lon <= 180 &&
          cityName != null &&
          cityName.isNotEmpty) {
        if (rawLocation['isCustom'] == true) {
          location = AppLocation.custom(
            name: cityName,
            latitude: lat,
            longitude: lon,
            utcOffsetHours: (rawLocation['utcOffsetHours'] as num?)?.toDouble(),
          );
        } else {
          location = AppLocation(
            countryCode: rawLocation['countryCode'] as String? ?? '',
            countryName: rawLocation['countryName'] as String? ?? '',
            cityName: cityName,
            latitude: lat,
            longitude: lon,
          );
        }
      }
    }

    return BackupSettings(
      languageCode: languageCode,
      interfaceStyle: interfaceStyle,
      fontSize: fontSize,
      location: location,
      hijriOffsetDays: hijriOffsetDays,
    );
  }
}

/// Um registro do calendário dentro do backup: o dia, se a Lua foi
/// vista, a posição e a foto embutida em base64 (ou null sem foto).
class BackupSighting {
  final DateTime date;
  final bool seen;
  final double? latitude;
  final double? longitude;

  /// Bytes da foto em base64, ou null quando o dia não tem foto.
  final String? photoBase64;

  /// Extensão do arquivo da foto ("jpg", "png"...), para salvar o
  /// arquivo restaurado com a extensão certa.
  final String? photoExt;

  const BackupSighting({
    required this.date,
    required this.seen,
    this.latitude,
    this.longitude,
    this.photoBase64,
    this.photoExt,
  });

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'seen': seen,
        'latitude': latitude,
        'longitude': longitude,
        'photo': photoBase64,
        'photoExt': photoExt,
      };

  factory BackupSighting.fromJson(Map<String, dynamic> json) => BackupSighting(
        date: DateTime.parse(json['date'] as String),
        seen: json['seen'] as bool,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        photoBase64: json['photo'] as String?,
        photoExt: json['photoExt'] as String?,
      );
}

/// Um backup completo, com versão e configurações + registros.
class BackupData {
  final int version;
  final BackupSettings settings;
  final List<BackupSighting> sightings;

  /// Alertas de fases escolhidos e lembretes criados pelo usuário.
  final ReminderData reminders;

  const BackupData({
    required this.version,
    required this.settings,
    required this.sightings,
    this.reminders = ReminderData.empty,
  });

  Map<String, dynamic> toJson() => {
        'version': version,
        'app': 'al-qamar-sighting',
        'settings': settings.toJson(),
        'reminders': reminders.toJson(),
        'sightings': sightings.map((s) => s.toJson()).toList(),
      };

  /// Decodifica um JSON de backup, recusando formatos sem versão,
  /// com versão maior que a atual ou com estrutura inválida.
  factory BackupData.fromJson(Map<String, dynamic> json) {
    final version = json['version'];
    if (version == null) {
      throw const FormatException(
        'Backup sem versão: formato desconhecido.',
      );
    }
    if (version is! int || version > kBackupFormatVersion) {
      throw FormatException(
        'Versão de backup não suportada: $version.',
      );
    }
    final rawSettings = json['settings'];
    final settings = rawSettings is Map<String, dynamic>
        ? BackupSettings.fromJson(rawSettings)
        : const BackupSettings(
            languageCode: 'pt',
            interfaceStyle: themeDefault,
            fontSize: kFontSizeDefault,
            location: AppLocation.unknown,
          );
    final rawSightings = json['sightings'];
    final sightings = <BackupSighting>[];
    if (rawSightings is List) {
      for (final entry in rawSightings) {
        if (entry is Map<String, dynamic>) {
          sightings.add(BackupSighting.fromJson(entry));
        }
      }
    }
    return BackupData(
      version: version,
      settings: settings,
      sightings: sightings,
      // Backups da versão 1 não têm lembretes: entram vazios.
      reminders: ReminderData.fromJson(json['reminders']),
    );
  }

  /// Decodifica o texto de um arquivo de backup.
  static BackupData parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup inválido: não é um objeto JSON.');
    }
    return BackupData.fromJson(decoded);
  }

  String encode() => jsonEncode(toJson());
}

/// Monta e restaura backups, cuidando das fotos do calendário.
class BackupService {
  /// Monta o JSON do backup: configurações + registros, com cada foto
  /// do calendário embutida em base64 no registro do seu dia. Fotos
  /// cujo arquivo não existe mais vão sem foto, sem falhar o backup.
  Future<String> buildBackup({
    required BackupSettings settings,
    required List<Sighting> sightings,
    ReminderData reminders = ReminderData.empty,
  }) async {
    final entries = <BackupSighting>[];
    for (final sighting in sightings) {
      String? photoBase64;
      String? photoExt;
      final photoPath = sighting.photoPath;
      if (photoPath != null && photoPath.isNotEmpty) {
        try {
          final file = File(photoPath);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            photoBase64 = base64Encode(bytes);
            photoExt = _safePhotoExt(photoPath);
          }
        } catch (_) {
          // Foto perdida: o registro vai sem foto, o backup continua.
          photoBase64 = null;
          photoExt = null;
        }
      }
      entries.add(
        BackupSighting(
          date: sighting.date,
          seen: sighting.seen,
          latitude: sighting.latitude,
          longitude: sighting.longitude,
          photoBase64: photoBase64,
          photoExt: photoExt,
        ),
      );
    }
    return BackupData(
      version: kBackupFormatVersion,
      settings: settings,
      sightings: entries,
      reminders: reminders,
    ).encode();
  }

  /// Restaura as fotos de um backup dentro de [photosDir]: cada foto
  /// é escrita num arquivo com o nome do seu dia (yyyy-MM-dd) e o
  /// registro devolvido aponta para esse arquivo novo, então a imagem
  /// aparece no bloco/data certo do calendário. Fotos com base64
  /// inválido são descartadas, sem falhar a importação.
  Future<List<Sighting>> restorePhotos(
    BackupData data,
    Directory photosDir,
  ) async {
    await photosDir.create(recursive: true);
    final restored = <Sighting>[];
    for (final entry in data.sightings) {
      String? photoPath;
      if (entry.photoBase64 != null && entry.photoBase64!.isNotEmpty) {
        try {
          final bytes = base64Decode(entry.photoBase64!);
          final ext = _safePhotoExt(entry.photoExt ?? 'jpg');
          final file = File(
            '${photosDir.path}/${_dayKey(entry.date)}.$ext',
          );
          await file.writeAsBytes(bytes);
          photoPath = file.path;
        } catch (_) {
          photoPath = null;
        }
      }
      restored.add(
        Sighting(
          date: entry.date,
          seen: entry.seen,
          photoPath: photoPath,
          latitude: entry.latitude,
          longitude: entry.longitude,
        ),
      );
    }
    return restored;
  }

  /// Pasta padrão das fotos restauradas, dentro dos documentos do app.
  Future<Directory> photosDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    return Directory('${dir.path}/backup_photos');
  }

  static String _dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  /// Extensão segura para o arquivo da foto (só as de imagem
  /// conhecidas; qualquer outra coisa vira "jpg").
  static String _safePhotoExt(String value) {
    final ext = value.split('.').last.toLowerCase();
    const allowed = {'jpg', 'jpeg', 'png', 'heic', 'heif', 'webp'};
    return allowed.contains(ext) ? ext : 'jpg';
  }
}
