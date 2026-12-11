// Lembretes de Configurações (Allyson, 2026-12-11): alertas das
// principais fases da Lua e lembretes criados pelo usuário com data,
// hora e texto livre. Os dois fazem parte do backup.

/// Fases que podem gerar alerta, na ordem da lista "Datas das fases"
/// da tela inicial, até o Urjoon Al-Qadeem, com a conjunção incluída.
/// As chaves são as mesmas dos rótulos traduzidos em strings.dart.
const List<String> allMoonPhaseAlertKeys = [
  'crescentSighting',
  'firstQuarter',
  'fullMoon',
  'lastQuarter',
  'urjoon',
  'conjunction',
];

bool isValidMoonPhaseAlertKey(String key) =>
    allMoonPhaseAlertKeys.contains(key);

/// Um lembrete criado pelo usuário: data/hora e texto livre.
class UserReminder {
  final String id;
  final DateTime dateTime;
  final String text;

  const UserReminder({
    required this.id,
    required this.dateTime,
    required this.text,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateTime': dateTime.toIso8601String(),
        'text': text,
      };

  /// Lê um lembrete do JSON; devolve null para entradas inválidas,
  /// para uma entrada ruim não derrubar o backup inteiro.
  static UserReminder? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final rawDateTime = json['dateTime'];
    final text = json['text'];
    if (id is! String || id.isEmpty) return null;
    if (rawDateTime is! String || text is! String || text.trim().isEmpty) {
      return null;
    }
    final dateTime = DateTime.tryParse(rawDateTime);
    if (dateTime == null) return null;
    return UserReminder(id: id, dateTime: dateTime, text: text);
  }

  @override
  bool operator ==(Object other) =>
      other is UserReminder &&
      other.id == id &&
      other.dateTime == dateTime &&
      other.text == text;

  @override
  int get hashCode => Object.hash(id, dateTime, text);
}

/// Alertas de fases escolhidos + lembretes do usuário.
class ReminderData {
  final Set<String> phaseAlerts;
  final List<UserReminder> reminders;

  const ReminderData({
    this.phaseAlerts = const {},
    this.reminders = const [],
  });

  static const ReminderData empty = ReminderData();

  bool get isEmpty => phaseAlerts.isEmpty && reminders.isEmpty;
  bool get isNotEmpty => !isEmpty;

  Map<String, dynamic> toJson() => {
        'phaseAlerts': [
          for (final key in allMoonPhaseAlertKeys)
            if (phaseAlerts.contains(key)) key,
        ],
        'customReminders': reminders.map((r) => r.toJson()).toList(),
      };

  /// Lê os lembretes de um JSON (backup ou preferências), ignorando
  /// fases desconhecidas e lembretes inválidos ou com id repetido.
  factory ReminderData.fromJson(Object? json) {
    if (json is! Map) return ReminderData.empty;
    final phaseAlerts = <String>{};
    final rawPhaseAlerts = json['phaseAlerts'];
    if (rawPhaseAlerts is List) {
      for (final key in rawPhaseAlerts) {
        if (key is String && isValidMoonPhaseAlertKey(key)) {
          phaseAlerts.add(key);
        }
      }
    }
    final reminders = <UserReminder>[];
    final seenIds = <String>{};
    final rawReminders = json['customReminders'];
    if (rawReminders is List) {
      for (final entry in rawReminders) {
        final reminder = UserReminder.fromJson(entry);
        if (reminder != null && seenIds.add(reminder.id)) {
          reminders.add(reminder);
        }
      }
    }
    reminders.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return ReminderData(phaseAlerts: phaseAlerts, reminders: reminders);
  }

  ReminderData copyWith({
    Set<String>? phaseAlerts,
    List<UserReminder>? reminders,
  }) =>
      ReminderData(
        phaseAlerts: phaseAlerts ?? this.phaseAlerts,
        reminders: reminders ?? this.reminders,
      );
}
