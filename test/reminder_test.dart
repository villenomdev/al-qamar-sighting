// Tests for the "Lembrete" section (Allyson, 2026-12-11): a divider
// between Interface and Backup with "Alerta de fases da Lua" (choose
// the main Moon phases up to Urjoon Al-Qadeem, plus conjunction) and
// "Criar meu lembrete" (date, time and free text, asking for
// notification permission). Phase alerts and user reminders are
// saved in the backup and rescheduled on import/startup.
import 'dart:convert';
import 'dart:io';

import 'package:al_qamar_sighting/l10n/strings.dart';
import 'package:al_qamar_sighting/main.dart';
import 'package:al_qamar_sighting/models/location.dart';
import 'package:al_qamar_sighting/models/reminder.dart';
import 'package:al_qamar_sighting/screens/settings_screen.dart';
import 'package:al_qamar_sighting/services/backup_service.dart';
import 'package:al_qamar_sighting/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidScheduleMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeNotificationScheduler implements ReminderNotificationScheduler {
  @override
  ReminderScheduleError? lastError;
  int permissionRequests = 0;
  bool notificationsOn = true;
  bool? exactAlarmsOn = true;
  int exactAlarmRequests = 0;

  @override
  Future<bool?> exactAlarmsEnabled() async => exactAlarmsOn;

  @override
  Future<bool?> requestExactAlarmsPermission() async {
    exactAlarmRequests++;
    return exactAlarmsOn;
  }

  @override
  Future<bool> notificationsEnabled() async => notificationsOn;
  final List<Set<String>> scheduledPhaseAlerts = [];
  final List<UserReminder> scheduledReminders = [];
  final List<UserReminder> cancelledReminders = [];
  final List<ReminderData> rescheduledAll = [];

  @override
  Future<ReminderPermissionState> requestPermission() async {
    permissionRequests++;
    return const ReminderPermissionState(
      notificationsGranted: true,
      exactAlarmsGranted: true,
    );
  }

  @override
  Future<ReminderScheduleOutcome> schedulePhaseAlerts({
    required Set<String> phaseAlerts,
    required String languageCode,
    required AppLocation location,
  }) async {
    scheduledPhaseAlerts.add(Set.of(phaseAlerts));
    return ReminderScheduleOutcome.exact;
  }

  @override
  Future<ReminderScheduleOutcome> scheduleReminder(
    UserReminder reminder, {
    required String languageCode,
  }) async {
    scheduledReminders.add(reminder);
    return ReminderScheduleOutcome.exact;
  }

  @override
  Future<void> cancelReminder(UserReminder reminder) async {
    cancelledReminders.add(reminder);
  }

  @override
  Future<void> rescheduleAll(
    ReminderData data, {
    required String languageCode,
    required AppLocation location,
  }) async {
    rescheduledAll.add(data);
  }
}

Future<void> _pumpSettings(
  WidgetTester tester, {
  Set<String> phaseAlerts = const {},
  Future<ReminderScheduleOutcome> Function(Set<String>)? onPhaseAlertsChanged,
  List<UserReminder> reminders = const [],
  Future<ReminderScheduleOutcome> Function(UserReminder)? onReminderCreated,
  ValueChanged<UserReminder>? onReminderDeleted,
  bool? exactAlarmsGranted,
  VoidCallback? onRequestExactAlarms,
  VoidCallback? onOpenAutostart,
}) async {
  tester.view.physicalSize = const Size(390 * 3, 844 * 3);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    MaterialApp(
      home: SettingsScreen(
        languageCode: 'pt',
        onLanguageChanged: (_) {},
        location: AppLocation.defaultLocation,
        onLocationChanged: (_) {},
        interfaceStyle: themeDark,
        onInterfaceChanged: (_) {},
        fontSize: 14,
        onFontSizeChanged: (_) {},
        calendarType: 'gregorian',
        onCalendarTypeChanged: (_) {},
        onImportBackup: () {},
        onExportBackup: () {},
        phaseAlerts: phaseAlerts,
        onPhaseAlertsChanged: onPhaseAlertsChanged,
        reminders: reminders,
        onReminderCreated: onReminderCreated,
        onReminderDeleted: onReminderDeleted,
        exactAlarmsGranted: exactAlarmsGranted,
        onRequestExactAlarms: onRequestExactAlarms,
        onOpenAutostart: onOpenAutostart,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// A hora padrão do diálogo é a hora atual do sistema (Allyson,
/// 2026-12-14), então salvar sem mudar nada cai no passado: os
/// testes que criam um lembrete escolhem o dia 1 do mês seguinte
/// no seletor de data para o lembrete ficar no futuro.
Future<void> _pickFutureDate(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('reminderDateButton')));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.chevron_right).last);
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(
          of: find.byType(DatePickerDialog),
          matching: find.text('1'),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt');
  });

  test('reminder strings exist in all 15 languages', () {
    for (final key in [
      'reminder',
      'phaseAlerts',
      'chooseMoonPhases',
      'createReminder',
      'createReminderSubtitle',
      'reminderText',
      'reminderTextHint',
      'chooseDate',
      'chooseTime',
      'saveReminder',
      'cancel',
      'reminderCreated',
      'notificationPermissionDenied',
      'reminderTextRequired',
      'reminderFutureRequired',
      'deleteReminder',
      'phaseAlertBody',
      'reminderNotificationPermissionDenied',
      'reminderScheduledInexact',
      'reminderScheduleFailed',
      'exactAlarms',
      'exactAlarmsAllowed',
      'exactAlarmsDenied',
      'autostart',
      'autostartSubtitle',
    ]) {
      for (final code in supportedLanguageCodes) {
        expect(appStrings[key]?[code], isNotNull,
            reason: '$key must be translated into $code');
        expect(appStrings[key]![code]!.isNotEmpty, isTrue);
      }
    }
    expect(t('reminder', 'pt'), 'Lembrete');
    expect(t('phaseAlerts', 'pt'), 'Alerta de fases da Lua');
    expect(t('createReminder', 'pt'), 'Criar meu lembrete');
  });

  testWidgets('Lembrete divider sits between Interface and Backup',
      (tester) async {
    await _pumpSettings(tester);
    // Ordem na lista rolando só para baixo: Interface primeiro,
    // depois Lembrete, depois Backup. (Comparar dy de tela depois
    // de rolar não prova ordem, e o Backup nem é construído antes
    // de rolar até ele.)
    expect(find.text('Interface'), findsOneWidget);
    await _scrollTo(tester, find.text('Lembrete'));
    expect(find.text('Lembrete'), findsOneWidget);
    expect(find.text('Alerta de fases da Lua'), findsOneWidget);
    expect(find.text('Criar meu lembrete'), findsOneWidget);
    await _scrollTo(tester, find.text('Backup'));
    expect(find.text('Backup'), findsOneWidget,
        reason: 'Lembrete must come before Backup in the list');
  });

  testWidgets('phase alerts dialog offers the main phases up to Urjoon',
      (tester) async {
    final chosen = <Set<String>>[];
    await _pumpSettings(
      tester,
      onPhaseAlertsChanged: (value) async {
        chosen.add(value);
        return ReminderScheduleOutcome.exact;
      },
    );
    await _scrollTo(tester, find.byKey(const Key('phaseAlertsTile')));
    await tester.tap(find.byKey(const Key('phaseAlertsTile')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('phaseAlertsDialog')), findsOneWidget);
    for (final label in [
      'Crescente (avistamento)',
      'Primeiro quarto',
      'Lua cheia',
      'Último quarto',
      'Urjoon al-qadeem',
      'Conjunção',
    ]) {
      expect(find.text(label), findsOneWidget, reason: '$label is offered');
    }
    // No helper/status messages at the end of the panel (Allyson,
    // 2026-12-11: the web panel's "As notificações são enviadas
    // enquanto o app estiver aberto." and "Notificações não
    // suportadas neste navegador." must not appear in the app).
    expect(find.textContaining('enquanto o app estiver aberto'), findsNothing);
    expect(find.textContaining('neste navegador'), findsNothing);

    await tester.tap(find.byKey(const Key('phaseAlert-fullMoon')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('phaseAlert-urjoon')));
    await tester.pumpAndSettle();
    expect(chosen.last, {'fullMoon', 'urjoon'});

    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('phaseAlertsDialog')), findsNothing);
  });

  testWidgets('creating a reminder collects text, date and time',
      (tester) async {
    UserReminder? created;
    await _pumpSettings(
      tester,
      onReminderCreated: (reminder) async {
        created = reminder;
        return ReminderScheduleOutcome.exact;
      },
    );
    await _scrollTo(tester, find.byKey(const Key('createReminderTile')));
    final beforeOpen = DateTime.now();
    await tester.tap(find.byKey(const Key('createReminderTile')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('createReminderDialog')), findsOneWidget);
    expect(find.byKey(const Key('reminderDateButton')), findsOneWidget);
    expect(find.byKey(const Key('reminderTimeButton')), findsOneWidget);
    // Hora padrão = hora atual do sistema, sem somar uma hora
    // (Allyson, 2026-12-14). Aceita o minuto seguinte se o relógio
    // virar entre capturar e abrir o diálogo.
    final defaultTime = tester
        .widget<ListTile>(find.byKey(const Key('reminderTimeButton')))
        .subtitle! as Text;
    expect(
      defaultTime.data,
      isIn([
        DateFormat.jm('pt').format(beforeOpen),
        DateFormat.jm('pt')
            .format(beforeOpen.add(const Duration(minutes: 1))),
      ]),
      reason: 'the default time is the current system time',
    );
    await tester.enterText(
      find.byKey(const Key('reminderTextField')),
      'Observar o hilal no terraço',
    );
    await _pickFutureDate(tester);
    await tester.tap(find.byKey(const Key('saveReminderButton')));
    await tester.pumpAndSettle();

    expect(created, isNotNull);
    expect(created!.text, 'Observar o hilal no terraço');
    expect(created!.dateTime.isAfter(DateTime.now()), isTrue,
        reason: 'the default date/time is in the future');
    expect(find.text('Lembrete criado'), findsOneWidget);
  });

  testWidgets('exact alarms line shows the state and asks when denied',
      (tester) async {
    var requests = 0;
    await _pumpSettings(
      tester,
      exactAlarmsGranted: false,
      onRequestExactAlarms: () => requests++,
    );
    await _scrollTo(tester, find.byKey(const Key('exactAlarmsTile')));
    expect(find.text('Alarmes exatos'), findsOneWidget);
    expect(find.textContaining('Não permitido'), findsOneWidget);
    await tester.tap(find.byKey(const Key('exactAlarmsTile')));
    await tester.pumpAndSettle();
    expect(requests, 1,
        reason: 'tapping the denied line opens the system page');

    await _pumpSettings(tester, exactAlarmsGranted: true);
    await _scrollTo(tester, find.byKey(const Key('exactAlarmsTile')));
    expect(find.textContaining('Permitido:'), findsOneWidget);
  });

  testWidgets('autostart line takes the user to the system option',
      (tester) async {
    var opened = 0;
    await _pumpSettings(tester, onOpenAutostart: () => opened++);
    await _scrollTo(tester, find.byKey(const Key('autostartTile')));
    expect(find.text('Início automático'), findsOneWidget);
    expect(find.textContaining('ligue o início automático'), findsOneWidget);
    await tester.tap(find.byKey(const Key('autostartTile')));
    await tester.pumpAndSettle();
    expect(opened, 1);
  });

  testWidgets('existing reminders are listed and can be deleted',
      (tester) async {
    final reminder = UserReminder(
      id: '42',
      dateTime: DateTime(2026, 12, 12, 18),
      text: 'Observar o hilal',
    );
    UserReminder? deleted;
    await _pumpSettings(
      tester,
      reminders: [reminder],
      onReminderDeleted: (value) => deleted = value,
    );
    await _scrollTo(tester, find.byKey(const Key('reminderTile-42')));
    expect(find.text('Observar o hilal'), findsOneWidget);
    await tester.tap(find.byKey(const Key('deleteReminder-42')));
    await tester.pumpAndSettle();
    expect(deleted, reminder);
  });

  test('next phase alert occurrences are future and monthly', () {
    final from = DateTime(2026, 12, 11, 12);
    for (final phaseKey in allMoonPhaseAlertKeys) {
      final occurrences = nextPhaseAlertOccurrences(
        phaseKey,
        from: from,
        longitude: AppLocation.defaultLocation.longitude,
      );
      expect(occurrences.length, kPhaseAlertCycles, reason: phaseKey);
      expect(occurrences.first.isAfter(from), isTrue, reason: phaseKey);
      for (var i = 1; i < occurrences.length; i++) {
        final gap = occurrences[i].difference(occurrences[i - 1]).inDays;
        expect(gap, inInclusiveRange(29, 30), reason: phaseKey);
      }
    }
    // The crescent of the current month (9/10 Dec) already passed on
    // 11 Dec, so its first alert is the next cycle, in January.
    final crescent = nextPhaseAlertOccurrences(
      'crescentSighting',
      from: from,
      longitude: AppLocation.defaultLocation.longitude,
    );
    expect(crescent.first.month, 1);
    expect(crescent.first.year, 2027);
  });

  group('reminders in the backup', () {
    final reminderData = ReminderData(
      phaseAlerts: const {'crescentSighting', 'fullMoon', 'urjoon'},
      reminders: [
        UserReminder(
          id: '7',
          dateTime: DateTime(2026, 12, 12, 18, 30),
          text: 'Observar o hilal',
        ),
      ],
    );

    test('export/import round trip keeps alerts and reminders', () async {
      final json = await BackupService().buildBackup(
        settings: const BackupSettings(
          languageCode: 'pt',
          interfaceStyle: themeDark,
          fontSize: 14,
          location: AppLocation.defaultLocation,
        ),
        sightings: const [],
        reminders: reminderData,
      );
      final parsed = BackupData.parse(json);
      expect(parsed.version, kBackupFormatVersion);
      expect(parsed.reminders.phaseAlerts,
          {'crescentSighting', 'fullMoon', 'urjoon'});
      expect(parsed.reminders.reminders.length, 1);
      expect(parsed.reminders.reminders.single.text, 'Observar o hilal');
      expect(parsed.reminders.reminders.single.dateTime,
          DateTime(2026, 12, 12, 18, 30));
    });

    test('a version 1 backup imports with no reminders', () {
      final parsed = BackupData.parse(jsonEncode({
        'version': 1,
        'settings': <String, dynamic>{},
        'sightings': <dynamic>[],
      }));
      expect(parsed.reminders.isEmpty, isTrue);
    });

    test('invalid alerts and reminders are filtered on import', () {
      final parsed = BackupData.parse(jsonEncode({
        'version': kBackupFormatVersion,
        'settings': <String, dynamic>{},
        'reminders': {
          'phaseAlerts': ['fullMoon', 'notAPhase', 42],
          'customReminders': [
            {
              'id': '1',
              'dateTime': '2026-12-12T18:00:00.000',
              'text': 'Válido',
            },
            {'id': '1', 'dateTime': '2026-12-13T18:00:00.000', 'text': 'Dup'},
            {'id': '', 'dateTime': 'nope', 'text': ''},
            'lixo',
          ],
        },
        'sightings': <dynamic>[],
      }));
      expect(parsed.reminders.phaseAlerts, {'fullMoon'});
      expect(parsed.reminders.reminders.length, 1);
      expect(parsed.reminders.reminders.single.text, 'Válido');
    });
  });

  testWidgets(
      'app asks notification permission, schedules and saves the '
      'reminder', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final scheduler = FakeNotificationScheduler();
    await tester.pumpWidget(
      AlQamarApp(notificationScheduler: scheduler),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.byKey(const Key('createReminderTile')));
    await tester.tap(find.byKey(const Key('createReminderTile')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('reminderTextField')),
      'Ligar para o centro islâmico',
    );
    await _pickFutureDate(tester);
    await tester.tap(find.byKey(const Key('saveReminderButton')));
    await tester.pumpAndSettle();

    expect(scheduler.permissionRequests, 1,
        reason: 'creating a reminder asks for notification access');
    expect(scheduler.scheduledReminders.length, 1);
    expect(scheduler.scheduledReminders.single.text,
        'Ligar para o centro islâmico');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('reminder_data'), contains('centro islâmico'),
        reason: 'the reminder is saved for the backup');
    expect(find.text('Ligar para o centro islâmico'), findsWidgets,
        reason: 'the created reminder is listed in Settings');
  });

  testWidgets(
      'explanation is shown before asking notification permission',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final scheduler = FakeNotificationScheduler()..notificationsOn = false;
    await tester.pumpWidget(
      AlQamarApp(notificationScheduler: scheduler),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configurações'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.byKey(const Key('createReminderTile')));
    await tester.tap(find.byKey(const Key('createReminderTile')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('reminderTextField')),
      'Observar o hilal',
    );
    await _pickFutureDate(tester);
    await tester.tap(find.byKey(const Key('saveReminderButton')));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const Key('reminderPermissionExplanationDialog')),
        findsOneWidget,
        reason: 'own explanation comes before the system request');
    expect(scheduler.permissionRequests, 0);
    await tester.tap(find.text('Permitir'));
    await tester.pumpAndSettle();
    expect(scheduler.permissionRequests, 1);
    expect(scheduler.scheduledReminders.length, 1);
  });

  testWidgets('saved reminders are rescheduled when the app opens',
      (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final saved = ReminderData(
      phaseAlerts: const {'fullMoon'},
      reminders: [
        UserReminder(
          id: '9',
          dateTime: DateTime.now().add(const Duration(days: 2)),
          text: 'Observar a Lua cheia',
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({
      'reminder_data': jsonEncode(saved.toJson()),
    });
    final scheduler = FakeNotificationScheduler();
    await tester.pumpWidget(
      AlQamarApp(notificationScheduler: scheduler),
    );
    await tester.pumpAndSettle();

    expect(scheduler.rescheduledAll.length, 1);
    expect(scheduler.rescheduledAll.single.phaseAlerts, {'fullMoon'});
    expect(scheduler.rescheduledAll.single.reminders.single.text,
        'Observar a Lua cheia');
    expect(scheduler.permissionRequests, 0,
        reason: 'opening the app does not ask for permission');
  });

  test('manifest declares exact alarms and notification receivers', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    // SimpleReminder pattern: USE_EXACT_ALARM (API 33+, auto-granted)
    // plus SCHEDULE_EXACT_ALARM capped at API 32. The uncapped
    // SCHEDULE_EXACT_ALARM in v1.0.3 made Android 13+ treat exact
    // alarms as user-grantable and denied by default, refusing
    // scheduling on the user's phone (2026-12-13).
    expect(manifest, contains('android.permission.USE_EXACT_ALARM'));
    expect(
        manifest,
        contains('uses-permission '
            'android:name="android.permission.SCHEDULE_EXACT_ALARM" '
            'android:maxSdkVersion="32"'));
    expect(
        manifest,
        isNot(contains(
            'android.permission.SCHEDULE_EXACT_ALARM" />')),
        reason: 'SCHEDULE_EXACT_ALARM must not be declared uncapped');
    expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
    expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(manifest, contains('ScheduledNotificationReceiver'));
    expect(manifest, contains('ScheduledNotificationBootReceiver'));
    final icon = File('android/app/src/main/res/drawable/ic_notification.xml');
    expect(icon.existsSync(), isTrue,
        reason: 'dedicated small notification icon exists');
    // Autostart deep link (Allyson, 2026-12-14): the manufacturer
    // packages must be declared in <queries> or Android 11+
    // package visibility hides their settings screens, and
    // MainActivity must keep the channel that opens them; CI
    // preserves MainActivity across scaffold generation.
    expect(manifest, contains('com.miui.securitycenter'));
    final mainActivity = File(
            'android/app/src/main/kotlin/com/villenomdev/'
            'al_qamar_sighting/MainActivity.kt')
        .readAsStringSync();
    expect(mainActivity, contains('alqamarsighting/autostart'));
    expect(mainActivity, contains('AutoStartManagementActivity'));
    expect(mainActivity, contains('ACTION_APPLICATION_DETAILS_SETTINGS'));
    final workflow =
        File('.github/workflows/build-apk.yml').readAsStringSync();
    expect(workflow, contains('AlQamarMainActivity.kt'),
        reason: 'CI must preserve MainActivity over the scaffold');
  });

  test('proguard rules keep Gson TypeToken signatures for scheduling', () {
    // Release builds are minified by the Flutter Gradle plugin.
    // flutter_local_notifications serializes scheduled notifications
    // with Gson TypeToken and ships no consumer rules, so without
    // these keeps every zonedSchedule threw "Missing type
    // parameter" on device (v1.0.5 diagnostic, 2026-12-14).
    final rules = File('android/app/proguard-rules.pro').readAsStringSync();
    expect(rules, contains('-keepattributes Signature'));
    expect(
        rules,
        contains(
            'class com.google.gson.reflect.TypeToken'));
    expect(
        rules,
        contains(
            'class * extends com.google.gson.reflect.TypeToken'));
    expect(rules,
        contains('-keep class com.dexterous.flutterlocalnotifications.**'));
    // CI regenerates the Android scaffold, so the workflow must
    // recreate/verify the rules instead of trusting the checkout.
    final workflow =
        File('.github/workflows/build-apk.yml').readAsStringSync();
    expect(workflow, contains('Ensure ProGuard rules'));
    expect(workflow, contains('android/app/proguard-rules.pro'));
  });

  test('custom reminder notification id is stable and distinct', () {
    expect(customReminderNotificationId('123456'),
        customReminderNotificationId('123456'));
    expect(customReminderNotificationId('123456'),
        isNot(customReminderNotificationId('654321')));
    expect(customReminderNotificationId('123456'), greaterThanOrEqualTo(20000));
    expect(customReminderNotificationId('123456'), lessThan(1020000));
  });

  testWidgets('there is no test notification tile in Lembrete', (tester) async {
    // Allyson, 2026-12-13: remover a seção "Testar notificação".
    await _pumpSettings(tester);
    await _scrollTo(tester, find.text('Criar meu lembrete'));
    expect(find.byKey(const Key('testNotificationTile')), findsNothing);
    expect(find.text('Testar notificação'), findsNothing);
  });

  group('schedule fallback decision', () {
    test('exact only when the system confirms exact alarms', () {
      expect(scheduleModeForExactPermission(true),
          AndroidScheduleMode.exactAllowWhileIdle);
      expect(scheduleModeForExactPermission(false),
          AndroidScheduleMode.inexactAllowWhileIdle);
      expect(scheduleModeForExactPermission(null),
          AndroidScheduleMode.inexactAllowWhileIdle);
    });

    test('fallback chain ends at plain inexact, never refusal first', () {
      expect(scheduleModeFallbackChain(true), [
        AndroidScheduleMode.exactAllowWhileIdle,
        AndroidScheduleMode.inexactAllowWhileIdle,
        AndroidScheduleMode.inexact,
      ]);
      expect(scheduleModeFallbackChain(false), [
        AndroidScheduleMode.inexactAllowWhileIdle,
        AndroidScheduleMode.inexact,
      ]);
      expect(scheduleModeFallbackChain(null), [
        AndroidScheduleMode.inexactAllowWhileIdle,
        AndroidScheduleMode.inexact,
      ]);
    });

    test('exact-alarm refusal falls back, other errors do not', () {
      expect(shouldFallbackToInexact('exact_alarms_not_permitted'), isTrue);
      expect(shouldFallbackToInexact('invalid_icon'), isFalse);
      expect(shouldFallbackToInexact(null), isFalse);
    });

    test('outcome distinguishes denied notifications from inexact', () {
      expect(
        combineScheduleOutcome(
          notificationsGranted: true,
          scheduled: ReminderScheduleOutcome.inexact,
        ),
        ReminderScheduleOutcome.inexact,
        reason: 'inexact fallback is scheduled, not a refusal',
      );
      expect(
        combineScheduleOutcome(
          notificationsGranted: false,
          scheduled: ReminderScheduleOutcome.exact,
        ),
        ReminderScheduleOutcome.notificationPermissionDenied,
      );
      expect(
        combineScheduleOutcome(
          notificationsGranted: false,
          scheduled: ReminderScheduleOutcome.failed,
        ),
        ReminderScheduleOutcome.failed,
      );
      expect(
        combineScheduleOutcome(
          notificationsGranted: true,
          scheduled: ReminderScheduleOutcome.exact,
        ),
        ReminderScheduleOutcome.exact,
      );
    });

    test('schedule error diagnostic keeps stage, code and message', () {
      final platform = scheduleErrorFrom(
        'initialize(@drawable/ic_notification)',
        PlatformException(
          code: 'invalid_icon',
          message: 'The resource ic_notification could not be found',
        ),
      );
      expect(platform.code, 'invalid_icon');
      expect(
        platform.diagnostic,
        'initialize(@drawable/ic_notification): invalid_icon — '
        'The resource ic_notification could not be found',
      );
      final missing = scheduleErrorFrom(
        'zonedSchedule',
        MissingPluginException('no implementation'),
      );
      expect(missing.code, 'missing_plugin');
      final other = scheduleErrorFrom('timezone', StateError('boom'));
      expect(other.code, 'StateError');
      expect(other.diagnostic, contains('boom'));
    });

    test('phase occurrences are always in the future', () {
      final from = DateTime(2026, 12, 13, 23, 44);
      for (final key in allMoonPhaseAlertKeys) {
        final occurrences =
            nextPhaseAlertOccurrences(key, from: from, longitude: -34.9);
        expect(occurrences, isNotEmpty, reason: key);
        for (final occurrence in occurrences) {
          expect(occurrence.isAfter(from), isTrue, reason: '$key $occurrence');
        }
      }
    });

    test('last scheduling error label exists in all 15 languages', () {
      for (final code in supportedLanguageCodes) {
        expect(t('reminderLastError', code), isNotEmpty, reason: code);
        expect(t('reminderLastError', code), isNot('reminderLastError'),
            reason: code);
      }
    });
  });
}
