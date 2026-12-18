// Tela de configurações: seção "Interface" com "Selecionar interface"
// e "Idioma", e a localidade de observação.
//
// "Selecionar interface" abre a escolha de tema do app (Claro, Aqua,
// Alcorão Azul ou Preto — Alcorão Azul é o azul-marinho e dourado atual
// e o padrão); "Idioma" abre a lista dos 15 idiomas e muda o idioma do
// app inteiro ao escolher.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../data/locations.dart';
import '../l10n/strings.dart';
import '../models/calendar_type.dart';
import '../models/location.dart';
import '../models/reminder.dart';
import '../services/hijri_calendar.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/location_picker.dart';
import '../widgets/star_pattern_background.dart';

class SettingsScreen extends StatelessWidget {
  final String languageCode;
  final ValueChanged<String> onLanguageChanged;
  final AppLocation location;
  final ValueChanged<AppLocation> onLocationChanged;
  final String interfaceStyle;
  final ValueChanged<String> onInterfaceChanged;
  final double fontSize;
  final ValueChanged<double> onFontSizeChanged;
  final String calendarType;
  final ValueChanged<String> onCalendarTypeChanged;

  /// Ajuste "Cálculo da Hégira" (Allyson, 2026-12-13): -2..2 dias,
  /// padrão 0; positivo avança a data Hijri, negativo volta.
  final int hijriOffsetDays;
  final ValueChanged<int>? onHijriOffsetChanged;
  final VoidCallback onImportBackup;
  final VoidCallback onExportBackup;

  /// Alertas de fases da Lua escolhidos e lembretes do usuário
  /// (seção "Lembrete"; a ordem das seções é Interface, Calendário,
  /// Lembrete, Localização e Backup — Allyson, 2026-12-13). Os
  /// callbacks devolvem se a permissão de notificações foi concedida.
  final Set<String> phaseAlerts;
  final Future<ReminderScheduleOutcome> Function(Set<String>)?
      onPhaseAlertsChanged;
  final List<UserReminder> reminders;
  final Future<ReminderScheduleOutcome> Function(UserReminder)?
      onReminderCreated;
  final ValueChanged<UserReminder>? onReminderDeleted;

  /// Diagnóstico do último erro real de agendamento (etapa, código
  /// e mensagem da plataforma), ou null se deu certo. Lido na hora
  /// de mostrar, para o banner e a linha na seção Lembrete trazerem
  /// a causa de verdade em vez de só a recusa genérica.
  final String? Function()? lastScheduleErrorOf;

  /// Estado dos alarmes exatos (Allyson, 2026-12-14): sem eles o
  /// lembrete toca com o app aberto, mas o sistema pode atrasar a
  /// entrega com o app fechado. Null enquanto não se sabe; a linha
  /// só aparece quando o estado é conhecido e, se negado, o toque
  /// abre a página do sistema para permitir.
  final bool? exactAlarmsGranted;
  final VoidCallback? onRequestExactAlarms;

  /// Leva o usuário até a opção de início automático do aparelho
  /// (Allyson, 2026-12-14). Null fora do Android: a linha some.
  final VoidCallback? onOpenAutostart;
  final Color? calligraphyColor;

  const SettingsScreen({
    super.key,
    required this.languageCode,
    required this.onLanguageChanged,
    required this.location,
    required this.onLocationChanged,
    required this.interfaceStyle,
    required this.onInterfaceChanged,
    required this.fontSize,
    required this.onFontSizeChanged,
    required this.calendarType,
    required this.onCalendarTypeChanged,
    this.hijriOffsetDays = kHijriOffsetDefault,
    this.onHijriOffsetChanged,
    required this.onImportBackup,
    required this.onExportBackup,
    this.phaseAlerts = const {},
    this.onPhaseAlertsChanged,
    this.reminders = const [],
    this.onReminderCreated,
    this.onReminderDeleted,
    this.lastScheduleErrorOf,
    this.exactAlarmsGranted,
    this.onRequestExactAlarms,
    this.onOpenAutostart,
    this.calligraphyColor,
  });

  String _t(String key) => t(key, languageCode);

  /// Valor da barra do Cálculo da Hégira com sinal: -2, -1, 0, +1, +2.
  String _hijriOffsetLabel() {
    final value = clampHijriOffset(hijriOffsetDays);
    return value > 0 ? '+$value' : '$value';
  }

  String _locationLabel() {
    if (location.isUnknown) return _t('unknownLocation');
    if (languageCode == 'pt') {
      var countryPt = location.countryName;
      for (final country in allCountries) {
        if (country.code == location.countryCode) {
          countryPt = country.namePt;
          break;
        }
      }
      return location.labelPt(countryPt);
    }
    return location.label;
  }

  Future<void> _pickLocation(BuildContext context) async {
    final chosen = await showLocationPicker(context, languageCode);
    if (chosen != null) onLocationChanged(chosen);
  }

  Future<void> _pickInterface(BuildContext context) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('interfaceDialog'),
        title: Text(_t('selectInterface')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final value in allInterfaceThemes)
              RadioListTile<String>(
                title: Text(_t(interfaceThemeLabelKey(value))),
                value: value,
                groupValue: interfaceStyle,
                onChanged: (value) => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) onInterfaceChanged(chosen);
  }

  Future<void> _pickLanguage(BuildContext context) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('languageDialog'),
        title: Text(_t('language')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final code in supportedLanguageCodes)
                RadioListTile<String>(
                  title: Text(languageDisplayNames[code] ?? code),
                  value: code,
                  groupValue: languageCode,
                  onChanged: (value) => Navigator.of(context).pop(value),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null) onLanguageChanged(chosen);
  }

  Future<void> _pickCalendarType(BuildContext context) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('calendarTypeDialog'),
        title: Text(_t('type')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final value in allCalendarTypes)
              RadioListTile<String>(
                title: Text(_t(calendarTypeLabelKey(value))),
                value: value,
                groupValue: calendarType,
                onChanged: (value) => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
    if (chosen != null) onCalendarTypeChanged(chosen);
  }

  Widget _sectionDivider(BuildContext context, String labelKey) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Divider(color: theme.colorScheme.outline)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            _t(labelKey),
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 16.32),
          ),
        ),
        Expanded(child: Divider(color: theme.colorScheme.outline)),
      ],
    );
  }

  void _showMessage(BuildContext context, String key) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_t(key))),
    );
  }

  /// "Alerta de fases da Lua": o usuário marca quais das principais
  /// fases (até o Urjoon Al-Qadeem, com a conjunção) quer receber
  /// como notificação. Ativar uma fase pede a permissão de
  /// notificações; a escolha fica salva e entra no backup.
  Future<void> _pickPhaseAlerts(BuildContext context) async {
    final selected = Set<String>.of(phaseAlerts);
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          key: const Key('phaseAlertsDialog'),
          title: Text(_t('phaseAlerts')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final phaseKey in allMoonPhaseAlertKeys)
                  CheckboxListTile(
                    key: Key('phaseAlert-$phaseKey'),
                    title: Text(_t(phaseKey)),
                    subtitle: Text(_nextPhaseAlertLabel(phaseKey)),
                    value: selected.contains(phaseKey),
                    onChanged: (value) async {
                      if (value == null) return;
                      setDialogState(() {
                        if (value) {
                          selected.add(phaseKey);
                        } else {
                          selected.remove(phaseKey);
                        }
                      });
                      final outcome = await onPhaseAlertsChanged
                              ?.call(Set<String>.of(selected)) ??
                          ReminderScheduleOutcome.exact;
                      if (value && context.mounted) {
                        _showOutcomeMessage(context, outcome);
                      }
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(_t('close')),
            ),
          ],
        ),
      ),
    );
  }

  /// "Criar meu lembrete": data, hora e texto livre. Ao salvar, o
  /// app pede acesso às notificações e agenda o lembrete; ele fica
  /// salvo e entra no backup do usuário.
  Future<void> _createReminder(BuildContext context) async {
    final reminder = await showDialog<UserReminder>(
      context: context,
      builder: (context) => _CreateReminderDialog(languageCode: languageCode),
    );
    if (reminder == null || !context.mounted) return;
    final outcome = await onReminderCreated?.call(reminder) ??
        ReminderScheduleOutcome.exact;
    if (!context.mounted) return;
    _showOutcomeMessage(context, outcome, created: true);
  }

  String _reminderDateTimeLabel(UserReminder reminder) =>
      DateFormat.yMd(languageCode).add_jm().format(reminder.dateTime);

  /// Data/hora do próximo alerta da fase, mostrada no diálogo para
  /// o usuário saber quando a notificação vai tocar.
  String _nextPhaseAlertLabel(String phaseKey) {
    final occurrences = nextPhaseAlertOccurrences(
      phaseKey,
      from: DateTime.now(),
      longitude: calculationLongitude(location),
      count: 1,
    );
    if (occurrences.isEmpty) return '';
    return DateFormat.yMd(languageCode)
        .add_jm()
        .format(occurrences.first.toLocal());
  }

  /// Mensagem conforme o resultado do agendamento: exato não
  /// mostra nada ao ativar fase (mostra "criado" no lembrete novo);
  /// inexato avisa do possível atraso e do caminho para o horário
  /// exato; notificações desligadas orientam ativar; só a falha de
  /// verdade mostra a recusa.
  void _showOutcomeMessage(
    BuildContext context,
    ReminderScheduleOutcome outcome, {
    bool created = false,
  }) {
    switch (outcome) {
      case ReminderScheduleOutcome.exact:
        if (created) _showMessage(context, 'reminderCreated');
      case ReminderScheduleOutcome.inexact:
        _showMessage(context, 'reminderScheduledInexact');
      case ReminderScheduleOutcome.notificationPermissionDenied:
        _showMessage(context, 'reminderNotificationPermissionDenied');
      case ReminderScheduleOutcome.failed:
        final error = lastScheduleErrorOf?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error == null || error.isEmpty
                  ? _t('reminderScheduleFailed')
                  : '${_t('reminderScheduleFailed')}\n${_t('reminderLastError')}: $error',
            ),
            duration: const Duration(seconds: 10),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: StarPatternBackground(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              toolbarHeight: 116,
              centerTitle: true,
              pinned: false,
              floating: false,
              snap: false,
              title: Image.asset(
                'assets/images/calligraphy_header.png',
                key: const Key('calligraphyHeader'),
                height: 100,
                fit: BoxFit.contain,
                color: calligraphyColor,
                colorBlendMode: BlendMode.srcIn,
                semanticLabel: 'رؤية القمر — Al-Qamar Sighting',
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(height: 1, color: theme.colorScheme.outline),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              sliver: SliverList.list(
                children: [
                  // Divisor "Interface" e as opções abaixo dele.
                  _sectionDivider(context, 'interface'),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      key: const Key('selectInterfaceTile'),
                      leading: const Icon(Icons.grid_view_outlined, size: 19),
                      title: Text(_t('selectInterface')),
                      subtitle:
                          Text(_t(interfaceThemeLabelKey(interfaceStyle))),
                      trailing: Icon(Icons.keyboard_arrow_down,
                          size: 18, color: theme.colorScheme.primary),
                      onTap: () => _pickInterface(context),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      key: const Key('languageTile'),
                      leading: const Icon(Icons.language_outlined, size: 19),
                      title: Text(_t('language')),
                      subtitle: Text(
                          languageDisplayNames[languageCode] ?? languageCode),
                      trailing: Icon(Icons.keyboard_arrow_down,
                          size: 18, color: theme.colorScheme.primary),
                      onTap: () => _pickLanguage(context),
                    ),
                  ),
                  // Opção \"Fonte\" (Allyson, 2026-12-11): mesmo formato das
                  // demais (cartão + ListTile), com ícone \"Aa\", título \"Fonte\"
                  // e subtítulo \"tamanho\", e uma barra deslizante logo abaixo
                  // para ajustar o tamanho da fonte do app, de 12 até o limite
                  // de 18. O valor fica salvo e muda a fonte do app inteiro.
                  Card(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          key: const Key('fontTile'),
                          leading: Text(
                            'Aa',
                            style: TextStyle(
                              fontFamily: 'serif',
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          title: Text(_t('font')),
                          subtitle: Text(_t('fontSize')),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Slider(
                                  key: const Key('fontSizeSlider'),
                                  value: fontSize,
                                  min: kFontSizeMin,
                                  max: kFontSizeMax,
                                  divisions: 6,
                                  label: fontSize.round().toString(),
                                  onChanged: onFontSizeChanged,
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                child: Text(
                                  fontSize.round().toString(),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.tertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Divisor "Calendário" (Allyson, 2026-12-13): logo
                  // depois de Interface e antes de Lembrete, no local
                  // marcado de azul no print. O campo inteiro que
                  // ficava em Interface (marcado de vermelho) veio
                  // para cá, agora só com o título "Tipo", sem o texto
                  // "Calendário" e sem subtítulo; o valor atual fica à
                  // direita e ao tocar abre Gregoriano, Hijrah e Persa.
                  _sectionDivider(context, 'calendar'),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      key: const Key('calendarTypeTile'),
                      leading:
                          const Icon(Icons.calendar_month_outlined, size: 19),
                      title: Text(_t('type')),
                      trailing: Text(
                        _t(calendarTypeLabelKey(calendarType)),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      onTap: () => _pickCalendarType(context),
                    ),
                  ),
                  // Opção "Cálculo da Hégira" (Allyson, 2026-12-13),
                  // abaixo de Tipo, mesmo formato da Fonte (cartão +
                  // ListTile + barra deslizante): subtítulo "Diminua ou
                  // aumente os dias" e barra com as opções -2, -1, 0,
                  // 1, 2 nessa ordem, padrão 0. Cada passo aumenta ou
                  // diminui os dias do calendário da Hégira: positivo
                  // avança a data Hijri mostrada, negativo volta.
                  Card(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          key: const Key('hijriCalculationTile'),
                          leading:
                              const Icon(Icons.calculate_outlined, size: 19),
                          title: Text(_t('hijriCalculation')),
                          subtitle: Text(_t('hijriCalculationSubtitle')),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Slider(
                                  key: const Key('hijriOffsetSlider'),
                                  value: clampHijriOffset(hijriOffsetDays)
                                      .toDouble(),
                                  min: kHijriOffsetMin.toDouble(),
                                  max: kHijriOffsetMax.toDouble(),
                                  divisions: kHijriOffsetMax - kHijriOffsetMin,
                                  label: _hijriOffsetLabel(),
                                  onChanged: (value) =>
                                      onHijriOffsetChanged?.call(
                                    clampHijriOffset(value.round()),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 28,
                                child: Text(
                                  _hijriOffsetLabel(),
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.tertiary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Divisor "Lembrete" (Allyson, 2026-12-11): depois de
                  // Calendário. "Alerta de fases da Lua" deixa o usuário
                  // escolher as principais fases (até o Urjoon Al-Qadeem)
                  // para receber notificação; "Criar meu lembrete" deixa
                  // escolher data e hora e escrever o que quiser, pedindo
                  // acesso às notificações. Os dois ficam salvos e entram
                  // no backup do usuário.
                  _sectionDivider(context, 'reminder'),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      key: const Key('phaseAlertsTile'),
                      leading: const Icon(Icons.notifications_active_outlined,
                          size: 19),
                      title: Text(_t('phaseAlerts')),
                      subtitle: Text(_t('chooseMoonPhases')),
                      trailing: phaseAlerts.isEmpty
                          ? Icon(Icons.keyboard_arrow_down,
                              size: 18, color: theme.colorScheme.primary)
                          : Text(
                              '${phaseAlerts.length}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                      onTap: () => _pickPhaseAlerts(context),
                    ),
                  ),
                  Card(
                    child: ListTile(
                      key: const Key('createReminderTile'),
                      leading: const Icon(Icons.alarm_add_outlined, size: 19),
                      title: Text(_t('createReminder')),
                      subtitle: Text(_t('createReminderSubtitle')),
                      trailing: Icon(Icons.keyboard_arrow_down,
                          size: 18, color: theme.colorScheme.primary),
                      onTap: () => _createReminder(context),
                    ),
                  ),
                  if (exactAlarmsGranted != null)
                    Card(
                      child: ListTile(
                        key: const Key('exactAlarmsTile'),
                        leading: Icon(
                          exactAlarmsGranted!
                              ? Icons.alarm_on_outlined
                              : Icons.alarm_off_outlined,
                          size: 19,
                        ),
                        title: Text(_t('exactAlarms')),
                        subtitle: Text(
                          _t(exactAlarmsGranted!
                              ? 'exactAlarmsAllowed'
                              : 'exactAlarmsDenied'),
                        ),
                        trailing: exactAlarmsGranted!
                            ? null
                            : const Icon(Icons.chevron_right, size: 18),
                        onTap:
                            exactAlarmsGranted! ? null : onRequestExactAlarms,
                      ),
                    ),
                  if (onOpenAutostart != null)
                    Card(
                      child: ListTile(
                        key: const Key('autostartTile'),
                        leading:
                            const Icon(Icons.power_settings_new, size: 19),
                        title: Text(_t('autostart')),
                        subtitle: Text(_t('autostartSubtitle')),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: onOpenAutostart,
                      ),
                    ),
                  for (final reminder in [
                    ...reminders
                  ]..sort((a, b) => a.dateTime.compareTo(b.dateTime)))
                    Card(
                      child: ListTile(
                        key: Key('reminderTile-${reminder.id}'),
                        leading: const Icon(Icons.alarm_outlined, size: 19),
                        title: Text(reminder.text),
                        subtitle: Text(_reminderDateTimeLabel(reminder)),
                        trailing: IconButton(
                          key: Key('deleteReminder-${reminder.id}'),
                          icon: const Icon(Icons.delete_outline),
                          tooltip: _t('deleteReminder'),
                          onPressed: () => onReminderDeleted?.call(reminder),
                        ),
                      ),
                    ),
                  if (lastScheduleErrorOf?.call() case final error?
                      when error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '${_t('reminderLastError')}: $error',
                        key: const Key('reminderLastError'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 32),
                  Text(
                    _t('location'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.place_outlined, size: 19),
                      title: Text(_locationLabel()),
                      subtitle: Text(_t('chooseLocation')),
                      trailing: Icon(Icons.keyboard_arrow_down,
                          size: 18, color: theme.colorScheme.primary),
                      onTap: () => _pickLocation(context),
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Divisor "Backup" (Allyson, 2026-12-11): guarda as
                  // configurações da interface, os lembretes e as fotos do
                  // calendário, cada foto atrelada ao seu dia, para restaurar
                  // tudo na importação. Importar usa o ícone de seta para
                  // baixo entrando na bandeja; exportar, o de seta para cima
                  // saindo da caixa.
                  _sectionDivider(context, 'backup'),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      key: const Key('importBackupTile'),
                      leading: const Icon(Icons.download_outlined, size: 19),
                      title: Text(_t('importBackup')),
                      subtitle: Text(_t('backupSubtitle')),
                      trailing: Icon(Icons.keyboard_arrow_down,
                          size: 18, color: theme.colorScheme.primary),
                      onTap: onImportBackup,
                    ),
                  ),
                  Card(
                    child: ListTile(
                      key: const Key('exportBackupTile'),
                      leading: const Icon(Icons.upload_outlined, size: 19),
                      title: Text(_t('exportBackup')),
                      subtitle: Text(_t('backupSubtitle')),
                      trailing: Icon(Icons.keyboard_arrow_down,
                          size: 18, color: theme.colorScheme.primary),
                      onTap: onExportBackup,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Diálogo de "Criar meu lembrete": campo de texto livre, escolha de
/// data e de hora. Devolve o lembrete criado, ou null se cancelar.
class _CreateReminderDialog extends StatefulWidget {
  final String languageCode;

  const _CreateReminderDialog({required this.languageCode});

  @override
  State<_CreateReminderDialog> createState() => _CreateReminderDialogState();
}

class _CreateReminderDialogState extends State<_CreateReminderDialog> {
  final TextEditingController _textController = TextEditingController();
  late DateTime _selected;
  String? _errorKey;

  String _t(String key) => t(key, widget.languageCode);

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Hora padrão é a hora atual do sistema (Allyson, 2026-12-14:
    // às 09:04 o diálogo mostrava 10:04). Quem quiser outro horário
    // escolhe em "Escolher hora"; salvar sem mudar pede uma data e
    // hora futuras, como já acontecia com qualquer horário passado.
    _selected =
        DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selected,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selected = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _selected.hour,
        _selected.minute,
      );
      _errorKey = null;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selected),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selected = DateTime(
        _selected.year,
        _selected.month,
        _selected.day,
        picked.hour,
        picked.minute,
      );
      _errorKey = null;
    });
  }

  void _save() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      setState(() => _errorKey = 'reminderTextRequired');
      return;
    }
    if (!_selected.isAfter(DateTime.now())) {
      setState(() => _errorKey = 'reminderFutureRequired');
      return;
    }
    Navigator.of(context).pop(
      UserReminder(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        dateTime: _selected,
        text: text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('createReminderDialog'),
      title: Text(_t('createReminder')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('reminderTextField'),
              controller: _textController,
              decoration: InputDecoration(
                labelText: _t('reminderText'),
                hintText: _t('reminderTextHint'),
              ),
              minLines: 1,
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
            ListTile(
              key: const Key('reminderDateButton'),
              leading: const Icon(Icons.calendar_month),
              title: Text(_t('chooseDate')),
              subtitle: Text(
                DateFormat.yMd(widget.languageCode).format(_selected),
              ),
              onTap: _pickDate,
            ),
            ListTile(
              key: const Key('reminderTimeButton'),
              leading: const Icon(Icons.schedule),
              title: Text(_t('chooseTime')),
              subtitle: Text(
                DateFormat.jm(widget.languageCode).format(_selected),
              ),
              onTap: _pickTime,
            ),
            if (_errorKey != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _t(_errorKey!),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(_t('cancel')),
        ),
        TextButton(
          key: const Key('saveReminderButton'),
          onPressed: _save,
          child: Text(_t('saveReminder')),
        ),
      ],
    );
  }
}
