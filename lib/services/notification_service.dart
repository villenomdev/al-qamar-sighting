// Notificações locais dos lembretes (Allyson, 2026-12-11): alertas
// das fases da Lua escolhidas e lembretes criados pelo usuário.
//
// A permissão de notificações é pedida no momento em que o usuário
// cria um lembrete ou ativa um alerta de fase (nunca na abertura do
// app). No Android também é pedida a permissão de alarmes exatos
// (SCHEDULE_EXACT_ALARM) para o lembrete tocar na hora escolhida;
// sem ela, o agendamento cai para o modo inexato em vez de falhar.
//
// Os instantes são agendados em UTC: a data/hora escolhida pelo
// usuário (hora local do aparelho) e as datas das fases (instantes
// astronômicos) são convertidas para UTC antes de agendar, então a
// notificação toca no instante certo sem depender de um banco de
// fusos horários no app.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import '../models/location.dart';
import '../models/reminder.dart';
import '../moon/moon_phase.dart';

/// Quantos ciclos futuros de cada fase ficam agendados de uma vez.
/// O app reagenda ao abrir, então 6 ciclos cobrem cerca de meio ano
/// mesmo sem abrir o app.
const int kPhaseAlertCycles = 6;

const int _phaseNotificationBaseId = 10000;
const int _customNotificationBaseId = 20000;

/// Próximas [count] ocorrências futuras da fase [phaseKey] a partir
/// de [from], usando as mesmas datas da lista "Datas das fases".
/// O Crescente (avistamento) da lista é o hilal do mês em curso, que
/// em geral já passou: nesse caso o alerta vai para o próximo ciclo.
List<DateTime> nextPhaseAlertOccurrences(
  String phaseKey, {
  required DateTime from,
  double? longitude,
  int count = kPhaseAlertCycles,
}) {
  DateTime? first;
  for (final event in upcomingLunarEvents(from, longitude: longitude)) {
    if (event.key == phaseKey) {
      first = event.date;
      break;
    }
  }
  if (first == null) return const [];
  var next = first;
  final synodic = Duration(minutes: (synodicMonth * 1440).round());
  while (!next.isAfter(from)) {
    next = next.add(synodic);
  }
  return [
    for (var cycle = 0; cycle < count; cycle++) next.add(synodic * cycle),
  ];
}

/// Agenda as notificações dos lembretes. A interface existe para os
/// testes poderem usar um agendador falso, sem plugin nativo.
abstract class ReminderNotificationScheduler {
  /// Pede a permissão de notificações ao usuário (e, no Android, a
  /// de alarmes exatos). Devolve se as notificações foram permitidas.
  Future<bool> requestPermission();

  /// Reagenda os alertas das fases escolhidas (cancela os anteriores).
  Future<void> schedulePhaseAlerts({
    required Set<String> phaseAlerts,
    required String languageCode,
    required AppLocation location,
  });

  /// Agenda (ou reagenda) um lembrete do usuário.
  Future<void> scheduleReminder(
    UserReminder reminder, {
    required String languageCode,
  });

  /// Cancela a notificação de um lembrete do usuário.
  Future<void> cancelReminder(UserReminder reminder);

  /// Cancela tudo e reagenda alertas e lembretes (usado ao abrir o
  /// app e ao importar um backup).
  Future<void> rescheduleAll(
    ReminderData data, {
    required String languageCode,
    required AppLocation location,
  });
}

class LocalNotificationScheduler implements ReminderNotificationScheduler {
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  LocalNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _ensureInitialized();
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final granted = await android?.requestNotificationsPermission();
        if (granted == true) {
          final canExact = await android?.canScheduleExactNotifications();
          if (canExact == false) {
            await android?.requestExactAlarmsPermission();
          }
        }
        return granted ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        return await ios?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macos = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        return await macos?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  NotificationDetails _details(String languageCode) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'al_qamar_reminders',
        t('reminder', languageCode),
        channelDescription: t('phaseAlerts', languageCode),
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final canExact = await android?.canScheduleExactNotifications();
      return canExact == true
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
    } on MissingPluginException {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    } on PlatformException {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  Future<void> _zonedSchedule({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
    required String languageCode,
  }) async {
    if (!dateTime.isAfter(DateTime.now())) return;
    final scheduled = tz.TZDateTime.from(dateTime.toUtc(), tz.UTC);
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        _details(languageCode),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: await _scheduleMode(),
      );
    } on PlatformException catch (e) {
      // Sem permissão de alarme exato o modo exato é recusado:
      // reagenda no modo inexato em vez de perder o lembrete.
      if (e.code != 'exact_alarms_not_permitted') rethrow;
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        _details(languageCode),
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  int _phaseNotificationId(String phaseKey, int cycle) =>
      _phaseNotificationBaseId +
      allMoonPhaseAlertKeys.indexOf(phaseKey) * 100 +
      cycle;

  int _customNotificationId(UserReminder reminder) =>
      _customNotificationBaseId + (reminder.id.hashCode.abs() % 1000000);

  @override
  Future<void> schedulePhaseAlerts({
    required Set<String> phaseAlerts,
    required String languageCode,
    required AppLocation location,
  }) async {
    try {
      await _ensureInitialized();
      for (final phaseKey in allMoonPhaseAlertKeys) {
        for (var cycle = 0; cycle < kPhaseAlertCycles; cycle++) {
          await _plugin.cancel(_phaseNotificationId(phaseKey, cycle));
        }
      }
      final now = DateTime.now();
      for (final phaseKey in phaseAlerts) {
        if (!isValidMoonPhaseAlertKey(phaseKey)) continue;
        final occurrences = nextPhaseAlertOccurrences(
          phaseKey,
          from: now,
          longitude: location.longitude,
        );
        for (var cycle = 0; cycle < occurrences.length; cycle++) {
          await _zonedSchedule(
            id: _phaseNotificationId(phaseKey, cycle),
            title: t(phaseKey, languageCode),
            body: t('phaseAlertBody', languageCode),
            dateTime: occurrences[cycle],
            languageCode: languageCode,
          );
        }
      }
    } on MissingPluginException {
      // Sem plugin nativo (testes, desktop): nada a agendar.
    } on PlatformException {
      // Falha do sistema de notificações não deve derrubar o app;
      // os lembretes continuam salvos e são reagendados depois.
    }
  }

  @override
  Future<void> scheduleReminder(
    UserReminder reminder, {
    required String languageCode,
  }) async {
    try {
      await _ensureInitialized();
      await _plugin.cancel(_customNotificationId(reminder));
      await _zonedSchedule(
        id: _customNotificationId(reminder),
        title: t('reminder', languageCode),
        body: reminder.text,
        dateTime: reminder.dateTime,
        languageCode: languageCode,
      );
    } on MissingPluginException {
      // Sem plugin nativo (testes, desktop): nada a agendar.
    } on PlatformException {
      // Idem schedulePhaseAlerts: o lembrete continua salvo.
    }
  }

  @override
  Future<void> cancelReminder(UserReminder reminder) async {
    try {
      await _ensureInitialized();
      await _plugin.cancel(_customNotificationId(reminder));
    } on MissingPluginException {
      // Sem plugin nativo: nada a cancelar.
    } on PlatformException {
      // Idem schedulePhaseAlerts.
    }
  }

  @override
  Future<void> rescheduleAll(
    ReminderData data, {
    required String languageCode,
    required AppLocation location,
  }) async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAll();
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
    await schedulePhaseAlerts(
      phaseAlerts: data.phaseAlerts,
      languageCode: languageCode,
      location: location,
    );
    for (final reminder in data.reminders) {
      await scheduleReminder(reminder, languageCode: languageCode);
    }
  }
}
