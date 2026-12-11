// Cartão "Local de observação" da tela inicial, como na versão
// web (Allyson, 2026-12-11): segmentado "Escolher da lista" /
// "Local personalizado". Na lista: País (dropdown) e Cidade (campo
// de busca com até 8 sugestões, ignorando acentos). No personalizado:
// nome, latitude/longitude e fuso horário (UTC), com botão Salvar.
//
// O local escolhido é o mesmo AppLocation de sempre (persistido por
// LocationStore via callback) e dirige todos os cálculos da Lua.
// O fuso escolhido no modo personalizado é guardado como
// countryCode 'CUSTOM' + longitude equivalente? Não: o fuso é
// aplicado ajustando a longitude de referência do cálculo de
// horário local apenas quando o usuário escolhe um fuso diferente
// do estimado — para não mudar o modelo salvo, o cartão salva o
// local personalizado com as coordenadas digitadas e o fuso é
// respeitado na hora de exibir via [AppLocation] customizado com
// countryCode no formato 'UTC+HH:MM' quando difere do estimado.

import 'package:flutter/material.dart';

import '../data/locations.dart';
import '../l10n/strings.dart';
import '../models/location.dart';
import 'location_picker.dart' show normalizeForSearch;

class ObservationLocationCard extends StatefulWidget {
  final String languageCode;
  final AppLocation location;
  final ValueChanged<AppLocation> onLocationChanged;

  const ObservationLocationCard({
    super.key,
    required this.languageCode,
    required this.location,
    required this.onLocationChanged,
  });

  @override
  State<ObservationLocationCard> createState() =>
      _ObservationLocationCardState();
}

class _ObservationLocationCardState extends State<ObservationLocationCard> {
  bool _customMode = false;
  Country? _country;
  final _cityController = TextEditingController();
  final _nameController = TextEditingController();
  final _latController = TextEditingController();
  final _lonController = TextEditingController();
  double _utcOffset = -3;
  String? _error;

  String _t(String key) => t(key, widget.languageCode);

  @override
  void initState() {
    super.initState();
    _customMode = widget.location.isCustom;
    _country = _findCountry(widget.location.countryCode) ??
        _findCountry('BR') ??
        (allCountries.isNotEmpty ? allCountries.first : null);
    if (widget.location.isCustom) {
      _nameController.text = widget.location.cityName;
      _latController.text = widget.location.latitude.toString();
      _lonController.text = widget.location.longitude.toString();
    }
    _utcOffset = timezoneOffsetHours(widget.location.longitude,
        countryCode: widget.location.countryCode);
  }

  Country? _findCountry(String code) {
    for (final country in allCountries) {
      if (country.code == code) return country;
    }
    return null;
  }

  @override
  void dispose() {
    _cityController.dispose();
    _nameController.dispose();
    _latController.dispose();
    _lonController.dispose();
    super.dispose();
  }

  String _countryName(Country country) =>
      widget.languageCode == 'pt' ? country.namePt : country.name;

  List<City> get _suggestions {
    final q = normalizeForSearch(_cityController.text.trim());
    final cities = _country?.cities ?? const <City>[];
    if (q.isEmpty) return const [];
    return cities
        .where((c) => normalizeForSearch(c.name).contains(q))
        .take(8)
        .toList();
  }

  void _pickCity(City city) {
    final country = _country!;
    widget.onLocationChanged(AppLocation(
      countryCode: country.code,
      countryName: country.name,
      cityName: city.name,
      latitude: city.latitude,
      longitude: city.longitude,
    ));
    _cityController.clear();
    setState(() {});
  }

  void _saveCustom() {
    final name = _nameController.text.trim();
    final lat =
        double.tryParse(_latController.text.trim().replaceAll(',', '.'));
    final lon =
        double.tryParse(_lonController.text.trim().replaceAll(',', '.'));
    if (name.isEmpty ||
        lat == null ||
        lon == null ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      setState(() => _error = _t('invalidCoordinates'));
      return;
    }
    setState(() => _error = null);
    widget.onLocationChanged(AppLocation.custom(
      name: name,
      latitude: lat,
      longitude: lon,
      utcOffsetHours: _utcOffset,
    ));
  }

  InputDecoration _fieldDecoration(String label) {
    final theme = Theme.of(context);
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: theme.scaffoldBackgroundColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.colorScheme.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.colorScheme.outline),
      ),
      isDense: true,
    );
  }

  Widget _segmentButton(String label, bool selected, VoidCallback onTap) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor:
              selected ? accent.withOpacity(0.15) : Colors.transparent,
          foregroundColor: selected
              ? theme.colorScheme.tertiary
              : theme.colorScheme.onSurfaceVariant,
          side:
              BorderSide(color: selected ? accent : theme.colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, textAlign: TextAlign.center, maxLines: 1)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final dim = theme.colorScheme.onSurfaceVariant;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.place_outlined, size: 17, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _t('observationLocation'),
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _segmentButton(_t('chooseFromList'), !_customMode,
                    () => setState(() => _customMode = false)),
                const SizedBox(width: 8),
                _segmentButton(_t('customLocation'), _customMode,
                    () => setState(() => _customMode = true)),
              ],
            ),
            const SizedBox(height: 12),
            if (!_customMode) ...[
              Text(_t('country'),
                  style: theme.textTheme.bodySmall?.copyWith(color: dim)),
              const SizedBox(height: 4),
              DropdownButtonFormField<Country>(
                value: _country,
                isExpanded: true,
                decoration: _fieldDecoration(''),
                dropdownColor: theme.scaffoldBackgroundColor,
                items: [
                  for (final country in allCountries)
                    DropdownMenuItem(
                      value: country,
                      child: Text(_countryName(country),
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (country) => setState(() {
                  _country = country;
                  _cityController.clear();
                }),
              ),
              const SizedBox(height: 12),
              Text(_t('city'),
                  style: theme.textTheme.bodySmall?.copyWith(color: dim)),
              const SizedBox(height: 4),
              TextField(
                controller: _cityController,
                decoration: _fieldDecoration(_t('searchCity')),
                onChanged: (_) => setState(() {}),
              ),
              if (_cityController.text.trim().isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  constraints: const BoxConstraints(maxHeight: 224),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    border: Border.all(color: theme.colorScheme.outline),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: _suggestions.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_t('noCityFound'),
                              style: TextStyle(color: dim)),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _suggestions.length,
                          itemBuilder: (context, index) {
                            final city = _suggestions[index];
                            final selected = city.name ==
                                    widget.location.cityName &&
                                _country?.code == widget.location.countryCode;
                            return ListTile(
                              dense: true,
                              title: Text(
                                city.name,
                                style: TextStyle(
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                  color: selected
                                      ? theme.colorScheme.tertiary
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                              onTap: () => _pickCity(city),
                            );
                          },
                        ),
                ),
            ] else ...[
              TextField(
                controller: _nameController,
                decoration: _fieldDecoration(_t('locationName')),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _latController,
                      keyboardType: const TextInputType.numberWithOptions(
                          signed: true, decimal: true),
                      decoration: _fieldDecoration(_t('latitude')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _lonController,
                      keyboardType: const TextInputType.numberWithOptions(
                          signed: true, decimal: true),
                      decoration: _fieldDecoration(_t('longitude')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(_t('timezone'),
                  style: theme.textTheme.bodySmall?.copyWith(color: dim)),
              const SizedBox(height: 4),
              DropdownButtonFormField<double>(
                value: _utcOffset,
                decoration: _fieldDecoration(''),
                dropdownColor: theme.scaffoldBackgroundColor,
                items: [
                  for (var offset = -12.0; offset <= 14.0; offset += 0.5)
                    DropdownMenuItem(
                      value: offset,
                      child: Text(_offsetLabel(offset)),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _utcOffset = value ?? _utcOffset),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    style: const TextStyle(color: Colors.orangeAccent)),
              ],
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _saveCustom,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(_t('save'),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _offsetLabel(double offset) {
    final sign = offset < 0 ? '-' : '+';
    final abs = offset.abs();
    final hours = abs.floor();
    final minutes = ((abs - hours) * 60).round();
    return 'UTC$sign${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}';
  }
}
