// Al-Qamar Sighting — app para catalogar visualizações da Lua.
//
// Tema islâmico: fundo azul-marinho e letras douradas, estilo Alcorão azul.
// 15 idiomas: pt, es, it, en, fr, de, ar (RTL), fa (RTL), ur (RTL),
// hi, bn, ps (RTL), id, tr e ru.

import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n/strings.dart';
import 'models/calendar_type.dart';
import 'models/location.dart';
import 'models/reminder.dart';
import 'screens/calendar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/map_screen.dart';
import 'screens/settings_screen.dart';
import 'services/autostart_service.dart';
import 'services/backup_service.dart';
import 'services/hijri_calendar.dart';
import 'services/location_store.dart';
import 'services/notification_service.dart';
import 'services/reminder_store.dart';
import 'services/sighting_store.dart';
import 'theme/app_theme.dart';
import 'widgets/faq_dialog.dart';
import 'widgets/rub_el_hizb.dart';

// Re-export para compatibilidade: testes antigos importam
// kFontScale e buildAppTextTheme de main.dart.
export 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Datas formatadas nos 15 idiomas, incluindo pashto, que não está
  // nos delegates de localização do Flutter.
  await Future.wait(
    supportedLanguageCodes.map(initializeDateFormatting),
  );
  runApp(const AlQamarApp());
}

/// Espaço entre as abas da navegação inferior: cerca da largura de
/// quatro barras verticais ("||||") a 14 px (Allyson, 2026-12-11).
/// As abas ficam juntas no centro da barra, em vez de espalhadas
/// por toda a largura da tela como no BottomNavigationBar padrão.
const double kNavItemGap = 16.0;

class AlQamarApp extends StatefulWidget {
  /// Agendador de notificações dos lembretes; os testes injetam um
  /// falso para não depender do plugin nativo.
  final ReminderNotificationScheduler? notificationScheduler;

  const AlQamarApp({super.key, this.notificationScheduler});

  @override
  State<AlQamarApp> createState() => _AlQamarAppState();
}

class _AlQamarAppState extends State<AlQamarApp> with WidgetsBindingObserver {
  static const String _languageKey = 'language_code';
  static const String _interfaceKey = 'interface_style';
  static const String _fontSizeKey = 'font_size';
  static const String _calendarTypeKey = 'calendar_type';
  static const String _hijriOffsetKey = 'hijri_offset_days';
  String _languageCode = 'pt';
  String _interfaceStyle = themeDefault;
  double _fontSize = kFontSizeDefault;
  String _calendarType = calendarTypeDefault;

  /// Ajuste "Cálculo da Hégira" (-2..2 dias, padrão 0; Allyson,
  /// 2026-12-13), em Configurações > Calendário.
  int _hijriOffsetDays = kHijriOffsetDefault;
  int _currentIndex = 0;
  AppLocation _location = AppLocation.unknown;
  final LocationStore _locationStore = LocationStore();

  /// Versão dos registros do calendário: sobe a cada importação de
  /// backup, para a tela do Calendário recarregar os registros.
  int _sightingsVersion = 0;

  final BackupService _backupService = BackupService();
  final SightingStore _sightingStore = SightingStore();
  final ReminderStore _reminderStore = ReminderStore();
  late final ReminderNotificationScheduler _notificationScheduler =
      widget.notificationScheduler ?? LocalNotificationScheduler();

  /// Alertas de fases escolhidos e lembretes do usuário (seção
  /// "Lembrete" de Configurações); entram no backup.
  ReminderData _reminderData = ReminderData.empty;

  /// Estado dos alarmes exatos, mostrado na seção Lembrete
  /// (Allyson, 2026-12-14). Null enquanto não se sabe.
  bool? _exactAlarmsGranted;

  /// Mensagens do backup (exportado, importado, erro) aparecem por
  /// aqui, porque os botões de backup ficam dentro de Configurações
  /// e o estado do app não tem um contexto abaixo do MaterialApp.
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Para mostrar a explicação antes do pedido de permissão de
  /// notificações a partir do estado do app.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadInitial();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Ao voltar para o app (por exemplo, depois de conceder uma
    // permissão nas configurações do Android), reagenda tudo sem
    // pedir permissão: alarmes criados antes da concessão passam
    // a valer com a permissão nova.
    if (state == AppLifecycleState.resumed) {
      _refreshExactAlarms();
      if (_reminderData.isNotEmpty) {
        _notificationScheduler.rescheduleAll(
          _reminderData,
          languageCode: _languageCode,
          location: _location,
        );
      }
    }
  }

  Future<void> _loadInitial() async {
    await Future.wait([
      _loadLanguage(),
      _loadInterface(),
      _loadFontSize(),
      _loadCalendarType(),
      _loadHijriOffset(),
      _loadLocation(),
    ]);
    await _loadReminders();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_languageKey);
    if (saved != null && supportedLanguageCodes.contains(saved)) {
      setState(() => _languageCode = saved);
    }
  }

  Future<void> _loadInterface() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_interfaceKey);
    if (saved != null && allInterfaceThemes.contains(saved)) {
      setState(() => _interfaceStyle = saved);
    }
  }

  Future<void> _loadFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(_fontSizeKey);
    if (saved != null) {
      setState(() => _fontSize = clampFontSize(saved));
    }
  }

  Future<void> _loadCalendarType() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_calendarTypeKey);
    if (saved != null && isValidCalendarType(saved)) {
      setState(() => _calendarType = saved);
    }
  }

  Future<void> _loadHijriOffset() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_hijriOffsetKey);
    if (saved != null) {
      setState(() => _hijriOffsetDays = clampHijriOffset(saved));
    }
  }

  Future<void> _loadLocation() async {
    final saved = await _locationStore.load();
    if (mounted) setState(() => _location = saved);
  }

  Future<void> _changeLanguage(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, code);
    setState(() => _languageCode = code);
    await _reschedulePhaseAlerts();
  }

  Future<void> _changeInterface(String style) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_interfaceKey, style);
    setState(() => _interfaceStyle = style);
  }

  Future<void> _changeFontSize(double size) async {
    final clamped = clampFontSize(size);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontSizeKey, clamped);
    setState(() => _fontSize = clamped);
  }

  Future<void> _changeCalendarType(String type) async {
    if (!isValidCalendarType(type)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_calendarTypeKey, type);
    setState(() => _calendarType = type);
  }

  Future<void> _changeHijriOffset(int offsetDays) async {
    final clamped = clampHijriOffset(offsetDays);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hijriOffsetKey, clamped);
    setState(() => _hijriOffsetDays = clamped);
  }

  Future<void> _changeLocation(AppLocation location) async {
    await _locationStore.save(location);
    if (mounted) setState(() => _location = location);
    await _reschedulePhaseAlerts();
  }

  /// Atualiza o estado dos alarmes exatos mostrado na seção
  /// Lembrete, sem pedir permissão nenhuma.
  Future<void> _refreshExactAlarms() async {
    final granted = await _notificationScheduler.exactAlarmsEnabled();
    if (mounted && granted != _exactAlarmsGranted) {
      setState(() => _exactAlarmsGranted = granted);
    }
  }

  /// Toque na linha "Alarmes exatos" quando negado: abre a página
  /// do sistema para permitir. Ao voltar, o resume atualiza o
  /// estado e reagenda tudo já com a permissão nova.
  Future<void> _requestExactAlarms() async {
    await _notificationScheduler.requestExactAlarmsPermission();
    await _refreshExactAlarms();
  }

  Future<void> _loadReminders() async {
    await _refreshExactAlarms();
    final saved = await _reminderStore.load();
    if (!mounted) return;
    setState(() => _reminderData = saved);
    if (saved.isNotEmpty) {
      // Reagenda sem pedir permissão: ela já foi pedida quando o
      // usuário criou o lembrete ou ativou o alerta.
      await _notificationScheduler.rescheduleAll(
        saved,
        languageCode: _languageCode,
        location: _location,
      );
    }
  }

  Future<void> _reschedulePhaseAlerts() async {
    if (_reminderData.phaseAlerts.isEmpty) return;
    await _notificationScheduler.schedulePhaseAlerts(
      phaseAlerts: _reminderData.phaseAlerts,
      languageCode: _languageCode,
      location: _location,
    );
  }

  /// Pede a permissão de notificações com explicação prévia do
  /// app (padrão estudado do SimpleReminder), só quando as
  /// notificações ainda estão desligadas. Se o usuário cancelar a
  /// explicação, não pede nada: o lembrete fica salvo e agendado,
  /// e a mensagem orienta ativar nas configurações.
  Future<ReminderPermissionState> _requestReminderPermission() async {
    if (await _notificationScheduler.notificationsEnabled()) {
      return _notificationScheduler.requestPermission();
    }
    final context = _navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return _notificationScheduler.requestPermission();
    }
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('reminderPermissionExplanationDialog'),
        title: Text(t('reminder', _languageCode)),
        content: Text(t('reminderPermissionExplanation', _languageCode)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t('cancel', _languageCode)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(t('allowNotifications', _languageCode)),
          ),
        ],
      ),
    );
    if (proceed != true) return ReminderPermissionState.denied;
    return _notificationScheduler.requestPermission();
  }

  /// "Alerta de fases da Lua": salva as fases escolhidas, pede a
  /// permissão de notificações e agenda os alertas. Devolve o
  /// resultado detalhado (exato, inexato, notificações desligadas
  /// ou falha) para a interface mostrar a mensagem certa.
  Future<ReminderScheduleOutcome> _changePhaseAlerts(
      Set<String> phaseAlerts) async {
    final updated = _reminderData.copyWith(
      phaseAlerts: phaseAlerts.where(isValidMoonPhaseAlertKey).toSet(),
    );
    setState(() => _reminderData = updated);
    await _reminderStore.save(updated);
    if (updated.phaseAlerts.isEmpty) {
      await _notificationScheduler.schedulePhaseAlerts(
        phaseAlerts: const {},
        languageCode: _languageCode,
        location: _location,
      );
      return ReminderScheduleOutcome.exact;
    }
    final permission = await _requestReminderPermission();
    final scheduled = await _notificationScheduler.schedulePhaseAlerts(
      phaseAlerts: updated.phaseAlerts,
      languageCode: _languageCode,
      location: _location,
    );
    if (mounted) setState(() {});
    return combineScheduleOutcome(
      notificationsGranted: permission.notificationsGranted,
      scheduled: scheduled,
    );
  }

  /// "Criar meu lembrete": salva o lembrete, pede acesso às
  /// notificações e agenda a notificação para a data/hora escolhida.
  /// Devolve o resultado detalhado do agendamento.
  Future<ReminderScheduleOutcome> _createReminder(UserReminder reminder) async {
    final reminders = [..._reminderData.reminders, reminder]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final updated = _reminderData.copyWith(reminders: reminders);
    setState(() => _reminderData = updated);
    await _reminderStore.save(updated);
    final permission = await _requestReminderPermission();
    final scheduled = await _notificationScheduler.scheduleReminder(
      reminder,
      languageCode: _languageCode,
    );
    if (mounted) setState(() {});
    return combineScheduleOutcome(
      notificationsGranted: permission.notificationsGranted,
      scheduled: scheduled,
    );
  }

  Future<void> _deleteReminder(UserReminder reminder) async {
    final updated = _reminderData.copyWith(
      reminders: [
        for (final r in _reminderData.reminders)
          if (r.id != reminder.id) r,
      ],
    );
    setState(() => _reminderData = updated);
    await _reminderStore.save(updated);
    await _notificationScheduler.cancelReminder(reminder);
  }

  void _showBackupMessage(String key) {
    _scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(t(key, _languageCode))),
    );
  }

  /// Exportar backup (Allyson, 2026-12-11): monta o JSON com as
  /// configurações da interface e os registros do calendário, com
  /// cada foto embutida em base64 no registro do seu dia, e deixa o
  /// usuário escolher onde salvar o arquivo. Cancelar não faz nada.
  Future<void> _exportBackup() async {
    try {
      final sightings = await _sightingStore.loadAll();
      final json = await _backupService.buildBackup(
        settings: BackupSettings(
          languageCode: _languageCode,
          interfaceStyle: _interfaceStyle,
          fontSize: _fontSize,
          location: _location,
          hijriOffsetDays: _hijriOffsetDays,
        ),
        sightings: sightings,
        reminders: _reminderData,
      );
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: t('exportBackup', _languageCode),
        fileName: kBackupFileName,
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(json),
      );
      if (savedPath == null) return;
      _showBackupMessage('backupExported');
    } catch (_) {
      _showBackupMessage('backupFailed');
    }
  }

  /// Importar backup (Allyson, 2026-12-11): lê o arquivo escolhido,
  /// valida a versão do formato e restaura as configurações da
  /// interface e os registros do calendário, com cada foto de volta
  /// no bloco/data do seu dia. Arquivo inválido ou com versão
  /// desconhecida é recusado sem tocar nos dados atuais. Cancelar
  /// não faz nada.
  Future<void> _importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: t('importBackup', _languageCode),
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes ??
          (file.path == null ? null : await File(file.path!).readAsBytes());
      if (bytes == null) {
        _showBackupMessage('backupInvalid');
        return;
      }
      final data = BackupData.parse(utf8.decode(bytes));
      final photosDir = await _backupService.photosDirectory();
      final sightings = await _backupService.restorePhotos(data, photosDir);
      await _sightingStore.saveAll(sightings);
      setState(() => _reminderData = data.reminders);
      await _reminderStore.save(data.reminders);
      await _changeLanguage(data.settings.languageCode);
      await _changeInterface(data.settings.interfaceStyle);
      await _changeFontSize(data.settings.fontSize);
      await _changeHijriOffset(data.settings.hijriOffsetDays);
      await _changeLocation(data.settings.location);
      if (data.reminders.isNotEmpty) {
        // Lembretes restaurados voltam a tocar: pede a permissão de
        // notificações e reagenda alertas e lembretes importados.
        await _requestReminderPermission();
        await _notificationScheduler.rescheduleAll(
          data.reminders,
          languageCode: _languageCode,
          location: _location,
        );
      }
      if (mounted) setState(() => _sightingsVersion++);
      _showBackupMessage('backupImported');
    } on FormatException {
      _showBackupMessage('backupInvalid');
    } catch (_) {
      _showBackupMessage('backupInvalid');
    }
  }

  /// Uma aba da navegação inferior: ícone (28 px) + rótulo (14 px),
  /// na cor de acento do tema quando ativa e na cor de aba inativa
  /// quando não está. Tamanhos maiores (Allyson, 2026-12-11); as abas
  /// continuam juntas, com só ~10 px entre elas, cabendo numa tela
  /// de 390 px.
  Widget _navItem({
    required Widget icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    required Color selectedColor,
    required Color unselectedColor,
  }) {
    final color = selected ? selectedColor : unselectedColor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTheme(
            data: IconThemeData(color: color, size: 28),
            child: icon,
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontFamily: selected ? 'serif' : null,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                letterSpacing: -0.3,
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = appPaletteFor(_interfaceStyle);
    final theme = buildAppTheme(
      _interfaceStyle,
      fontScale: fontScaleForSize(_fontSize),
    );

    final screens = [
      HomeScreen(
        languageCode: _languageCode,
        onLanguageChanged: _changeLanguage,
        location: _location,
        onLocationChanged: _changeLocation,
        // Nos temas claros a caligrafia fica preta (Allyson,
        // 2026-12-11); nos escuros, null mantém o dourado do PNG.
        calligraphyColor: palette.calligraphyColor,
        // As datas da seção "Datas das fases" seguem o calendário
        // escolhido em Configurações (Allyson, 2026-12-11).
        calendarType: _calendarType,
        hijriOffsetDays: _hijriOffsetDays,
      ),
      CalendarScreen(
        languageCode: _languageCode,
        // Nos temas claros a caligrafia fica preta (Allyson,
        // 2026-12-11); nos escuros, null mantém o dourado do PNG.
        calligraphyColor: palette.calligraphyColor,
        sightingsVersion: _sightingsVersion,
        calendarType: _calendarType,
        hijriOffsetDays: _hijriOffsetDays,
        // O catálogo de fases do mês usa o dia local do local de
        // observação, como a lista da tela inicial.
        longitude: calculationLongitude(_location),
        latitude: _location.isUnknown ? 0 : _location.latitude,
        countryCode: _location.isUnknown ? null : _location.countryCode,
      ),
      MapScreen(
        languageCode: _languageCode,
        location: _location,
        calligraphyColor: palette.calligraphyColor,
        hijriOffsetDays: _hijriOffsetDays,
      ),
      SettingsScreen(
        languageCode: _languageCode,
        onLanguageChanged: _changeLanguage,
        location: _location,
        onLocationChanged: _changeLocation,
        interfaceStyle: _interfaceStyle,
        onInterfaceChanged: _changeInterface,
        fontSize: _fontSize,
        onFontSizeChanged: _changeFontSize,
        calendarType: _calendarType,
        onCalendarTypeChanged: _changeCalendarType,
        hijriOffsetDays: _hijriOffsetDays,
        onHijriOffsetChanged: _changeHijriOffset,
        onImportBackup: _importBackup,
        onExportBackup: _exportBackup,
        phaseAlerts: _reminderData.phaseAlerts,
        onPhaseAlertsChanged: _changePhaseAlerts,
        reminders: _reminderData.reminders,
        onReminderCreated: _createReminder,
        onReminderDeleted: _deleteReminder,
        lastScheduleErrorOf: () =>
            _notificationScheduler.lastError?.diagnostic,
        exactAlarmsGranted: _exactAlarmsGranted,
        onRequestExactAlarms: _requestExactAlarms,
        onOpenAutostart: Platform.isAndroid
            ? () => openAutostartSettings()
            : null,
        calligraphyColor: palette.calligraphyColor,
      ),
    ];

    return MaterialApp(
      title: t('appTitle', _languageCode),
      theme: theme,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      navigatorKey: _navigatorKey,
      locale: Locale(_languageCode),
      supportedLocales:
          supportedLanguageCodes.map((code) => Locale(code)).toList(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Direção explícita: urdu e pashto usam escrita RTL como o
      // árabe e o persa, mas o pashto não está nos delegates de
      // localização do Flutter, então a direção não pode depender
      // só deles (Allyson, 2026-12-11).
      builder: (context, child) => Directionality(
        textDirection: isRtlLanguage(_languageCode)
            ? TextDirection.rtl
            : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      // Builder: o onTap da aba FAQ abre o pop-up com showDialog, que
      // precisa de um contexto ABAIXO do MaterialApp (com
      // MaterialLocalizations); o contexto do build do State fica
      // acima dele.
      home: Builder(
        builder: (context) => Scaffold(
          body: screens[_currentIndex],
          bottomNavigationBar: Container(
            key: const Key('bottomNav'),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(
                top: BorderSide(color: palette.accent.withOpacity(0.30)),
              ),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
            // Linha de abas feita à mão em vez do BottomNavigationBar
            // padrão: o padrão espalha as 5 abas por toda a largura
            // da tela, e o pedido (Allyson, 2026-12-11) é que elas
            // fiquem bem mais juntas, com só a distância de quatro
            // barras verticais ("||||") entre uma aba e a vizinha.
            // O FittedBox com scaleDown só entra em ação se as 5
            // abas não couberem na largura (ex.: fonte maior do
            // sistema): ele encolhe a linha inteira em vez de
            // estourar a tela; numa tela de 390 px com as fontes do
            // app, a linha cabe e o fator é 1.0, sem mudar nada.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _navItem(
                    icon: const Icon(Icons.nightlight_round_outlined),
                    label: t('home', _languageCode),
                    selected: _currentIndex == 0,
                    onTap: () => setState(() => _currentIndex = 0),
                    selectedColor: palette.accentBright,
                    unselectedColor: palette.unselectedNav,
                  ),
                  const SizedBox(width: kNavItemGap),
                  _navItem(
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: t('calendar', _languageCode),
                    selected: _currentIndex == 1,
                    onTap: () => setState(() => _currentIndex = 1),
                    selectedColor: palette.accentBright,
                    unselectedColor: palette.unselectedNav,
                  ),
                  const SizedBox(width: kNavItemGap),
                  _navItem(
                    icon: const Icon(Icons.map_outlined),
                    label: t('map', _languageCode),
                    selected: _currentIndex == 2,
                    onTap: () => setState(() => _currentIndex = 2),
                    selectedColor: palette.accentBright,
                    unselectedColor: palette.unselectedNav,
                  ),
                  const SizedBox(width: kNavItemGap),
                  _navItem(
                    // Cor sempre a de aba inativa: a aba FAQ nunca é a
                    // selecionada (abre o pop-up), então o rub el hizb
                    // não pode ficar com a cor da aba ativa.
                    icon: RubElHizbIcon(
                      size: 30,
                      color: palette.unselectedNav,
                    ),
                    label: t('faq', _languageCode),
                    selected: false,
                    // Aba FAQ: abre o pop-up de ajuda e NÃO troca de tela.
                    onTap: () => showFaqDialog(context, _languageCode),
                    selectedColor: palette.accentBright,
                    unselectedColor: palette.unselectedNav,
                  ),
                  const SizedBox(width: kNavItemGap),
                  _navItem(
                    icon: const Icon(Icons.settings_outlined),
                    label: t('settings', _languageCode),
                    selected: _currentIndex == 3,
                    onTap: () => setState(() => _currentIndex = 3),
                    selectedColor: palette.accentBright,
                    unselectedColor: palette.unselectedNav,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
