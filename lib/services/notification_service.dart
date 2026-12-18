// Notificações locais dos lembretes (Allyson, 2026-12-11): alertas
// das fases da Lua escolhidas e lembretes criados pelo usuário.
//
// A permissão de notificações é pedida, com explicação prévia do
// app, no momento em que o usuário cria um lembrete ou ativa um
// alerta de fase (nunca na abertura do app). Padrão estudado do
// SimpleReminder, implementação própria: o manifesto declara
// USE_EXACT_ALARM (API 33+, concedida automaticamente e não
// revogável, pois lembretes são função central do app) e
// SCHEDULE_EXACT_ALARM só até a API 32 (Android 12/12L). Na v1.0.3
// o SCHEDULE_EXACT_ALARM estava sem esse limite junto do
// USE_EXACT_ALARM, e o Android 13+ tratou o alarme exato como
// concedível pelo usuário e negado por padrão, recusando o
// agendamento no aparelho dele (Allyson, 2026-12-13). O app nunca
// abre a página "Alarmes e lembretes" no meio do fluxo: confere
// canScheduleExactNotifications() antes de agendar e, se o exato
// estiver negado, agenda no modo inexato sem banner de recusa.
// Por isso o resultado do agendamento é
// detalhado (ReminderScheduleOutcome): exato, inexato (fallback
// que ainda toca, com possível atraso de minutos, sem banner de
// recusa), notificações desligadas (agendado, mas não aparece até
// ativar nas configurações) ou falha de verdade. Cada etapa
// (permissão de notificação, permissão de alarme exato, cancelar,
// agendar) tem seu próprio tratamento: uma falha numa etapa não
// derruba as outras nem vira "recusado" genérico.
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

import 'package:shared_preferences/shared_preferences.dart';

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

/// Resultado detalhado de um agendamento de lembrete/alerta.
enum ReminderScheduleOutcome {
  /// Agendado com alarme exato: toca no horário certo.
  exact,

  /// Alarme exato negado: agendado no modo inexato, ainda toca,
  /// mas o Android pode atrasar alguns minutos. Não é recusa.
  inexact,

  /// Agendado, mas as notificações do app estão desligadas: só
  /// aparece depois de ativar nas configurações do Android.
  notificationPermissionDenied,

  /// O sistema recusou o agendamento de verdade.
  failed,
}

/// Estado das permissões depois de pedir ao usuário.
class ReminderPermissionState {
  final bool notificationsGranted;
  final bool exactAlarmsGranted;

  const ReminderPermissionState({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
  });

  static const denied = ReminderPermissionState(
    notificationsGranted: false,
    exactAlarmsGranted: false,
  );
}

/// Último erro real de agendamento, para diagnóstico na tela
/// (Allyson, 2026-12-13: o banner genérico de recusa continuou na
/// v1.0.4 e não dizia a causa). Guarda etapa, código e mensagem da
/// exceção da plataforma, sem tradução: é o que aparece na seção
/// Lembrete e junto do banner, para o próximo print mostrar a
/// causa de verdade (ex.: invalid_icon, exact_alarms_not_permitted).
class ReminderScheduleError {
  final String stage;
  final String code;
  final String? message;

  const ReminderScheduleError({
    required this.stage,
    required this.code,
    this.message,
  });

  /// Texto de diagnóstico mostrado ao usuário, ex.:
  /// "initialize: invalid_icon — The resource ... could not be found".
  String get diagnostic {
    final detail = message?.trim();
    return detail == null || detail.isEmpty
        ? '$stage: $code'
        : '$stage: $code — $detail';
  }

  @override
  String toString() => diagnostic;
}

/// Converte qualquer erro de agendamento no registro de diagnóstico.
/// PlatformException guarda o código do plugin; MissingPluginException
/// vira "missing_plugin"; qualquer outro erro guarda o tipo.
ReminderScheduleError scheduleErrorFrom(String stage, Object error) {
  if (error is PlatformException) {
    return ReminderScheduleError(
      stage: stage,
      code: error.code,
      message: error.message,
    );
  }
  if (error is MissingPluginException) {
    return ReminderScheduleError(
      stage: stage,
      code: 'missing_plugin',
      message: error.message,
    );
  }
  return ReminderScheduleError(
    stage: stage,
    code: error.runtimeType.toString(),
    message: error.toString(),
  );
}

/// Modo de agendamento para o estado do alarme exato: exato só
/// quando o sistema confirma; qualquer outra resposta (negado ou
/// desconhecido) cai para o inexato, que sempre agenda.
AndroidScheduleMode scheduleModeForExactPermission(bool? canExact) =>
    canExact == true
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

/// Verdadeiro quando o erro do plugin é a recusa do alarme exato,
/// caso em que reagendar no modo inexato resolve.
bool shouldFallbackToInexact(String? errorCode) =>
    errorCode == 'exact_alarms_not_permitted';

/// Cadeia de modos tentados, em ordem, até um agendar: exato só
/// quando o sistema confirma; depois inexato que acorda do Doze;
/// por fim o inexato simples (alarmManager.set), que não exige
/// permissão nenhuma. Qualquer erro de um modo tenta o próximo:
/// o banner de recusa só aparece se até o modo simples falhar.
List<AndroidScheduleMode> scheduleModeFallbackChain(bool? canExact) => [
      scheduleModeForExactPermission(canExact),
      if (canExact == true) AndroidScheduleMode.inexactAllowWhileIdle,
      AndroidScheduleMode.inexact,
    ];

/// Resultado final combinando permissão de notificação e o modo
/// que o agendamento realmente usou.
ReminderScheduleOutcome combineScheduleOutcome({
  required bool notificationsGranted,
  required ReminderScheduleOutcome scheduled,
}) {
  if (scheduled == ReminderScheduleOutcome.failed) return scheduled;
  if (!notificationsGranted) {
    return ReminderScheduleOutcome.notificationPermissionDenied;
  }
  return scheduled;
}

/// ID de notificação estável de um lembrete do usuário, derivado do
/// id com FNV-1a. String.hashCode não é garantido estável entre
/// execuções/versões, o que podia fazer o cancelamento mirar um ID
/// diferente do agendado.
int customReminderNotificationId(String reminderId) {
  var hash = 0x811c9dc5;
  for (final unit in reminderId.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return _customNotificationBaseId + (hash % 1000000);
}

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
  /// Último erro real de agendamento, ou null se o último
  /// agendamento deu certo. Mostrado na seção Lembrete.
  ReminderScheduleError? get lastError;

  /// As notificações do app já estão ativadas? Usado para mostrar
  /// a explicação do app só antes do primeiro pedido de permissão.
  Future<bool> notificationsEnabled();

  /// Pede a permissão de notificações ao usuário. Não abre a
  /// página "Alarmes e lembretes": alarme exato negado cai para o
  /// modo inexato ao agendar. Só é chamado quando o usuário ativa
  /// um alerta ou salva um lembrete, nunca na abertura.
  Future<ReminderPermissionState> requestPermission();

  /// O sistema permite alarmes exatos para o app? Sem isso o
  /// agendamento cai para o modo inexato, que toca com o app
  /// aberto mas pode ser atrasado em segundo plano (Allyson,
  /// 2026-12-14). Null quando não dá para saber.
  Future<bool?> exactAlarmsEnabled();

  /// Abre a página do sistema "Alarmes e lembretes" para o usuário
  /// permitir os alarmes exatos. Só a partir do toque dele na
  /// seção Lembrete, nunca no meio do fluxo de salvar.
  Future<bool?> requestExactAlarmsPermission();

  /// Reagenda os alertas das fases escolhidas (cancela os anteriores).
  Future<ReminderScheduleOutcome> schedulePhaseAlerts({
    required Set<String> phaseAlerts,
    required String languageCode,
    required AppLocation location,
  });

  /// Agenda (ou reagenda) um lembrete do usuário.
  Future<ReminderScheduleOutcome> scheduleReminder(
    UserReminder reminder, {
    required String languageCode,
  });

  /// Cancela a notificação de um lembrete do usuário.
  Future<void> cancelReminder(UserReminder reminder);

  /// Cancela tudo e reagenda alertas e lembretes (usado ao abrir o
  /// app, ao voltar para ele e ao importar um backup).
  Future<void> rescheduleAll(
    ReminderData data, {
    required String languageCode,
    required AppLocation location,
  });
}

class LocalNotificationScheduler implements ReminderNotificationScheduler {
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  ReminderScheduleError? _lastError;
  bool _lastErrorLoaded = false;

  static const _lastErrorPrefsKey = 'reminderLastScheduleError';

  @override
  ReminderScheduleError? get lastError => _lastError;

  void _recordError(String stage, Object error) {
    _lastError = scheduleErrorFrom(stage, error);
    debugPrint('reminder schedule error: ${_lastError!.diagnostic}');
    _persistLastError();
  }

  void _clearError() {
    if (_lastError == null) return;
    _lastError = null;
    _persistLastError();
  }

  Future<void> _persistLastError() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final error = _lastError;
      if (error == null) {
        await prefs.remove(_lastErrorPrefsKey);
      } else {
        await prefs.setString(_lastErrorPrefsKey, error.diagnostic);
      }
    } catch (_) {
      // Diagnóstico é melhor-esforço: nunca derruba o agendamento.
    }
  }

  Future<void> _loadLastError() async {
    if (_lastErrorLoaded) return;
    _lastErrorLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_lastErrorPrefsKey);
      if (saved != null && saved.isNotEmpty && _lastError == null) {
        _lastError = ReminderScheduleError(
          stage: 'saved',
          code: saved,
        );
      }
    } catch (_) {
      // Sem persistência: segue só com o erro da sessão.
    }
  }

  LocalNotificationScheduler({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  /// Inicializa o plugin uma vez. Nunca lança: devolve false e
  /// registra o erro real. Se o ícone dedicado não for encontrado
  /// no APK (invalid_icon, ex.: recurso removido na compilação),
  /// tenta de novo com o ícone do app, que sempre existe: sem
  /// isso, toda inicialização falhava e todo lembrete virava o
  /// banner genérico de recusa.
  Future<bool> _ensureInitialized() async {
    await _loadLastError();
    if (_initialized) return true;
    try {
      tz_data.initializeTimeZones();
    } catch (e) {
      _recordError('timezone', e);
      return false;
    }
    for (final icon in const ['@drawable/ic_notification', '@mipmap/ic_launcher']) {
      try {
        final settings = InitializationSettings(
          android: AndroidInitializationSettings(icon),
          iOS: const DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          macOS: const DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        );
        await _plugin.initialize(settings);
        _initialized = true;
        break;
      } catch (e) {
        _recordError('initialize($icon)', e);
        // invalid_icon no ícone dedicado: tenta o ícone do app.
        // Qualquer outro erro também tenta, custa nada.
        continue;
      }
    }
    if (!_initialized) return false;
    // Canal criado explicitamente (importância alta), para ele
    // existir nas configurações do Android mesmo antes do primeiro
    // lembrete tocar. Falha aqui não impede agendar.
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await android?.createNotificationChannel(
          const AndroidNotificationChannel(
            'al_qamar_reminders',
            'Al-Qamar Sighting',
            importance: Importance.high,
          ),
        );
      } catch (_) {
        // O canal é criado pelo plugin ao agendar/mostrar.
      }
    }
    return true;
  }

  @override
  Future<bool> notificationsEnabled() async {
    if (!await _ensureInitialized()) return false;
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final android = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        return await android?.areNotificationsEnabled() ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final ios = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final permissions = await ios?.checkPermissions();
        return permissions?.isEnabled ?? false;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macos = _plugin.resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin>();
        final permissions = await macos?.checkPermissions();
        return permissions?.isEnabled ?? false;
      }
    } catch (e) {
      _recordError('notificationsEnabled', e);
      return false;
    }
    return false;
  }

  @override
  Future<ReminderPermissionState> requestPermission() async {
    if (!await _ensureInitialized()) {
      return ReminderPermissionState.denied;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return ReminderPermissionState.denied;
      var notificationsGranted = false;
      try {
        // Já ativadas: não mostra o diálogo de novo. Desligadas ou
        // nunca pedidas: pede; se o usuário já negou de forma
        // permanente, o sistema devolve false sem mostrar diálogo
        // e a interface orienta o caminho nas configurações.
        notificationsGranted = await android.areNotificationsEnabled() ?? false;
        if (!notificationsGranted) {
          notificationsGranted =
              await android.requestNotificationsPermission() ?? false;
        }
      } on MissingPluginException {
        return ReminderPermissionState.denied;
      } on PlatformException catch (e) {
        debugPrint('requestNotificationsPermission failed: $e');
      }
      var exactGranted = false;
      try {
        // Só confere, sem abrir Configurações no meio do fluxo:
        // com USE_EXACT_ALARM (API 33+) o exato já vem concedido;
        // no Android 12, se estiver negado, o agendamento cai
        // para o modo inexato em vez de falhar.
        exactGranted = await android.canScheduleExactNotifications() ?? false;
      } on MissingPluginException {
        exactGranted = false;
      } on PlatformException catch (e) {
        debugPrint('canScheduleExactNotifications failed: $e');
        exactGranted = false;
      }
      return ReminderPermissionState(
        notificationsGranted: notificationsGranted,
        exactAlarmsGranted: exactGranted,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      return ReminderPermissionState(
        notificationsGranted: granted,
        exactAlarmsGranted: granted,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macos = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      final granted = await macos?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      return ReminderPermissionState(
        notificationsGranted: granted,
        exactAlarmsGranted: granted,
      );
    }
    return ReminderPermissionState.denied;
  }

  @override
  Future<bool?> exactAlarmsEnabled() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    if (!await _ensureInitialized()) return null;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.canScheduleExactNotifications();
    } catch (e) {
      _recordError('canScheduleExactNotifications', e);
      return null;
    }
  }

  @override
  Future<bool?> requestExactAlarmsPermission() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    if (!await _ensureInitialized()) return null;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestExactAlarmsPermission();
    } catch (e) {
      _recordError('requestExactAlarmsPermission', e);
      return null;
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

  Future<bool?> _canScheduleExact() async {
    if (defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.canScheduleExactNotifications();
    } catch (e) {
      _recordError('canScheduleExactNotifications', e);
      return false;
    }
  }

  Future<ReminderScheduleOutcome> _zonedSchedule({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
    required String languageCode,
  }) async {
    // Instante já passado: nada a agendar, não é falha.
    if (!dateTime.isAfter(DateTime.now())) {
      return ReminderScheduleOutcome.exact;
    }
    final scheduled = tz.TZDateTime.from(dateTime.toUtc(), tz.UTC);
    final modes = scheduleModeFallbackChain(await _canScheduleExact());
    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          _details(languageCode),
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: mode,
        );
        return mode == AndroidScheduleMode.exactAllowWhileIdle
            ? ReminderScheduleOutcome.exact
            : ReminderScheduleOutcome.inexact;
      } catch (e) {
        // Qualquer recusa de um modo (alarme exato negado, cota do
        // allowWhileIdle no OEM, ícone inválido etc.) tenta o
        // próximo modo, mais simples, em vez de perder o lembrete.
        // O erro real fica registrado para diagnóstico na tela.
        _recordError('zonedSchedule($mode)', e);
      }
    }
    return ReminderScheduleOutcome.failed;
  }

  /// Cancelar nunca pode bloquear o agendamento: se um cancelamento
  /// falhar, o agendamento novo com o mesmo ID substitui o antigo.
  Future<void> _cancelQuietly(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      debugPrint('cancel $id failed: $e');
    }
  }

  int _phaseNotificationId(String phaseKey, int cycle) =>
      _phaseNotificationBaseId +
      allMoonPhaseAlertKeys.indexOf(phaseKey) * 100 +
      cycle;

  int _customNotificationId(UserReminder reminder) =>
      customReminderNotificationId(reminder.id);

  @override
  Future<ReminderScheduleOutcome> schedulePhaseAlerts({
    required Set<String> phaseAlerts,
    required String languageCode,
    required AppLocation location,
  }) async {
    if (!await _ensureInitialized()) {
      return ReminderScheduleOutcome.failed;
    }
    for (final phaseKey in allMoonPhaseAlertKeys) {
      for (var cycle = 0; cycle < kPhaseAlertCycles; cycle++) {
        await _cancelQuietly(_phaseNotificationId(phaseKey, cycle));
      }
    }
    var outcome = ReminderScheduleOutcome.exact;
    final now = DateTime.now();
    for (final phaseKey in phaseAlerts) {
      if (!isValidMoonPhaseAlertKey(phaseKey)) continue;
      final occurrences = nextPhaseAlertOccurrences(
        phaseKey,
        from: now,
        longitude: calculationLongitude(location),
      );
      for (var cycle = 0; cycle < occurrences.length; cycle++) {
        final result = await _zonedSchedule(
          id: _phaseNotificationId(phaseKey, cycle),
          title: t(phaseKey, languageCode),
          body: t('phaseAlertBody', languageCode),
          dateTime: occurrences[cycle],
          languageCode: languageCode,
        );
        // Pior resultado vence: falha > inexato > exato. Uma
        // ocorrência que falha não impede as outras de agendar.
        if (result == ReminderScheduleOutcome.failed) {
          outcome = ReminderScheduleOutcome.failed;
        } else if (result == ReminderScheduleOutcome.inexact &&
            outcome == ReminderScheduleOutcome.exact) {
          outcome = ReminderScheduleOutcome.inexact;
        }
      }
    }
    if (outcome != ReminderScheduleOutcome.failed) _clearError();
    return outcome;
  }

  @override
  Future<ReminderScheduleOutcome> scheduleReminder(
    UserReminder reminder, {
    required String languageCode,
  }) async {
    if (!await _ensureInitialized()) {
      return ReminderScheduleOutcome.failed;
    }
    await _cancelQuietly(_customNotificationId(reminder));
    final outcome = await _zonedSchedule(
      id: _customNotificationId(reminder),
      title: t('reminder', languageCode),
      body: reminder.text,
      dateTime: reminder.dateTime,
      languageCode: languageCode,
    );
    if (outcome != ReminderScheduleOutcome.failed) _clearError();
    return outcome;
  }

  @override
  Future<void> cancelReminder(UserReminder reminder) async {
    try {
      if (!await _ensureInitialized()) return;
      await _plugin.cancel(_customNotificationId(reminder));
    } catch (e) {
      debugPrint('cancelReminder failed: $e');
    }
  }

  @override
  Future<void> rescheduleAll(
    ReminderData data, {
    required String languageCode,
    required AppLocation location,
  }) async {
    if (!await _ensureInitialized()) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      // Cancelar tudo falhou: reagenda mesmo assim, os IDs estáveis
      // fazem cada agendamento substituir o anterior.
      debugPrint('cancelAll failed: $e');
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
