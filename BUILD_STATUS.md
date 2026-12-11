# BUILD_STATUS — Al-Qamar Sighting

## 2026-12-10 — Botão "?" em rub el hizb com FAQ; 4ª aba "Configurações"
- `lib/main.dart`: navegação inferior ganhou a 4ª aba, "Configurações" (ícone de engrenagem, `BottomNavigationBarType.fixed`), abrindo a tela de configurações. O estilo de interface é persistido em SharedPreferences (`interface_style`): "Azul-marinho e dourado" (padrão, fontes 1.02) ou "Azul-marinho e dourado — texto maior" (fontes 1.15); `buildAppTextTheme()` ganhou o parâmetro opcional `fontScale` (padrão 1.02, então os testes antigos de escala não mudam).
- `lib/widgets/rub_el_hizb.dart` (novo): botão "?" dentro de um rub el hizb dourado (estrela islâmica de oito pontas: dois quadrados sobrepostos, um girado 45°). `lib/widgets/faq_dialog.dart` (novo): pop-up de FAQ com 6 seções curtas — fases da Lua, conjunção, hilal/avistamento, como funciona o mapa, critério Odeh 2006 e calendário/marcações — nos 8 idiomas (chaves faq* em `lib/l10n/strings.dart`).
- `lib/screens/home_screen.dart`: a engrenagem saiu da AppBar da tela inicial e deu lugar ao botão "?" em rub el hizb, que abre o FAQ. (Nota: no app Flutter não havia seletor de idioma no topo — isso era da versão web; o elemento do topo era a engrenagem de configurações.)
- `lib/screens/settings_screen.dart`: reestruturada — divisor "Interface" com as opções "Selecionar interface" (diálogo com os 2 estilos) e "Idioma" (diálogo com os 8 idiomas; ao escolher, o app inteiro muda de idioma); a seção de localidade foi mantida abaixo.
- `test/settings_faq_test.dart` (novo): 4 testes de widget — 4ª aba e seção Interface; botão "?" abre o FAQ com as 6 seções e fecha; troca de idioma nas Configurações muda o app inteiro (título "Settings", aba "Home"); escolha de interface passa a aparecer como atual.
  Total: 44 testes passando (40 anteriores + 4 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

Last updated: 2026-12-10 (America/Sao_Paulo). Status: **code complete and
`flutter analyze` clean under Flutter 3.24.5; 44 tests passing; APK NOT
built (hold in force).**

## What was verified (locally, this VM)

- `flutter pub get` with **Flutter 3.24.5** (Dart 3.5.4): resolves cleanly.
  The SDK lives at `~/workspace/.flutter-3.24`. Do not use the 3.35.7 SDK
  at `~/workspace/.flutter` with this pubspec (`intl ^0.19.0` conflict).
- `flutter analyze` with Flutter 3.24.5: **No issues found.**
- `flutter test`: **38 tests passed** (hijri_calendar, moon_calculator,
  odeh_visibility, location_store, world_borders, moon_phase_name,
  theme_font_scale, map_restore_framing).
- Moon math executed with the Dart VM and cross-checked:
  - Full Moon December 2026: **24 Dec 2026** (both engines; illumination
    0.999). Matches the expected date.
  - True conjunction December 2026: **9 Dec 2026 00:52 UTC** (solver);
    HilalMap print says 00:51 UTC — within 1 minute.
  - Recife 2026-12-10: Moonrise ~06:00, Moonset ~18:59 local
    (computed in UTC as 09:00 / 21:59).
  - Odeh zones, evening 9 Dec 2026 (spot-checked against the HilalMap
    print and timeanddate): Recife = may need optical aids; Tokyo =
    Moon has set (moonset 16:16 JST, sunset 16:27 JST); Cairo = Moon
    over the horizon, not visible; mid-Pacific (-10, -150) = easy.
  - Tabular Hijri anchors: 1 Muharram 1447 = 26 Jun 2025; 1 Muharram
    1448 = 16 Jun 2026; 1 Rajab 1448 = 10 Dec 2026.
- Location data (`lib/data/locations.dart`): 196 countries,
  **15,242 cities** (up to 100 per country, GeoNames cities1000,
  2026-12-10). 120 countries have exactly 100 cities; the 76 below
  100 list all their cities over 1,000 inhabitants. Per-country counts
  in `docs/city-counts.csv`; the below-100 list:
  | Country | Cities |
  | --- | ---: |
| Vatican City (VA) | 1 |
| Grenada (GD) | 8 |
| Nauru (NR) | 9 |
| Tuvalu (TV) | 9 |
| Bahrain (BH) | 12 |
| Monaco (MC) | 12 |
| Vanuatu (VU) | 12 |
| Barbados (BB) | 13 |
| Liechtenstein (LI) | 13 |
| San Marino (SM) | 13 |
| Fiji (FJ) | 14 |
| Andorra (AD) | 15 |
| Saint Kitts and Nevis (KN) | 16 |
| Dominica (DM) | 17 |
| Eritrea (ER) | 18 |
| Kiribati (KI) | 19 |
| Saint Vincent and the Grenadines (VC) | 19 |
| Antigua and Barbuda (AG) | 20 |
| Guyana (GY) | 21 |
| Palau (PW) | 22 |
| Solomon Islands (SB) | 22 |
| South Sudan (SS) | 23 |
| Tonga (TO) | 23 |
| Eswatini (SZ) | 24 |
| Seychelles (SC) | 24 |
| Sao Tome and Principe (ST) | 25 |
| Djibouti (DJ) | 26 |
| Equatorial Guinea (GQ) | 26 |
| Liberia (LR) | 26 |
| Marshall Islands (MH) | 26 |
| Trinidad and Tobago (TT) | 26 |
| Kuwait (KW) | 27 |
| Maldives (MV) | 29 |
| Bhutan (BT) | 30 |
| Suriname (SR) | 30 |
| Burundi (BI) | 31 |
| Samoa (WS) | 31 |
| Timor-Leste (TL) | 31 |
| Iceland (IS) | 33 |
| Saint Lucia (LC) | 35 |
| Togo (TG) | 35 |
| Bahamas (BS) | 36 |
| Malawi (MW) | 39 |
| Montenegro (ME) | 41 |
| Qatar (QA) | 41 |
| Oman (OM) | 45 |
| Brunei (BN) | 46 |
| Lesotho (LS) | 47 |
| Guinea-Bissau (GW) | 48 |
| Lebanon (LB) | 49 |
| Gabon (GA) | 50 |
| Central African Republic (CF) | 51 |
| Micronesia (FM) | 51 |
| Rwanda (RW) | 51 |
| Papua New Guinea (PG) | 52 |
| Congo (CG) | 59 |
| Zimbabwe (ZW) | 68 |
| Malta (MT) | 69 |
| Chad (TD) | 70 |
| Nepal (NP) | 72 |
| Niger (NE) | 73 |
| Somalia (SO) | 75 |
| Belize (BZ) | 79 |
| Namibia (NA) | 80 |
| Guinea (GN) | 83 |
| Mauritania (MR) | 84 |
| Sierra Leone (SL) | 85 |
| Benin (BJ) | 86 |
| Taiwan (TW) | 88 |
| Sri Lanka (LK) | 89 |
| Comoros (KM) | 93 |
| Laos (LA) | 93 |
| Mozambique (MZ) | 93 |
| Mali (ML) | 94 |
| Zambia (ZM) | 97 |
| Tajikistan (TJ) | 99 |
- Custom location: save/load round-trip tested (name + lat/lon persist
  in SharedPreferences and load back as the selected location).
- World borders (`lib/data/world_borders.dart`): 674 rings, 6,393
  points (Douglas-Peucker 0.5 deg from Natural Earth-style polygons);
  tested for closed rings and in-range coordinates.
- `docs/map-example.png` regenerated with Python/matplotlib and visually
  inspected (2400x1440, navy/gold Odeh map for Rajab 1448, evening
  9 Dec 2026, conjunction 00:52 UTC, six-zone legend, gold star on
  Recife): land in steel blue, zones translucent (alpha 0.62) so the
  map shows through, country borders in gold on top. Zone counts:
  easy 227, mayNeed 408, opticalOnly 418, overHorizon 465, moonSet 426,
  beforeConjunction 648 cells (unchanged from the previous version —
  only the rendering changed).
- `dart format lib/ test/`: applied.

## What changed in this round (2026-12-10, evening)

1. Cities per country raised from 3–5 to **up to 100** (GeoNames
   cities1000, top 100 by population; capital always first and always
   kept). City names now use GeoNames spelling when it matches the
   hand-written name after accent stripping (e.g. "Brasília",
   "São Paulo", "Zürich") and keep the English exonym otherwise
   (e.g. "Moscow", "Washington, D.C.").
2. **Custom location**: the picker now has an "Enter coordinates"
   button (also reachable from settings via the same picker). The user
   types a place name, latitude (-90..90) and longitude (-180..180);
   it is saved, shown as the selected location (name only, no country)
   and drives all Moon data. Invalid input shows an error in all 8
   languages.
3. **Map appearance**: the painter now draws, in order, the navy ocean,
   land filled steel blue (real country polygons), the visibility zones
   at 0.62 opacity, the graticule, and the country borders in gold on
   top. The rough `continentOutlines` in `odeh_visibility.dart` were
   removed. The example PNG was regenerated in the same style.
4. **Calendar**: each day's Moon is now inside a gold block (gold
   border, navy fill, rounded corners).
5. `flutter_map` / `latlong2` / `permission_handler` were already
   removed in the previous round; the map screen uses no map tiles.
   `path_provider` remains for the PNG download.
6. 8 new strings in all 8 languages (custom location, coordinates,
   validation message, save). Total tests went from 12 to 17.

## What was NOT verified

- **No APK was built, locally or in CI.** On 2026-12-10 at 13:37 Allyson
  asked that no APK build be sent to GitHub for now, because he still
  wants to make changes — nothing is to be sent or compiled until he
  releases it. So `flutter build apk` was deliberately **not** run.
- Nothing was pushed to GitHub (push is blocked by a 403 — the repo is
  not in the GitHub App installation; install link:
  https://github.com/apps/meta-muse-ai/installations/new).
- The GitHub Actions workflow (`.github/workflows/build-apk.yml`) has
  **not** been executed. It runs `flutter analyze` + `flutter build apk
  --release` on push to `main` with Flutter 3.24.x and Java 17.
- The app has not been run on a device or emulator (no Android SDK
  beyond the Flutter bundle was installed here, and no emulator exists
  on this VM). UI behaviour (camera/gallery, GPS, picker dialogs, map
  rendering, PNG download) is untested at runtime.
- The `android/` scaffold was generated with `flutter create`
  (Flutter 3.24.5) and the `applicationId` set to
  `com.villenomdev.alqamarsighting`. It has not been compiled.

## Known version constraints

- Flutter 3.24.x is pinned by the workflow, and the code is now
  compatible with it. **Do not** use Flutter 3.35.x with this pubspec
  as-is: `flutter_localizations` in 3.35 pins `intl 0.20.2`, which
  conflicts with the declared `intl ^0.19.0` (`flutter pub get` fails).
  To move to Flutter 3.35+, bump `intl` to `^0.20.2` **and** the
  workflow to `3.35.x` together, and re-check `withOpacity` /
  `CardTheme` deprecations.
- The timezone shown for a selected city is a longitude approximation
  (see `lib/models/location.dart`); it can be off by up to ~1 hour near
  borders and during daylight saving.
- The Odeh 2006 map is an approximation (low-precision Meeus engine,
  ±~1° on zone boundaries); the UI says so.
- `android/app/build.gradle` is Groovy (the Flutter 3.24 template),
  not Kotlin DSL (`.kts` arrived in later Flutter templates).

## Changes 2026-12-10 (evening, parts 1–4, at Allyson's request)

- **Home arrows aligned** (`lib/screens/home_screen.dart`): the Moon is
  now in the middle, flanked by the moonrise column (left) and the
  moonset column (right). Both side columns have an identical fixed
  height (64 px gold circle + 8 px gap + 28 px time + 40 px label),
  so the two arrow circles sit on exactly the same vertical level,
  with times and labels aligned below them. Root cause of the old
  misalignment: the Row's default centre alignment combined with
  different column heights (hint text wrapping differently).
- **Calendar blocks bigger** (`lib/screens/calendar_screen.dart`):
  medium-size day blocks — 10 px spacing between blocks, 12 px grid
  padding, `childAspectRatio: 0.68` (taller cells), Moon sized to the
  cell (28–40 px via LayoutBuilder), gold block border 2 px. 7 columns
  kept; a 6-row month fits on screen without excessive scrolling.
- **Light map style** (`lib/screens/map_screen.dart`,
  `lib/data/world_borders.dart`): only the world map itself changed
  to the HilalMap-print style — pale-blue ocean (#BFE3F0), cream land
  (#FFF6DB), dark-charcoal borders (#374151), dark graticule, zones
  translucent (0.62) in the same colours (green / light green / amber
  / grey / pale blue). The rest of the app stays navy and gold.
  `docs/map-example.png` was regenerated in the same light style from
  the app's own computed grid (Rajab 1448, evening 9 Dec 2026;
  conjunction 00:47 UTC per the engine, print says 00:51 UTC — within
  the solver's tolerance). Zone counts: easy 227, mayNeed 408,
  opticalOnly 418, overHorizon 465, moonSet 426, beforeConjunction
  648. Render verified by pixel sampling (Recife = mayNeed, mid-
  Pacific = easy, London/Tokyo = Moon has set, Sydney/Cairo = over
  the horizon).
- **Map framing, no looping** (`lib/screens/map_screen.dart`): the map
  is a single CustomPaint equirectangular drawing — it never used
  flutter_map, so there are no world copies to disable. The map is
  now wrapped in an `InteractiveViewer` (`boundaryMargin: EdgeInsets.
  zero`, `minScale: 1.0`, `maxScale: 4.0`): the whole world is visible
  in the initial framing, zoom and drag still work, but panning is
  limited to the world bounds and cannot wrap to the other side.
  (Note: the looping video Allyson sent shows the *web* version's
  interactive map, not this Flutter screen.)

- **Mapa maior + fontes 2% maiores** (`lib/screens/map_screen.dart`,
  `lib/main.dart`, `lib/screens/home_screen.dart`,
  `test/theme_font_scale_test.dart`):
  - Quadro do mapa agora ocupa a largura total da tela (sem o padding
    lateral de 16 px) e usa proporção 1.5 em vez de 2.0: numa tela de
    390 px de largura o mapa tem 260 px de altura (era 179 px), ou
    seja, bem mais alto e ocupando boa parte da tela. O enquadramento
    inicial continua mostrando o mundo todo e o zoom/arrastar do
    `InteractiveViewer` continuam limitados às bordas, sem looping.
    Trade-off documentado no código: a proporção 1.5 estica a
    projeção equiretangular na vertical em ~33% (2.0 / 1.5); as zonas
    e as posições relativas não mudam. O PNG de exemplo
    (`docs/map-example.png`) não foi regenerado — continua no estilo
    claro 2:1, pois o gerador não está no repositório.
  - Fontes de todo o app 2% maiores: `kFontScale = 1.02` e
    `buildAppTextTheme()` em `lib/main.dart` multiplicam por 1.02
    todos os 15 tamanhos do TextTheme (ex.: bodyMedium 14 -> 14.28,
    titleLarge 22 -> 22.44), mantendo cores e pesos. Nenhum widget
    usa `fontSize` explícito, então o tema escala todo o texto
    (início, calendário, mapa, configurações). As caixas de altura
    fixa da tela inicial (hora/rótulo do nascer/pôr) ganharam 2 px de
    folga (28 -> 30, 40 -> 42) para o texto maior não cortar.
  - Verificação: `flutter analyze` sem problemas; `flutter test`:
    **20 testes passando** (17 anteriores + 3 novos em
    `test/theme_font_scale_test.dart`, que conferem o fator 1.02, os
    tamanhos e as cores/pesos). Nenhum APK construído, nada enviado
    ao GitHub (pausa em vigor).

## Altura do mapa reduzida até a linha vermelha (2026-12-10, noite)

Allyson mandou um print do mapa com uma linha vermelha horizontal a
~50°N e pediu para diminuir a altura do mapa até ali. Correção do
pedido: NÃO é para cortar o mapa — o mundo inteiro continua visível,
sem remover o Ártico nem nenhuma latitude; só a altura do quadro
diminui, comprimindo o mapa verticalmente.
- `lib/screens/map_screen.dart`: `AspectRatio` de 1.75 para **2.25**.
  A linha vermelha passa a ~50°N, ou seja, a ~22% da altura do mapa,
  então o quadro ficou ~22% mais baixo: numa tela de 390 px de
  largura, ~173 px de altura (era ~223 px com 1.75). O enquadramento
  inicial continua mostrando o mundo todo, e o zoom/arrastar do
  `InteractiveViewer` continuam limitados às bordas, sem looping.
- Verificação: `dart analyze lib/screens/map_screen.dart` (Flutter
  3.24.5, em `~/workspace/.flutter-3.24/flutter/bin/dart`): **No
  issues found!** `dart format`: 0 mudanças. Nenhum APK construído,
  nada enviado ao GitHub (pausa em vigor).

## Altura do mapa: +30% (2026-12-10, 18:08)

- A pedido de Allyson, a altura do quadro do mapa aumentou mais 30%:
  proporção 1.875 → 1.44, ~271 px de altura numa tela de 390 px
  (era ~208 px; 208 × 1,3 = 270,4). O mundo inteiro continua visível,
  nada cortado, zoom/arrastar limitados às bordas, sem looping.
- Verificação: `dart analyze lib/screens/map_screen.dart` (Flutter
  3.24.5): **No issues found!** Nenhum APK construído, nada enviado
  ao GitHub (pausa em vigor).

## Altura do mapa: mais +60% (2026-12-10, 18:46)

- A pedido de Allyson, a altura do quadro do mapa aumentou mais 60%:
  proporção 0.9 → 0.56, ~694 px de altura numa tela de 390 px
  (era ~434 px; 434 × 1,6 = 694,4). O mundo inteiro continua visível,
  nada cortado, zoom/arrastar limitados às bordas, sem looping.
- Verificação: `dart analyze lib/screens/map_screen.dart` (Flutter
  3.24.5): **No issues found!** Nenhum APK construído, nada enviado
  ao GitHub (pausa em vigor).

## Altura do mapa: -60% (2026-12-10, 18:47)

- A pedido de Allyson, a altura do quadro do mapa diminuiu 60%:
  proporção 0.56 → 1.4, ~278 px de altura numa tela de 390 px
  (era ~694 px; 694 × 0,4 = 277,6). O mundo inteiro continua visível,
  nada cortado, zoom/arrastar limitados às bordas, sem looping.
- Verificação: `dart analyze lib/screens/map_screen.dart` (Flutter
  3.24.5): **No issues found!** Nenhum APK construído, nada enviado
  ao GitHub (pausa em vigor).

## Altura do mapa: +40% (2026-12-10, 18:48)

- A pedido de Allyson, a altura do quadro do mapa aumentou 40%:
  proporção 1.4 → 1.0, ~390 px de altura numa tela de 390 px
  (era ~278 px; 278 × 1,4 = 389,2). O mundo inteiro continua visível,
  nada cortado, zoom/arrastar limitados às bordas, sem looping.
- Verificação: `dart analyze lib/screens/map_screen.dart` (Flutter
  3.24.5): **No issues found!** Nenhum APK construído, nada enviado
  ao GitHub (pausa em vigor).
- Botão de tela cheia no mapa (2026-12-10, 18:53): o mapa ganhou três
  botões redondos à direita — aproximar (+), afastar (−) e tela cheia
  (o terceiro botão, no lugar do enquadramento/restaurar). Ao tocar
  em tela cheia, o mapa abre numa página em tela cheia, enquadrado à
  tela do celular (proporção 2:1 da projeção equiretangular, mundo
  inteiro visível), com os mesmos botões de zoom; lá, o terceiro botão
  (e o X da barra) sai da tela cheia. O pintor do mapa e a grade Odeh
  não foram tocados; zoom/arrastar continuam limitados às bordas, sem
  looping. Novas strings `zoomIn`, `zoomOut`, `fullscreen` e
  `exitFullscreen` nos 8 idiomas.
- Verificação: `dart analyze lib/screens/map_screen.dart
  lib/l10n/strings.dart` (Flutter 3.24.5): **No issues found!**
  `dart format`: 0 mudanças. `flutter test`: 20 testes passaram.
  Nenhum APK construído, nada enviado ao GitHub (pausa em vigor).

## Correção do botão de tela cheia, proporção 2:1 e desempenho do mapa (2026-12-10, 19:10)

- Allyson avisou que o terceiro botão (tela cheia) não fazia nada ao
  tocar e pediu o ícone de expandir com quatro cantos em L grossos.
  Causa raiz encontrada nos testes: o `CustomPaint` do mapa não tinha
  filho nem tamanho, então media 0×0 — o desenho do mapa era só a
  borda (4×4 px) e o `InteractiveViewer` também media 4×4, ou seja,
  o mapa estava invisível e os gestos de zoom/arrastar quase não
  funcionavam. Corrigido com `Positioned.fill` no `InteractiveViewer`
  e `SizedBox.expand` como filho de cada `CustomPaint`: o mapa agora
  preenche o quadro de verdade. Também foi removida a margem negativa
  de -16 px do mapa (estourava asserção em modo debug) — o quadro
  continua de largura total porque a rolagem perdeu o padding
  horizontal e cada bloco traz o seu próprio.
- Ícone novo: `_FullscreenCornersIcon`, desenhado à mão com quatro
  cantos em L grossos e arredondados como no desenho enviado (e a
  variante com os cantos para dentro, para sair da tela cheia).
- Proporção: o mapa normal voltou para a proporção natural 2:1
  (estava em 1.0, esticado 2× na vertical — a distorção que Allyson
  reclamou na tela cheia). A tela cheia já era 2:1 e ganhou fundo
  azul-marinho explícito no espaço que sobra (letterbox), sem esticar.
- Tela cheia em paisagem: `_FullscreenMapPage` virou `StatefulWidget`;
  ao abrir, trava a tela em paisagem com
  `SystemChrome.setPreferredOrientations`; ao sair — pelo X, pelo
  botão de sair ou pelo botão de voltar do sistema — o `dispose`
  restaura o retrato.
- Desempenho do mapa (fluidez, não a tela em geral): o desenho foi
  dividido em três camadas — base estática (oceano, continentes,
  grade; pintada uma só vez, `shouldRepaint` sempre falso), zonas
  Odeh (agora agrupadas em um `Path` por zona: 6 chamadas de desenho
  em vez de 2.592 `drawRect`, só repinta quando a grade muda) e
  camada de cima (fronteiras + estrela; só repinta quando o local
  muda). Todas com `isComplex: true, willChange: false` e
  `RepaintBoundary`, então zoom e arrastar só recompõem as camadas
  rasterizadas, sem repintar nada. A grade Odeh já era calculada só
  sob demanda num isolate (`compute` em `_generate`), nunca por
  frame — confirmado, sem mudança.
- Controles em tela de 390 px: mês e ano passaram para duas linhas, o
  seletor de critério ganhou `Flexible` e os botões Criar mapa/Mês
  atual passaram para `Wrap` — nada mais estoura para fora do cartão
  (antes: 39 px, 15 px e 120 px de estouro).
- Verificação: `dart analyze` do projeto inteiro (Flutter 3.24.5):
  **No issues found!** `flutter test`: **25 testes passaram**
  (20 anteriores + 5 novos em `test/map_fullscreen_button_test.dart`:
  proporção 2:1 do mapa normal e da tela cheia, abrir/sair da tela
  cheia, trava de paisagem e volta ao retrato, e zoom). Nenhum APK
  construído, nada enviado ao GitHub (pausa em vigor).

## Next step

When Allyson releases the hold: push to `main` on
`https://github.com/villenomdev/al-qamar-sighting` (push is currently
blocked by a 403 — the repo is not in the GitHub App installation) and
let the Actions workflow build `app-release.apk`. Do **not** build or
push an APK before he says so.

## 2026-12-10 — Regra de fase: Lua Nova só no dia da conjunção
- `lib/moon/moon_phase.dart`: `moonPhaseNameKey` agora devolve `newMoon`
  só com idade < 1 dia; de 1 dia até o primeiro quarto (idade 7,38 dias)
  devolve `waxingCrescent` (Hilal). Antes, Lua Nova cobria idades até
  1,85 dias, então em 10/12/2026 (idade ~1,5 dias, hilal já visível) o
  app mostrava "Lua Nova" por engano. A Lua velha (urjoon) vai até a
  conjunção. Datas de primeiro quarto (16/12), Lua cheia (24/12) e
  último quarto (31/12) não mudaram.
- `lib/l10n/strings.dart`: nova chave `waxingCrescent` nos 8 idiomas.
- Novo `test/moon_phase_name_test.dart` (4 testes). Total: 29 testes
  passando; `dart analyze` sem problemas. Nada enviado ao GitHub,
  nenhum APK construído (pausa de 13:37 continua valendo).

## 2026-12-10 — Linha "Datas das fases": "Lua nova (hilal)" virou "Crescente (hilal)"
- `lib/moon/moon_phase.dart`: `upcomingLunarEvents` agora usa a chave
  `waxingCrescent` com a data do novo `nextHilal` (conjunção + 1 dia,
  quando o hilal já é visível). A linha "Conjunção" continua com a data
  da conjunção em si; as demais linhas não mudaram. A chave `newMoon`
  e o texto "Lua nova (hilal)" foram mantidos, pois seguem usados pelo
  nome da fase atual no dia da conjunção (`moonPhaseNameKey`).
- Verificado: para a conjunção de janeiro de 2027, a "Conjunção" fica
  em 7 de janeiro e a "Crescente (hilal)" em 8 de janeiro (fuso de
  Recife). Total: 30 testes passando; `dart analyze` sem problemas.
  Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37
  continua valendo).

## 2026-12-10 — Tela cheia removida; voltou o botão de restaurar enquadramento
- `lib/screens/map_screen.dart`: removidos o botão de tela cheia, a
  página `_FullscreenMapPage`, a trava de orientação em paisagem
  (`SystemChrome.setPreferredOrientations`, import `services.dart`
  removido) e o ícone de cantos em L (`_FullscreenCornersIcon` /
  `_FullscreenCornersPainter`). O terceiro botão voltou a ser o
  anterior: ícone `Icons.zoom_out_map` (setas diagonais, uma para
  cima e para a direita e a outra para baixo e para a esquerda), que
  zera a transformação do InteractiveViewer (`_resetView`) e tira o
  mapa do zoom, voltando ao enquadramento completo do mundo todo.
  Os botões de zoom + e − continuam. O desenho em 3 camadas e a
  proporção natural 2:1 do mapa não mudaram.
- `lib/l10n/strings.dart`: chaves `fullscreen` e `exitFullscreen`
  removidas; nova chave `restoreFraming` nos 8 idiomas.
- `test/map_fullscreen_button_test.dart` removido; novo
  `test/map_restore_framing_test.dart` (4 testes: proporção 2:1,
  zoom, restaurar volta a 1×, e nada de tela cheia restante).
  Total: 30 testes passando; `dart analyze` sem problemas.
  Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37
  continua valendo).

## 2026-12-10 — "Início do mês (previsto)" virou "Início do próximo mês (previsto)"; data sem dia da semana
- `lib/l10n/strings.dart`: chave `monthStart` renomeada nos 8 idiomas para "Início do próximo mês (previsto)" (pt), "Inicio del próximo mes (previsto)" (es), "Inizio del prossimo mese (previsto)" (it), "Next month start (expected)" (en), "Début du mois prochain (prévu)" (fr), "Beginn des nächsten Monats (voraussichtlich)" (de), "بداية الشهر القادم (متوقعة)" (ar), "آغاز ماه آینده (پیش‌بینی‌شده)" (fa).
- `lib/screens/home_screen.dart`: o intervalo de dois dias já usava `DateFormat.MMMd` (sem dia da semana) e continua mostrando só a data, "8/9 de jan.", ao contrário das outras linhas; comentário atualizado com a regra.
- `lib/moon/moon_phase.dart`: só comentários atualizados com o nome novo; as datas não mudaram.
- `test/month_start_label_test.dart` novo: teste de widget que abre a tela inicial em português e confirma o rótulo novo e a data "8/9 de jan." sem "sex.".
  Total: 38 testes passando; `dart analyze` sem problemas.
  Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

## 2026-12-10 — Regra da fase lunar alinhada ao fuso do local de observação
- `lib/moon/moon_phase.dart`: `moonPhaseNameKey`, `nextConjunction`,
  `nextHilal` e `upcomingLunarEvents` ganharam o parâmetro opcional
  `longitude` (do local selecionado). Com longitude, o dia da
  conjunção é o dia do calendário LOCAL do instante da conjunção
  VERDADEIRA (elongação 0, resolvida pelo motor Meeus em
  `MoonCalculator.trueConjunctionNear`), igual à versão web: perto da
  conjunção (elongação até 22,5°) o dia local decide — o dia local da
  conjunção é Lua Nova, o dia local anterior ainda é urjoon e o dia
  local seguinte já é Crescente (Hilal). Sem longitude, mantém o
  comportamento antigo (idade média em UTC). A conjunção verdadeira
  é necessária porque a média pode estar ~10 h longe dela (dez/2026:
  média 9/12 10:42 UTC, verdadeira 9/12 00:47 UTC pelo motor, 00:52
  UTC nas tabelas astronômicas) — em Recife (-03) a verdadeira cai em
  8/12 às 21h51, então 8/12 é Lua Nova e 9 e 10/12 já são Crescente;
  antes, o dia 9 aparecia como Lua Nova por engano. O fuso é o
  estimado pela longitude (`utcToLocalWallClock`, sem banco de fusos).
  Os demais limites de fase (primeiro quarto, cheia, último quarto)
  não mudaram, nem os textos nos 8 idiomas. O calendário não mudou:
  ele só desenha a Lua (fração iluminada contínua), sem nome de fase.
- `lib/screens/home_screen.dart`: passa `longitude:
  location.longitude` para `moonPhaseNameKey` e
  `upcomingLunarEvents`; as datas dos eventos já eram exibidas no
  fuso do local e agora usam a conjunção verdadeira, então batem com
  o dia local da conjunção.
- `test/moon_phase_name_test.dart`: +6 testes com Recife (-34,90):
  8/12/2026 local é Lua Nova (meio-dia e 23h locais), 9 e 10/12
  locais são Crescente, 7/12 local ainda é urjoon, 7/1/2027 local é
  Lua Nova e 8/1 é Crescente; eventos com longitude: conjunção de
  dezembro 8/12 local, hilal do mês em curso 9/12, início do próximo
  mês 9/10 de dez.; conjunção de janeiro 7/1, início do próximo mês
  8/9 de jan. Total: 38 testes passando; `flutter analyze` sem
  problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK
  construído (pausa de 13:37 continua valendo).
- Nota: durante este trabalho, a sessão principal acrescentou em
  paralelo a regra do hilal do mês em curso (`previousConjunction` /
  `currentHilal` em `lib/moon/moon_phase.dart`): a linha "Crescente
  (hilal)" mostra o hilal mais recente, que abriu o mês atual (em
  10/12/2026, 9 de dezembro), e não o do próximo mês; a Conjunção e
  o Início do próximo mês continuam com a próxima conjunção. Dois
  testes novos deste trabalho foram ajustados a essa regra e passam.

## 2026-12-10 — Localidade movida para abaixo da data Hijri na tela inicial
- `lib/screens/home_screen.dart`: a linha da localidade (alfinete
  dourado + cidade/país, ex. "Olinda, Brasil", com o botão de
  atualizar por GPS) saiu de cima da data gregoriana e foi para
  logo abaixo da data Hijri. Nova ordem: data gregoriana
  ("quinta-feira, 10 de dezembro de 2026"), data Hijri
  ("1 Rajab 1448 AH"), localidade. O seletor de local (toque no
  nome) e o botão de atualizar por GPS não mudaram.
  Total: 38 testes passando; `dart analyze` sem problemas
  (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído
  (pausa de 13:37 continua valendo).

## 2026-12-10 — "Crescente (avistamento)" com os dois dias após a conjunção; data do início do próximo mês sem quebra de linha
- `lib/l10n/strings.dart`: nova chave `crescentSighting` só para a linha da lista "Datas das fases" — "Crescente (avistamento)" (pt), "Creciente (avistamiento)" (es), "Crescente (avvistamento)" (it), "Crescent (sighting)" (en), "Croissant (observation)" (fr), "Sichel (Sichtung)" (de), "الهلال (الرؤية)" (ar), "هلال (رؤیت)" (fa). O nome da fase em si (`waxingCrescent`, ex. "Lua crescente (hilal)") não mudou.
- `lib/moon/moon_phase.dart`: a linha agora é `LunarEvent('crescentSighting', currentHilal, currentHilal + 1 dia)` — os dois dias seguintes à conjunção do mês atual, sem dia da semana, só a data (ex.: conjunção 8/12 em Recife → "9/10 de dez."), renderizada como intervalo. Continua valendo a regra do hilal do mês em curso, não do próximo mês. Conjunção e Início do próximo mês (previsto) não mudaram.
- `lib/screens/home_screen.dart`: as linhas de eventos deixaram de usar `ListTile` e passaram a usar `Row` (Lua + título flexível + data com largura intrínseca e `softWrap: false`), para a coluna da data nunca quebrar de linha — correção da quebra de "8/9 de jan." entre "de" e "jan.". A data em si não mudou.
- `test/moon_phase_name_test.dart`: buscas da linha do crescente atualizadas para `crescentSighting`, com novas asserções do intervalo (9/10 de dez.; 10/11 de nov. a partir de 1/12). `test/crescent_sighting_row_test.dart`: novo teste de widget (rótulo novo, data "9/10 de dez." sem dia da semana, `softWrap` false nas duas datas de intervalo, sem overflow em tela de 390 px).
  Total: 39 testes passando (38 anteriores + 1 novo); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

## 2026-12-10 — Cidade pesquisável no seletor de local
- `lib/widgets/location_picker.dart`: o seletor já era um diálogo em dois passos com campo de busca, e não um dropdown — a etapa da cidade já filtrava a lista ao digitar. O que mudou: o campo de busca da etapa da cidade ganhou o rótulo próprio "Pesquisar cidade" e foco automático ao abrir, e a busca passou a ignorar acentos, para digitar "sao" e achar "São Paulo" e "joao" e achar "João Pessoa" (o mesmo vale para a busca de países). O campo País, o local personalizado e o GPS não mudaram, e a cidade escolhida continua devolvendo nome e coordenadas, que movem todos os dados da Lua.
- `lib/l10n/strings.dart`: nova chave `searchCity` nos 8 idiomas ("Pesquisar cidade" etc.).
- `test/location_picker_city_search_test.dart`: novo teste de widget — escolhe o Brasil digitando, digita "oli" e só Olinda aparece (Recife some), "sao" acha "São Paulo" sem acento, "zzz" mostra "Nenhuma cidade encontrada", e escolher Recife devolve o local com latitude -8.05 e longitude -34.88.
- De quebra, o teste revelou que os botões "Usar GPS" e "Informar coordenadas" estouravam a largura do diálogo (54 px no teste, e estourariam mais ainda numa tela de 390 px): a linha virou `Wrap`, sem mudar os botões.
  Total: 40 testes passando (39 anteriores + 1 novo); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

## 2026-12-10 — Cabeçalho com a caligrafia árabe aprovada por Allyson
- `assets/images/calligraphy_header.jpg`: a imagem aprovada (caligrafia árabe "رؤية القمر" em dourado sobre azul-marinho, 2048×682, ~3:1 — o arquivo é JPEG apesar da extensão .png original), copiada de `~/workspace/user/files/1000416674_0_aq57.png` e declarada em `pubspec.yaml` como asset.
- `lib/screens/home_screen.dart`: o título de texto da AppBar ("Al-Qamar Sighting") foi substituído pela caligrafia, centralizada no topo (`centerTitle: true`, altura 40 px), à esquerda do botão de ajuda "?" (rub el hizb, em `actions`), com espaço livre entre a caligrafia e o botão. O botão de FAQ continua abrindo o pop-up e o resto da tela inicial não mudou.
- **2026-12-11 — Caligrafia maior, como logotipo:** a imagem enviada desta vez (`~/workspace/user/files/1000416674_1_tv3p.png`) é byte a byte idêntica ao asset já copiado (mesmo md5), por isso o arquivo não foi trocado; só o tamanho de exibição mudou — altura 40 px → **80 px** (o dobro), com `toolbarHeight: 96` na AppBar e um espaçador `leading` de 48 px (mesma largura do botão de ajuda) para a caligrafia continuar centralizada na tela. O teste de widget passou a verificar a altura de 80 px; sem overflow em tela de 390 px. `dart analyze` sem problemas, 45 testes passando.
- **2026-12-11 — Caligrafia com fundo transparente e ainda maior:** o asset com fundo azul-marinho (`calligraphy_header.jpg`) foi substituído pelo PNG transparente já existente (`ruyat-al-qamar-transparente.png`, 1417×534 RGBA, cantos com alfa 0 — só a caligrafia dourada), copiado para `assets/images/calligraphy_header.png` e declarado em `pubspec.yaml`; o JPG antigo foi apagado. O azul-marinho da AppBar agora aparece atrás da caligrafia. Altura de exibição 80 px → **100 px** (largura ~265 px), com `toolbarHeight: 116` — 100 px é o maior tamanho que ainda deixa espaço livre até o botão de ajuda numa tela de 390 px, pois a imagem transparente é mais larga por altura (~2,65:1) que a anterior (~3:1); 110 px deixaria a caligrafia quase encostando no botão. Centralizada, à esquerda do botão "?" do FAQ, com espaço livre entre eles; o botão continua abrindo o pop-up. Teste de widget atualizado para o novo asset e a altura de 100 px. `dart analyze` sem problemas, 45 testes passando.
- `test/calligraphy_header_test.dart`: novo teste de widget — a imagem é o asset declarado, o título de texto sumiu, o botão de FAQ está presente, a caligrafia está centralizada à esquerda do botão com mais de 8 px de espaço entre eles, sem overflow em tela de 390 px.
  Total: 45 testes passando (44 anteriores + 1 novo); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).
- **2026-12-11 — FAQ sai do topo e vira aba na navegação inferior:** o botão de ajuda "?" (rub el hizb) saiu das `actions` da AppBar da tela inicial — a caligrafia fica sozinha e centralizada no topo (o espaçador `leading` de 48 px também saiu). A navegação inferior ganhou uma 5ª aba entre Mapa e Configurações, com o ícone do rub el hizb e o rótulo "FAQ" (nova chave `faq` nos 8 idiomas, "FAQ" em todos); tocar nela abre o mesmo pop-up de ajuda e NÃO troca de tela (o índice da barra é mapeado: Configurações é a tela 3, item 4 da barra). Correção encontrada pelo teste: o `showDialog` precisa de um contexto abaixo do MaterialApp, por isso o Scaffold foi envolvido num `Builder` em `lib/main.dart`. O "?" foi redesenhado em `lib/widgets/rub_el_hizb.dart`: não é mais um caractere de texto, e sim um gancho curvo + ponto desenhados à mão (CustomPainter), com halo suave dourado e um círculo fino emoldurando-o dentro da estrela, centralizado em qualquer tamanho (novo `RubElHizbIcon`, usado na aba; `RubElHizbHelpButton` mantido, sem uso na tela inicial). Testes atualizados (`test/settings_faq_test.dart`: 5 abas, FAQ abre o pop-up e não troca de tela; `test/calligraphy_header_test.dart`: caligrafia centralizada sozinha, sem botão no topo). `dart analyze` sem problemas, 45 testes passando.
  Total: 45 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Cabeçalho some ao rolar e reaparece no topo; só a aba ativa é dourada; abas mais juntas:** `lib/screens/home_screen.dart`: a tela inicial trocou o `Scaffold` com `AppBar` fixa + `SingleChildScrollView` por um `CustomScrollView` com `SliverAppBar` (sem `pinned`, sem `floating`) e o conteúdo num `SliverToBoxAdapter` — a caligrafia rola junto com o conteúdo e some quando o usuário arrasta para baixo, e só reaparece quando ele arrasta para cima e chega ao topo. A caligrafia continua com 100 px, centralizada, sozinha no topo, e o pop-up de FAQ continua abrindo pela aba. `lib/main.dart`: a aba FAQ nunca é a selecionada (abre o pop-up), por isso o `RubElHizbIcon` agora recebe a cor de aba inativa (`kUnselectedNavColor`, bege-acinzentado `0xFF9A8B5A`, nova constante usada também no tema) — antes ele ficava dourado mesmo inativo, porque o desenho usava sempre o dourado do tema. `lib/widgets/rub_el_hizb.dart`: sem cor explícita, o ícone agora segue o `IconTheme` do contexto, em vez de forçar o dourado. Navegação inferior mais junta para caber numa tela de 390 px: `selectedFontSize`/`unselectedFontSize` 11 e `iconSize` 22 (antes 14/12 e 24), sem mudar as cores; o ícone do FAQ também foi para 22. `test/header_hide_on_scroll_test.dart`: novo — rolar para baixo faz o cabeçalho sumir da árvore e voltar ao chegar ao topo; o ícone do FAQ tem a cor de aba inativa, a aba ativa (Início) renderiza em dourado e as 5 abas cabem em 390 px sem overflow. Detalhe encontrado pelos testes: a `SliverAppBar` fora da tela é desmontada (o cabeçalho some da árvore, não fica só invisível) e as cores da barra vêm do tema, não das propriedades do widget — os testes leem o tema e o `IconTheme` efetivo.
  Total: 47 testes passando (45 anteriores + 2 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Abas bem mais juntas (só ~quatro barras entre elas) e pergunta sobre o criador do app no FAQ:** `lib/main.dart`: a navegação inferior deixou de usar o `BottomNavigationBar` padrão — ele espalha as 5 abas por toda a largura da tela — e passou a ser uma linha feita à mão (`Row` centrada, ícone 22 px + rótulo 11 px, dourada só a aba ativa, FAQ sempre na cor de aba inativa), com `SizedBox` de 10 px entre as abas (`kNavItemGap`, cerca da largura de quatro barras verticais "||||" a 11 px) e um `FittedBox` com `scaleDown` que só encolhe a linha se ela não couber (ex.: fonte maior do sistema); numa tela de 390 px com as fontes do app o fator é 1.0, sem mudar nada. O comportamento não mudou: FAQ abre o pop-up sem trocar de tela, as outras abas trocam de tela. Detalhe encontrado pelos testes: no ambiente de teste a fonte é monoespaçada por glifo, então os rótulos somam ~436 px e a `Row` estourava 55 px — o `FittedBox` resolveu sem mudar o visual real. `lib/l10n/strings.dart`: novas chaves `faqCreatorTitle`/`faqCreatorBody` nos 8 idiomas — "Quem é o criador do app?" com a resposta em português no texto exato de Allyson ("Assalamu alaykum. Meu nome é Allyson, muçulmano brasileiro e convertido ao Islam desde 2021. Nascido e criado em Recife, Pernambuco. Sou grato ao Centro Islâmico do Recife por ter me acolhido e ajudado nessa jornada."), traduzida nas outras 7 línguas mantendo os nomes próprios (Allyson, Recife, Pernambuco, Centro Islâmico do Recife); `lib/widgets/faq_dialog.dart`: a pergunta é a 7ª e última seção do pop-up. Testes atualizados (`test/settings_faq_test.dart`: pergunta e resposta exata no pop-up + tradução em inglês ao trocar o idioma; `test/header_hide_on_scroll_test.dart`: o teste de espaçamento agora mede o vão entre os rótulos vizinhos, 4–16 px, em vez das propriedades do `BottomNavigationBar`, que não existe mais).
  Total: 48 testes passando (47 anteriores + 1 novo); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Ícones e fonte da navegação inferior maiores:** `lib/main.dart`: `_navItem` agora usa ícone 28 px e rótulo 14 px (antes 22 px e 11 px) nas 5 abas; o `RubElHizbIcon` do FAQ também foi para 28 px. O vão entre as abas continua `kNavItemGap` = 10 px e o `FittedBox` com `scaleDown` continua como rede de segurança — numa tela de 390 px com as fontes do app a linha cabe sem encolher, e o dourado continua só na aba ativa, com o FAQ sempre na cor de aba inativa. `test/header_hide_on_scroll_test.dart`: o teste de espaçamento agora afirma também os tamanhos novos (rótulo 14 px, ícone 28 px, rub el hizb 28 px) e as abas seguem só ~quatro barras apartadas.
  Total: 48 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Quatro temas em "Selecionar interface" (Claro, Aqua, Escuro, Preto):** `lib/theme/app_theme.dart` (novo): constantes `themeLight`/`themeAqua`/`themeDark`/`themeBlack`, `themeDefault = themeDark` (Escuro, o azul-marinho e dourado atual, continua o padrão), `AppPalette` e `appPaletteFor` (valor salvo desconhecido cai no Escuro), `buildAppTextTheme` (agora com cores por parâmetro; sem argumentos devolve o texto do Escuro, como antes) e `buildAppTheme` (ThemeData completo por tema: fundo, superfícies, AppBar, cartões, diálogos, texto, ícones, acento). Paletas: Claro — fundo papel quente `0xFFFAF6EC`, cartões brancos, texto azul-marinho, acento dourado escuro `0xFF8C6D1F`; Aqua — fundo verde-água claro `0xFFCDEAE6`, superfícies `0xFFF2FAF8`, texto verde-água escuro, acento `0xFF00695C`; Escuro — o tema atual; Preto — fundo preto `0xFF000000`, superfícies `0xFF161616`, mesmo dourado e texto creme do Escuro. Regra da caligrafia (Allyson, 2026-12-11): nos temas claros a caligrafia fica preta (`calligraphyColor: Colors.black` na paleta, aplicada com tint `Image color` + `BlendMode.srcIn` sobre o PNG transparente dourado, sem tocar no arquivo) e nos escuros mantém o dourado (`calligraphyColor: null`). `lib/main.dart`: a construção do tema saiu daqui para `buildAppTheme`; a escolha continua salva na chave `interface_style` (agora aceita os 4 valores) e muda o app inteiro; a barra inferior e a aba FAQ usam as cores da paleta (acent o e cor de aba inativa do tema); `HomeScreen` recebe `calligraphyColor` da paleta; `kFontScale`, `kFontScaleLarge` e `buildAppTextTheme` mudaram para `app_theme.dart` (com `export` em `main.dart` para os testes antigos continuarem importando de lá) e a opção antiga "texto maior" saiu junto com as duas opções antigas. `lib/screens/settings_screen.dart`: o diálogo de interface agora lista os 4 temas (`allInterfaceThemes`) e o subtítulo mostra o tema atual pela chave `interfaceThemeLabelKey`. `lib/l10n/strings.dart`: novas chaves `themeLight`/`themeAqua`/`themeDark`/`themeBlack` nos 8 idiomas (\"Claro\", \"Aqua\", \"Escuro\", \"Preto\" etc.); as chaves antigas `interfaceDefault`/`interfaceLargeText` saíram. `lib/screens/home_screen.dart`: `HomeScreen` ganhou o parâmetro opcional `calligraphyColor` (null por padrão) e o ícone do local e o texto da localidade, que tinham cores douradas fixas, agora usam as cores do tema. `test/interface_themes_test.dart`: novo — 7 testes (paletas e regra da caligrafia; padrão Escuro sem nada salvo; Claro/Aqua com fundo claro e caligrafia preta; Preto com fundo preto e caligrafia dourada; escolher Preto ou Claro em Configurações aplica o tema, mostra como atual e salva em SharedPreferences). Detalhe encontrado pelos testes: ao escolher o tema dentro de Configurações, a tela atual é Configurações — a caligrafia só existe na tela inicial, então o teste volta para a aba Início antes de verificar a cor dela. `test/settings_faq_test.dart`: o teste de escolha de interface agora espera \"Escuro\" como padrão e as 4 opções no diálogo.
  Total: 55 testes passando (48 anteriores + 7 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Duas perguntas novas no FAQ (caligrafia do cabeçalho e objetivo do app):** `lib/l10n/strings.dart`: novas chaves `faqCalligraphyTitle`/`faqCalligraphyBody` e `faqPurposeTitle`/`faqPurposeBody` nos 8 idiomas — "O que está escrito na caligrafia no topo do app?" explica que na caligrafia está escrito رؤية القمر, Ru'yat al-Qamar, "o avistamento da Lua"; "Qual objetivo do app?" explica que o objetivo é auxiliar os muçulmanos que fazem avistamentos da Lua a catalogar suas observações (quando, onde e como a Lua foi vista, para acompanhar o início dos meses do calendário islâmico). `lib/widgets/faq_dialog.dart`: as duas perguntas são a 8ª e a 9ª seções do pop-up, depois da pergunta sobre o criador. Testes atualizados (`test/settings_faq_test.dart`: as duas perguntas e respostas no pop-up em português e traduzidas em inglês ao trocar o idioma).
  Total: 55 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Pergunta do objetivo do app no topo do FAQ:** `lib/widgets/faq_dialog.dart`: a seção (`faqPurposeTitle`, `faqPurposeBody`) — "Qual objetivo do app?" — foi movida de última para primeira na lista de seções do pop-up; as outras 8 perguntas mantêm a mesma ordem (fases, conjunção, hilal, mapa, Odeh, calendário, criador, caligrafia). Comentário do cabeçalho do arquivo atualizado para refletir a nova ordem. `test/settings_faq_test.dart`: o teste do pop-up agora afirma também que o título "Qual objetivo do app?" aparece acima de "As fases da Lua" (comparação das posições verticais).
  Total: 55 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Opção "Escuro" renomeada para "Alcorão Azul":** em Configurações > "Selecionar interface", a opção que aplica o tema azul-marinho e dourado passou a se chamar "Alcorão Azul" nos 8 idiomas (nome próprio, igual em todos, como "Aqua"). Só o rótulo mudou: o tema, as cores, o comportamento e o valor salvo (`'dark'`, constante `themeDark`, chave `interface_style`) continuam os mesmos, então quem já tinha o tema salvo continua nele. `lib/l10n/strings.dart`: chave `themeDark` com "Alcorão Azul" em pt/es/it/en/fr/de/ar/fa; comentários em `lib/theme/app_theme.dart` e `lib/screens/settings_screen.dart` atualizados para o novo nome. Testes atualizados (`test/settings_faq_test.dart`: o tema padrão mostrado é "Alcorão Azul" e o diálogo lista Claro, Aqua, Alcorão Azul, Preto; `test/interface_themes_test.dart`: nomes e comentários atualizados).
  Total: 55 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Opção "Fonte" em Configurações > Interface, com barra até o tamanho 20:** `lib/screens/settings_screen.dart`: nova opção na seção Interface, abaixo de "Idioma", no mesmo formato das demais (cartão + ListTile) — ícone "Aa" (texto em negrito na cor de acento), título "Fonte" e subtítulo "tamanho" (novas chaves `font`/`fontSize` nos 8 idiomas) — e uma barra deslizante logo abaixo, de 12 até o limite de 20 (8 divisões, passos de 1 pt), com o valor atual ao lado. `lib/theme/app_theme.dart`: constantes `kFontSizeDefault = 14`, `kFontSizeMin = 12`, `kFontSizeMax = 20`, `fontScaleForSize(size) = (size / 14) * kFontScale` e `clampFontSize` — com o padrão 14 a escala continua exatamente 1.02 e nada muda. `lib/main.dart`: o tamanho fica salvo em SharedPreferences na chave `font_size`, é carregado na abertura (valor fora do intervalo é limitado) e aplicado ao app inteiro via `buildAppTheme(fontScale: fontScaleForSize(_fontSize))`. Correção encontrada pelos testes: com a fonte em 20 pt as linhas de "Datas das fases" na tela inicial estouravam 15 px — o título agora pode quebrar em até 2 linhas com reticências e a data, que continua inteira numa só linha (regra de Allyson, 2026-12-10), encolhe com `FittedBox scaleDown` só quando precisa caber. `test/font_size_setting_test.dart`: novo — 4 testes (escala e limites; opção Fonte com "Aa" e slider 12–20; arrastar o slider salva e aumenta as fontes do app; tamanho 20 salvo é carregado e aplicado na abertura).
  Total: 59 testes passando (55 anteriores + 4 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Limite da Fonte baixado para 18 e cabeçalho do calendário some ao rolar:** `lib/theme/app_theme.dart`: `kFontSizeMax` 20 → **18** (mínimo continua 12, padrão 14); `clampFontSize` usa a constante, então valores salvos acima de 18 (ex.: o antigo 20) são limitados a 18 ao carregar e ao salvar. `lib/screens/settings_screen.dart`: slider de 12 até 18, com 6 divisões para manter passos de 1 pt. Comentários em `lib/screens/home_screen.dart` atualizados para "até 18 pt". `lib/screens/calendar_screen.dart`: a tela trocou a `AppBar` fixa ("Calendário lunar") + `Column` com `GridView` por um `CustomScrollView` com o mesmo `SliverAppBar` de caligrafia da tela inicial (100 px, sem pinned/floating) — o cabeçalho agora some ao arrastar para baixo e só reaparece ao voltar ao topo. Como o mês inteiro cabe na tela, sem espaço extra não haveria rolagem nenhuma (foi o que o vídeo dele mostrou: arrastar não movia nada e o cabeçalho "voltava" sempre); por isso há um espaço no fim calculado com `LayoutBuilder` a partir da altura da tela e do conteúdo, garantindo rolagem suficiente para o cabeçalho (116 px) sumir por completo em qualquer altura de tela. Navegação do mês, dias da semana e grade continuam iguais (mesmo delegate, mesmos blocos); `CalendarScreen` ganhou o parâmetro `calligraphyColor` (preta nos temas claros, dourada nos escuros) e `lib/main.dart` o passa da paleta. Correção encontrada pelos testes: o número do dia estourava 1,4 px para fora da célula do bloco (altura de linha padrão do texto) — a coluna do bloco já tinha esse problema latente, só nunca tinha sido testada; o número agora usa altura de linha 1.0, invisível para um dígito só e seguro em qualquer tamanho de fonte. `test/calendar_header_hide_on_scroll_test.dart`: novo — o cabeçalho some ao rolar e volta ao chegar ao topo. `test/font_size_setting_test.dart`: atualizado para o limite 18 (máximo, clamp de 19/20/100 para 18, tamanho 18 salvo é carregado e aplicado).
  Total: 60 testes passando (59 anteriores + 1 novo); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Citação do Alcorão no fim do Calendário:** o espaço vazio ao fundo do calendário (o espaço de rolagem que deixa o cabeçalho sumir) agora é ocupado pela citação de Surah Al-Baqarah 189: "Perguntam-te pelas luas crescentes. Dize: São marcas do tempo para a humanidade e também para a peregrinação..." — texto em português exatamente como o Allyson escreveu, traduzido nos outros 7 idiomas (em árabe, o texto do próprio versículo: يَسْأَلُونَكَ عَنِ الْأَهِلَّةِ ۖ قُلْ هِيَ مَوَاقِيتُ لِلنَّاسِ وَالْحَجِّ). `lib/l10n/strings.dart`: novas chaves `calendarQuote`/`calendarQuoteRef` nos 8 idiomas. `lib/screens/calendar_screen.dart`: o `SizedBox` vazio do fim virou um bloco com altura mínima de 160 px (o espaço calculado continua garantindo rolagem suficiente para o cabeçalho sumir), com a citação centralizada. O bloco segue o estilo dos demais blocos do app, como pedido: o `Card` do tema, igual às linhas de "Datas das fases" da tela inicial e às opções de Configurações — mesma cor de superfície do `cardTheme`, mesmo raio de canto e margem, mesmo padding (16 na horizontal, 8 na vertical) e mesmas fontes do tema (`bodyMedium` itálico para a citação, `bodySmall` em dourado para a referência, com 8 px entre elas); o `Container` com borda dourada feito à mão foi descartado por não combinar com nenhum outro bloco. `test/calendar_quote_test.dart`: novo — 2 testes (citação e referência aparecem ao rolar até o fim, dentro de um `Card`; tradução para inglês com o idioma trocado).
  Total: 62 testes passando (60 anteriores + 2 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Seção "Backup" em Configurações (Importar/Exportar backup):** `lib/services/backup_service.dart` (novo): formato JSON versionado (`version: 1`, `app: "al-qamar-sighting"`) com as configurações da interface (idioma, tema, tamanho da fonte, localidade) e os registros do calendário; cada foto vai embutida em base64 no registro do seu próprio dia, e na importação cada foto é salva num arquivo novo com o nome da data (yyyy-MM-dd) dentro dos documentos do app (`backup_photos/`), então a imagem volta no bloco/data certo do calendário. `BackupData.parse` recusa arquivos sem versão, com versão maior que a atual ou malformados (FormatException); valores inválidos de configurações caem para os padrões do app (idioma 'pt', tema padrão, fonte limitada a 12–18, localidade padrão); foto cujo arquivo sumiu vai sem foto, sem falhar o backup; base64 inválido é descartado na importação sem perder a marcação do dia. `lib/screens/settings_screen.dart`: novo divisor "Backup" no mesmo estilo do divisor "Interface", com "Importar backup" (ícone `Icons.download`, seta para baixo entrando na bandeja, como a primeira imagem dele) e "Exportar backup" (ícone `Icons.upload`, seta para cima saindo da caixa, como a segunda imagem). `lib/main.dart`: exportar monta o backup e abre o seletor para salvar `al-qamar-backup.json` (FilePicker); importar lê o arquivo escolhido, restaura configurações e registros, e sobe `_sightingsVersion` para o calendário recarregar; mensagens de sucesso/erro em SnackBar (`backupExported`/`backupImported`/`backupFailed`/`backupInvalid`); cancelar o seletor não faz nada. Nova dependência `file_picker: ^11.0.3` — na v11 a API mudou para `FilePicker.pickFiles`/`FilePicker.saveFile` diretos (sem `.platform`). `lib/l10n/strings.dart`: novas chaves `backup`/`importBackup`/`exportBackup`/`backupExported`/`backupImported`/`backupFailed`/`backupInvalid` nos 8 idiomas. `lib/screens/calendar_screen.dart`: ganhou o parâmetro `sightingsVersion` e recarrega em `didUpdateWidget` quando ele muda, para as fotos restauradas aparecerem sem reiniciar o app. `test/backup_test.dart`: novo — 8 testes (round trip do formato; versões desconhecidas e arquivos malformados recusados; valores inválidos caem nos padrões; round trip de foto com bytes idênticos no arquivo do dia certo; foto perdida não falha o backup; base64 inválido descartado; seção Backup na tela de Configurações com os dois ícones e callbacks; seção acessível pela aba Configurações do app).
  Total: 70 testes passando (62 anteriores + 8 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — 7 idiomas novos em Configurações > Idioma (Urdu, Hindi, Bengali, Pashto, Bahasa Indonesia, Turco e Russo):** o app passa de 8 para 15 idiomas. `lib/l10n/strings.dart`: as 142 chaves foram traduzidas para os 7 idiomas novos (994 entradas); os nomes de exibição são اردو, हिन्दी, বাংলা, پښتو, Bahasa Indonesia, Türkçe e Русский. Urdu e Pashto usam escrita RTL como o árabe e o persa (`rtlLanguageCodes` e `isRtlLanguage`). A saudação "Assalamu alaykum" da resposta do criador fica em árabe (السلام علیکم) em urdu/pashto, em devanagari/bengali em hindi/bengali e em latim em indonésio/turco/russo; os nomes próprios (Allyson, Recife, Pernambuco, Centro Islâmico do Recife, "Alcorão Azul", "Aqua") não mudam; a citação do Alcorão usa a tradução padrão do versículo em urdu e pashto. `lib/main.dart`: o `MaterialApp` ganhou um `builder` com `Directionality` explícita a partir de `isRtlLanguage` — o pashto não está nos delegates de localização do Flutter, então a direção não pode depender só deles. As datas continuam formatadas com `DateFormat` no idioma escolhido (o pacote intl tem dados para os 7 idiomas novos, incluindo pashto). A lista de idiomas em Configurações já iterava `supportedLanguageCodes`, então as 7 opções aparecem sozinhas. `test/new_languages_test.dart`: novo — 8 testes (15 idiomas suportados; nome de exibição para todos; todas as 142 chaves traduzidas nos 15 idiomas; RTL só para ar/fa/ur/ps; lista com os 15 idiomas; troca para urdu traduz o app e usa RTL; troca para pashto traduz e usa RTL; troca para russo traduz e fica LTR). Detalhes encontrados pelos testes: a lista de idiomas rola, então o teste garante a opção visível antes de tocar nela; trocar para pashto emite o aviso do Flutter de que o locale não é suportado por todos os delegates (só os widgets do sistema caem para inglês) — o aviso é esperado e é consumido no teste.
  Total: 78 testes passando (70 anteriores + 8 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Opção "Calendário" em Configurações > Interface (tipo de calendário: Gregoriano, Hijrah, Persa):** `lib/services/persian_calendar.dart` (novo): conversão para o calendário persa (Jalali) com o algoritmo de jalaali-js (tabela de quebras), verificado contra as âncoras 1 Farvardin 1403 = 20 mar 2024, 1404 = 21 mar 2025, 1405 = 21 mar 2026, 11 dez 2026 = 20 Azar 1405 e 1 jan 2026 = 11 Dey 1404, ida e volta em todos os dias de 2024 a 2027 (1.461 dias) e soma dos meses 365/366 conforme o bissexto; `lib/models/calendar_type.dart` (novo): valores `gregorian`/`hijri`/`persian`, padrão Gregoriano e `calendarTypeLabelKey`. `lib/screens/settings_screen.dart`: nova opção na seção Interface, abaixo de Fonte, no mesmo formato das demais (cartão + ListTile) — ícone de miniatura de calendário (`Icons.calendar_month`), título "Calendário" e subtítulo "Tipo", com o valor atual à direita; ao tocar, abre o diálogo com Gregoriano, Hijrah e Persa. `lib/main.dart`: a escolha fica salva em SharedPreferences na chave `calendar_type` (valor inválido cai para Gregoriano) e é passada para Configurações e Calendário. `lib/screens/calendar_screen.dart`: o número de cada dia, o nome do mês e a data do dia no bottom sheet passam a ser do sistema escolhido — Hijri usa o serviço tabular já existente (`gregorianToHijri`), Persa usa o novo serviço; quando o mês gregoriano cruza dois meses do outro calendário o rótulo mostra os dois ("Azar – Dey 1405", "Jumada al-Akhirah 1447 – Rajab 1448"). A grade continua sendo do mês gregoriano e os registros (visualizada/não visualizada e fotos) continuam atrelados à data gregoriana do dia. `lib/l10n/strings.dart`: novas chaves `calendarType`/`type`/`calendarGregorian`/`calendarHijri`/`calendarPersian` e os 12 meses persas (`persianFarvardin`…`persianEsfand`) nos 15 idiomas. Correção encontrada pelos testes: o rótulo longo do mês Hijri estourava a linha de navegação do mês — o texto agora ocupa o espaço entre as setas e quebra em até 2 linhas. `test/persian_calendar_test.dart` (novo): 5 testes (âncoras de Nowruz, datas dentro do ano, ida e volta 2024–2027, comprimentos dos meses, chaves dos meses). `test/calendar_type_setting_test.dart` (novo): 8 testes (constantes e chaves; strings nos 15 idiomas; opção Calendário com ícone/título/subtítulo; escolher Persa salva e mostra datas persas; Hijri e Persa salvos mostram as datas certas; valor inválido salvo volta para Gregoriano; bottom sheet mostra a data no sistema escolhido). `test/backup_test.dart`: construção de SettingsScreen atualizada com os novos parâmetros obrigatórios.
  Total: 91 testes passando (78 anteriores + 13 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo).

- **2026-12-11 — Datas das fases na tela inicial seguem o tipo de calendário escolhido:** `lib/screens/home_screen.dart`: a tela inicial ganhou o parâmetro `calendarType` (padrão Gregoriano) e as datas da seção "Datas das fases" passam a ser do sistema escolhido em Configurações > Interface > Calendário — Hijri usa o serviço tabular já existente (`gregorianToHijri`), Persa usa o conversor Jalali (`gregorianToPersian`), com o nome do mês traduzido nos 15 idiomas e o horário local mantido ("7 Rajab 1448 17:23", "25 Azar 1405 17:23"). Os intervalos de dois dias também são convertidos: mesmo mês e ano ("18/19 Azar 1405"), meses diferentes no mesmo ano ("30 Rajab 1448 / 1 Shaban 1448") ou anos diferentes; a data continua sem quebrar de linha (softWrap false). No Gregoriano, nada muda. `lib/main.dart`: passa `_calendarType` para a HomeScreen, então trocar o tipo em Configurações muda as datas da tela inicial na hora. `test/phase_dates_calendar_type_test.dart` (novo): 4 testes (todas as 7 linhas em Hijri e em Persa; Gregoriano explícito e padrão; Hijri em inglês). Ressalva encontrada pelos testes: o minuto da Conjunção oscila um minuto entre execuções (17:57, depois 17:56), porque o resolvedor da conjunção verdadeira parte do instante atual — por isso o teste da Conjunção confere só a data, não o minuto.
  Total: 95 testes passando (91 anteriores + 4 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (pausa de 13:37 continua valendo — o envio ao repositório e a compilação do APK no GitHub aguardam este trabalho terminar).

- **2026-12-11 — "de" minúsculo entre mês e ano em português e espanhol:** Allyson apontou que o título do mês no Calendário mostrava "Dezembro De 2026", com o "De" maiúsculo. `lib/l10n/date_format.dart` (novo): `monthYearLabel` devolve o título de mês e ano capitalizando só a primeira letra em português e espanhol ("Dezembro de 2026", "Diciembre de 2026") e `lowercaseDeInMonthYear` garante o "de" minúsculo nas datas completas nesses dois idiomas; nos demais idiomas o texto do intl é devolvido como está. Aplicado onde mês e ano aparecem juntos: título do mês e data do dia no bottom sheet (`lib/screens/calendar_screen.dart`), data de hoje na tela inicial (`lib/screens/home_screen.dart`) e data da noite de avistamento no mapa (`lib/screens/map_screen.dart`). `test/date_format_test.dart` (novo): 4 testes (português, espanhol, outros idiomas inalterados — inglês, alemão e francês — e datas completas com o "de" minúsculo).
  Total: 99 testes passando (95 anteriores + 4 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson).

- **2026-12-11 — Ícone do app (hilal dourado sobre o horizonte com pin de localização):** Allyson escolheu o ícone: hilal dourado acima de uma linha fina de horizonte, com um pin de localização dourado abaixo, sobre um quadrado azul-marinho de cantos arredondados com borda dourada fina e estrelas rub el hizb nos cantos. A imagem enviada (`1000416719_1_0izl.webp`, na verdade um JPEG 1600×1600 com margens brancas) foi processada: margens brancas removidas (recorte quadrado de 1266×1266 sobre o quadrado azul-marinho), cantos fora do arredondamento tornados transparentes com suavização de borda, redimensionada para **1024×1024** e quantizada para paleta de 256 cores (o desenho é chapado azul-marinho/dourado; 67 KB em vez de 505 KB). Salva em `assets/icon/app_icon.png` e, seguindo o mesmo padrão da caligrafia (o envio ao repositório é só texto), também em base64 em `assets/icon/app_icon.png.b64`. O workflow `.github/workflows/build-apk.yml` ganhou o passo "Install launcher icon", depois da geração do scaffold e da restauração da caligrafia: decodifica o `.b64` e instala o ícone com ImageMagick em todas as densidades mipmap (legado 48/72/96/144/192 px) e como ícone adaptativo — foreground com o ícone escalado para a zona segura (conteúdo de 72 dp em tela de 108 dp, por densidade) sobre fundo na cor azul-marinho amostrada do próprio ícone (`#102250`, `values/ic_launcher_colors.xml`), com `mipmap-anydpi-v26/ic_launcher.xml` e `ic_launcher_round.xml`. `AndroidManifest.xml`: adicionado `android:roundIcon="@mipmap/ic_launcher"`. O scaffold Android local recebeu os mesmos arquivos gerados, para o estado local acompanhar o CI. O passo do workflow foi validado localmente com um `convert` simulado (o ImageMagick não está nesta VM, mas vem pré-instalado nos runners ubuntu-latest): decodificação do `.b64`, loop de densidades, heredocs e caminhos conferidos; o `.b64` decodifica byte a byte para o mesmo PNG.
  Total: 99 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson).

- **2026-12-11 — Seção "Lembrete" em Configurações (alerta de fases da Lua + criar meu lembrete):** novo divisor "Lembrete" entre Interface e Backup, no mesmo formato das demais opções (cartão + ListTile). "Alerta de fases da Lua" abre a escolha das principais fases — Crescente (avistamento), Primeiro quarto, Lua cheia, Último quarto, Urjoon Al-Qadeem e Conjunção — com caixas de seleção; "Criar meu lembrete", abaixo, abre um diálogo com campo de texto livre e escolha de data e hora, e os lembretes criados ficam listados na seção, com opção de excluir. `lib/models/reminder.dart` (novo): `allMoonPhaseAlertKeys`, `UserReminder` e `ReminderData` (alertas + lembretes, leitura tolerante de JSON); `lib/services/reminder_store.dart` (novo): persistência em SharedPreferences (`reminder_data`); `lib/services/notification_service.dart` (novo): notificações locais com `flutter_local_notifications` ^17.2.4 + `timezone` ^0.9.4 — a permissão de notificações é pedida ao criar um lembrete ou ativar um alerta (nunca na abertura), no Android também é pedida a de alarmes exatos (`SCHEDULE_EXACT_ALARM`), com queda para o modo inexato se negada; os alertas de fase agendam os próximos 6 ciclos de cada fase escolhida usando as mesmas datas da lista "Datas das fases" (o crescente do mês em curso, já passado, vai para o próximo ciclo) e são reagendados ao abrir o app, ao trocar idioma/localidade e ao importar backup. `AndroidManifest.xml`: permissões `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` e `SCHEDULE_EXACT_ALARM` e os receivers de notificação agendada/boot do plugin; desugaring ligado no `build.gradle` local e no passo de geração do scaffold do workflow (o repositório guarda só o manifest). Backup: formato sobe para a versão 2 com o campo `reminders` (alertas de fases + lembretes do usuário com data, hora e texto); backups da versão 1 continuam importando, sem lembretes; na importação os lembretes restaurados pedem a permissão e são reagendados. `lib/l10n/strings.dart`: 17 chaves novas (`reminder`, `phaseAlerts`, `createReminder` etc.) nos 15 idiomas; `lib/main.dart` inicializa a formatação de datas dos 15 idiomas (incluindo pashto). `test/reminder_test.dart` (novo): 11 testes (strings nos 15 idiomas; divisor entre Interface e Backup; diálogo de fases até o Urjoon; criação com texto/data/hora; listar/excluir; ocorrências futuras mensais; round trip do backup; backup v1 sem lembretes; entradas inválidas filtradas; app pede permissão, agenda e salva; lembretes salvos reagendados ao abrir). `test/backup_test.dart`: rolagem até a seção Backup ajustada (a seção Lembrete entrou antes dela).
  Total: 110 testes passando (99 anteriores + 11 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo os arquivos novos).

- **2026-12-11 — Horários retirados das "Datas das fases" e mensagens do painel de lembrete fora do app:** Allyson pediu para retirar os horários presentes na seção "Datas das fases" da tela inicial, deixando só as datas, e para remover as duas mensagens no fim do painel "Alerta de fases da Lua" da versão web ("As notificações são enviadas enquanto o app estiver aberto." e "Notificações não suportadas neste navegador.") para que não saiam no app. `lib/screens/home_screen.dart`: as linhas de data única agora usam só a data — no Gregoriano, `DateFormat.yMd` (antes `yMd` + `Hm`); no Hijrah e no Persa, a data convertida sem o horário local ("7 Rajab 1448", "25 Azar 1405"); os intervalos de dois dias já não tinham horário e não mudam; os horários de nascer e pôr da Lua ao lado da Lua grande continuam. No Flutter o painel de alerta de fases nunca teve as duas mensagens (elas são só da versão web): o diálogo tem apenas as caixas de seleção das fases, e nenhum texto equivalente existe em `lib/` em nenhum idioma — nada precisou ser removido, e o teste do diálogo ganhou a garantia de que as duas mensagens não aparecem. `test/phase_dates_calendar_type_test.dart`: expectativas atualizadas para as datas sem horário nos três sistemas de calendário; `test/reminder_test.dart`: asserções de ausência das duas mensagens no diálogo.
  Total: 110 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo estas mudanças).

- **2026-12-11 — Nova pergunta no FAQ sobre o método de observação do Urjoon Al-Qadeem:** Allyson pediu a pergunta "O que é o método de observação do Urjoon Al-Qadeem?" com uma resposta breve explicando o que é o Urjoon Al-Qadeem e o método de observação usado para apontar o início do mês seguinte. `lib/l10n/strings.dart`: novas chaves `faqUrjoonTitle`/`faqUrjoonBody` nos 15 idiomas; a resposta explica que o Urjoon Al-Qadeem é a Lua velha, o último crescente minguante visível de manhã no horizonte leste antes do nascer do sol e da conjunção, e que observá-lo nas últimas manhãs do mês ajuda a estimar quanto falta para a conjunção, indicando quando procurar o hilal e quando o mês seguinte deve começar, sem substituir a confirmação pelo avistamento do hilal ao pôr do sol. `lib/widgets/faq_dialog.dart`: a nova seção entra depois de "O que é o hilal (avistamento)?" e antes de "Como funciona o mapa"; comentário do arquivo atualizado para os 15 idiomas. `test/settings_faq_test.dart`: asserções da pergunta e da resposta em português e em inglês; a completude nos 15 idiomas continua coberta por `test/new_languages_test.dart`.
  Total: 110 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo esta mudança).

- **2026-12-11 — "Datas das fases" sem dias da semana; Urjoon nos dois dias antes da conjunção:** Allyson pediu para tirar todos os dias da semana da seção "Datas das fases" da tela inicial, deixando só as datas, e para o Urjoon al-qadeem mostrar sempre os dois dias antes da conjunção (ex.: conjunção em 7 de jan. → Urjoon em "5/6 de jan."). `lib/moon/moon_phase.dart`: o evento `urjoon` de `upcomingLunarEvents` agora é ancorado na mesma conjunção exibida na linha seguinte, como intervalo de dois dias (conjunção − 2 dias até conjunção − 1 dia), no mesmo formato do Crescente (avistamento) e do Início do próximo mês (previsto); vale com a conjunção verdadeira (com longitude) e com a média (sem longitude). `lib/screens/home_screen.dart`: as linhas de data única no Gregoriano passam a usar `DateFormat.MMMd` no idioma escolhido ("16 de dez.", "7 de jan."), sem dia da semana e sem horário, no mesmo estilo dos intervalos; no Hijrah e no Persa as datas convertidas já não tinham dia da semana, e o Urjoon vira intervalo convertido ("27/28 Rajab 1448", "15/16 Dey 1405"), incluindo cruzamento de mês/ano pela mesma renderização de intervalo. `test/phase_dates_calendar_type_test.dart`: expectativas nos três sistemas atualizadas (Urjoon como intervalo, datas gregorianas só com dia e mês abreviado, ausência de "qui."/"qua."/"ter."); `test/moon_phase_name_test.dart`: asserções de que o Urjoon é sempre conjunção − 2 dias até conjunção − 1 dia (6/7 de dez. para a conjunção de 8/12; 5/6 de jan. para a de 7/1); `test/month_start_label_test.dart`: comentário atualizado (nenhuma linha mostra dia da semana).
  Total: 110 testes passando; `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo esta mudança).

- **2026-12-11 — Faixa de anos do calendário ampliada (inspirado no persian-calendar):** Allyson pediu para ampliar quanto de calendário fica disponível, como no repositório persian-calendar (tabela 1220–1498; o repositório é GPL-3.0, então nenhum código dele foi copiado — só os fatos/datas, com implementação própria). Antes: a navegação do Calendário travava para trás em janeiro de 2026 (para frente era ilimitada, mas a conversão persa lançava `ArgumentError` fora dos anos Jalali −61…3177 do algoritmo de quebras). Depois: navegação de **janeiro de 1800 a dezembro de 2200** nos três tipos (Gregoriano, Hijrah tabular ~1214–1627 AH, Persa ~1178–1579), com toque nas setas mudando de mês e segurar a seta pulando 10 anos. `lib/services/persian_calendar.dart` reescrito em camadas com código próprio: era **Borji 1220–1303** com tabela de duração dos meses zodiacais (29–32 dias; valores gerados a partir da longitude aparente do Sol no ingresso em cada signo, regra do meio-dia em Teerã 52,5°E, conferidos pela continuidade do Nowruz e pelo padrão de bissextos do período), era **moderna 1304–1498** com meses fixos e bissextos da tabela oficial do Centro de Calendário da Universidade de Teerã (KabiseShamsi1206-1498), e **reserva aritmética** (ciclo de 33 anos) fora das tabelas, sem travar ano nenhum (época 622; ano 4000 converte sem erro). Âncora 1 Farvardin 1304 = 21 mar 1925; fronteiras 1219→1220, 1303→1304 e 1498→1499 contínuas, sem dia pulado. `lib/screens/calendar_screen.dart`: limites `minMonth`/`maxMonth`, parâmetro opcional `initialMonth` (limitado ao intervalo), setas desabilitadas nas pontas e pulo de 10 anos ao segurar. README atualizado (EN/PT). Testes: `test/persian_calendar_test.dart` ganhou 6 testes (durações Borji 29–32 e somas 365/366; âncoras Borji, incluindo 32 de Mordad 1220 = 23 ago 1841 e 30 Esfand 1303 = 20 mar 1925; bissextos oficiais modernos e 30 Esfand 1498 = 20 mar 2120; reserva antes de 1220/depois de 1498 e anos 1 e 4000 sem trava; fronteiras contínuas; ida e volta em todos os dias de 1219, 1220, 1303, 1304, 1498 e 1499) e `test/calendar_range_test.dart` (novo): 5 testes (voltar antes de jan/2026; segurar a seta pula 10 anos; paradas em jan/1800 e dez/2200; tipo Persa alcança a era Borji e passa de 1498; tipo Hijrah funciona nas duas pontas).
  Total: 121 testes passando (110 anteriores + 11 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo esta mudança).

- **2026-12-11 — Seção do ano do Calendário escondida até tocar na data:** Allyson pediu, a partir do print da web, que toda a seção onde o usuário escreve o ano (setas de ano, rótulo "Ano", campo do ano e botão "Hoje") só apareça quando o usuário clicar na data no calendário (o título do mês, ex.: "Dezembro de 2026"), e que o texto "1000-9999" seja removido. No Flutter a linha ainda não existia, então ela foi adicionada já escondida por padrão: tocar no título mostra, tocar de novo esconde, sem quebrar as setas de mês nem o pulo de 10 anos ao segurar a seta. `lib/screens/calendar_screen.dart`: estado `_yearSectionVisible`, título do mês tocável, linha do ano (setas duplas douradas, rótulo, campo numérico de até 4 dígitos e "Hoje") no estilo do app, entre a navegação do mês e os dias da semana, com a altura dela contada no espaço de rolagem do cabeçalho. O ano do campo é o do sistema escolhido (Gregoriano, Hijrah ou Persa — no Hijrah/Persa, o ano do primeiro dia do mês gregoriano mostrado); escrever 4 dígitos ou enviar navega mantendo o mês atual desse sistema, as setas andam de ano em ano e "Hoje" volta ao mês atual, sempre respeitando o intervalo navegável (janeiro de 1800 a dezembro de 2200; ano fora cai na ponta mais próxima). Nenhum texto de intervalo aparece. `lib/l10n/strings.dart`: novas chaves `year`/`today` nos 15 idiomas. `test/calendar_year_section_test.dart` (novo): 5 testes (escondida por padrão e toque no título mostra/esconde sem quebrar setas de mês e pulo de 10 anos; digitar o ano, setas de ano e Hoje navegam; ano digitado respeita o intervalo; funciona em Hijrah e Persa; strings nos 15 idiomas e ausência do texto de intervalo).
  Total: 126 testes passando (121 anteriores + 5 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo esta mudança).

- **2026-12-11 — Título Hijrah sem AH e catálogo de fases do mês no Calendário:** Allyson pediu, a partir dos prints da web ("Rajab 1448 AH" e a citação logo abaixo da grade), remover a sigla AH do título Hijrah, deixando só o nome do mês islâmico e o ano, e abrir um espaço entre o calendário e a citação do Alcorão com um catálogo das principais fases da Lua daquele mês, incluindo o Urjoon Al-Qadeem. No Flutter o título já saía sem AH ("Jumada al-Akhirah – Rajab 1448" em dezembro de 2026); isso ficou travado por teste, incluindo as datas do catálogo. `lib/moon/moon_phase.dart`: nova `lunarEventsInMonth` com as ocorrências do mês mostrado (Crescente/avistamento, Primeiro quarto, Lua cheia, Último quarto, Urjoon al-qadeem e Conjunção, em ordem cronológica; intervalos de dois dias entram também quando cruzam a virada do mês, e um mês com duas ocorrências da mesma fase lista as duas), no dia local do local de observação e com a conjunção verdadeira, como a lista "Datas das fases". `lib/screens/calendar_screen.dart`: catálogo num Card do tema entre a grade e a citação (Lua da fase, nome traduzido e data só, sem horário nem dia da semana, no sistema Gregoriano/Hijrah/Persa escolhido; descrição do Urjoon como na tela inicial), altura contada no espaço de rolagem do cabeçalho e citação com altura mínima expansível para não estourar; nova `longitude` (padrão Recife), passada de `lib/main.dart` a partir do local escolhido. `lib/l10n/strings.dart`: nova chave `monthMoonPhases` nos 15 idiomas. `test/calendar_phase_catalog_test.dart` (novo): 6 testes (fases de dezembro de 2026 em Recife, incluindo os dois últimos quartos; strings nos 15 idiomas; título Hijrah sem AH; catálogo entre a grade e a citação; datas Hijrah sem AH; catálogo atualiza ao navegar para janeiro de 2027).
  Total: 132 testes passando (126 anteriores + 6 novos); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo esta mudança).

- **2026-12-11 — Campo "Critério: Odeh, 2006" do mapa sem seta de dropdown:** Allyson pediu para retirar a setinha apontando para baixo do campo "Critério:" no mapa, já que não há nenhuma outra opção e o Odeh, 2006 consta apenas em caráter informativo. `lib/screens/map_screen.dart`: o `DropdownButton<String>` de item único virou texto fixo "Odeh, 2006" (estilo `titleMedium`, o mesmo do antigo dropdown, numa caixa de 48 px de altura para a linha não encolher); os dropdowns de mês e de dia do avistamento mantêm as setas. `test/map_restore_framing_test.dart`: novo teste garantindo que "Odeh, 2006" aparece como texto, que não existe `DropdownButton<String>` e que restam só as 2 setas dos outros campos.
  Total: 133 testes passando (132 anteriores + 1 novo); `dart analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub, nenhum APK construído (o envio ao repositório e a compilação do APK no GitHub aguardam a aprovação de Allyson; o pacote de envio precisa ser refeito incluindo esta mudança).

- **2026-12-11 — Quartos e Lua cheia nos instantes verdadeiros (alinhamento com a web):** no relatório do alinhamento visual ficou a diferença de datas dos quartos/cheia entre app e web (ex.: Primeiro quarto de dezembro 16 no app, 17 na web), porque o app usava os instantes médios e a web resolve os verdadeiros. Agora `nextFirstQuarter`/`nextFullMoon`/`nextLastQuarter` (`lib/moon/moon_phase.dart`) resolvem para a elongação verdadeira de 90°/180°/270° via novo `MoonCalculator.truePhaseNear` (`lib/services/moon_calculator.dart`, varredura de ±36 h e bissecção sobre o ciclo desenrolado, como o `findPhaseEvent` da web); se o instante verdadeiro já passou, vale o do ciclo seguinte. Valores conferidos em Recife: primeiro quarto 17/12 (verdadeiro 05:43 UTC, modelo 06:14), Lua cheia 23/12 local (24/12 01:28 UTC, modelo 01:37), último quarto 30/12 (19:00 UTC, modelo 18:49). Testes atualizados (`moon_phase_name_test`, `calendar_phase_catalog_test`, `phase_dates_calendar_type_test`) e novo teste em `web_alignment_test` travando os três instantes a menos de 1 h dos valores astronômicos de dezembro de 2026. Total: 139 testes passando (138 anteriores + 1 novo); `flutter analyze` sem problemas (Flutter 3.24.5). Nada enviado ao GitHub nem compilado: o envio desta versão alinhada aguarda a decisão de Allyson, como já perguntado na conversa.
