// Persistência dos registros de visualização em shared_preferences.
//
// Tudo fica salvo localmente no aparelho, como JSON, sob uma única chave.
// As fotos ficam no caminho devolvido pelo image_picker (galeria/câmera);
// aqui guardamos só o caminho, não copiamos o arquivo.

import 'package:shared_preferences/shared_preferences.dart';
import '../models/sighting.dart';

class SightingStore {
  static const String _key = 'sightings_v1';

  /// Carrega todos os registros salvos (lista vazia se não houver nenhum).
  Future<List<Sighting>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return <Sighting>[];
    try {
      return Sighting.decodeList(raw);
    } catch (_) {
      return <Sighting>[];
    }
  }

  /// Salva a lista completa de registros.
  Future<void> saveAll(List<Sighting> sightings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, Sighting.encodeList(sightings));
  }

  /// Busca o registro de um dia (ou null se o dia não foi marcado).
  Future<Sighting?> loadForDay(DateTime day) async {
    final all = await loadAll();
    final key = _dayKey(day);
    for (final s in all) {
      if (s.dayKey == key) return s;
    }
    return null;
  }

  /// Cria ou substitui o registro de um dia.
  Future<void> upsert(Sighting sighting) async {
    final all = await loadAll();
    final key = sighting.dayKey;
    all.removeWhere((s) => s.dayKey == key);
    all.add(sighting);
    await saveAll(all);
  }

  /// Remove o registro de um dia.
  Future<void> removeForDay(DateTime day) async {
    final all = await loadAll();
    final key = _dayKey(day);
    all.removeWhere((s) => s.dayKey == key);
    await saveAll(all);
  }

  static String _dayKey(DateTime day) =>
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';
}
