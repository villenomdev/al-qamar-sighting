// "Início automático" dos lembretes (Allyson, 2026-12-14): no
// HyperOS o lembrete não tocava com o app fechado porque o início
// automático estava desligado. Não existe API oficial do Android
// para essa opção, ela é do fabricante: o canal nativo
// (MainActivity) abre a tela de início automático do fabricante
// quando ela existe no aparelho e, senão, a página de informações
// do app, onde a opção também fica. O usuário marca ele mesmo;
// o app não consegue ligar nem ler esse estado.

import 'package:flutter/services.dart';

const MethodChannel _autostartChannel =
    MethodChannel('com.villenomdev.alqamarsighting/autostart');

/// Leva o usuário até a opção de início automático do aparelho.
/// Devolve true se abriu a tela do fabricante, false se caiu para
/// a página de informações do app ou se não deu para abrir nada.
Future<bool> openAutostartSettings() async {
  try {
    return await _autostartChannel.invokeMethod<bool>(
          'openAutostartSettings',
        ) ??
        false;
  } catch (_) {
    // Sem o canal nativo (outra plataforma): nada a abrir.
    return false;
  }
}
