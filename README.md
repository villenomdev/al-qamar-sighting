# Al-Qamar Sighting — رؤية القمر

**Al-Qamar Sighting** (رؤية القمر, *Ru'yat al-Qamar* — "o avistamento da
Lua") é um aplicativo Android, feito em Flutter, para **catalogar
visualizações da Lua (hilal)** feitas pelo usuário e acompanhar o início
dos meses do calendário islâmico. O tema visual é islâmico, azul-marinho
e dourado, no estilo "Alcorão azul", com a caligrafia árabe رؤية القمر
como cabeçalho.

## O que o app faz

- **Início:** Lua realista na fase atual, horários de nascer e pôr da
  Lua e a lista "Datas das fases" do ciclo: Crescente (avistamento),
  Primeiro quarto, Lua cheia, Último quarto, Urjoon al-qadeem,
  Conjunção e Início do próximo mês (previsto). Todos os dados são
  calculados para a localidade escolhida.
- **Local:** escolha entre os 196 países e até 100 cidades por país
  (15.242 cidades no total, capitais primeiro), com busca de cidade,
  GPS ou local personalizado (nome + latitude/longitude).
- **Calendário:** grade mensal com a Lua realista de cada dia dentro de
  blocos dourados, de janeiro de 1800 a dezembro de 2200. Toque num dia
  para marcar "Lua visualizada" ou "Lua não visualizada" e anexar uma
  foto da câmera ou da galeria — cada foto fica atrelada ao seu dia.
  Abaixo da grade, um catálogo com as principais fases daquele mês
  (incluindo o Urjoon al-qadeem) e a citação de Surah Al-Baqarah 189:
  *"Perguntam-te pelas luas crescentes. Dize: São marcas do tempo para
  a humanidade e também para a peregrinação..."*
- **Três calendários:** Gregoriano, Hijrah (islâmico tabular) e Persa
  (Jalali, com conversão em camadas: era Borji 1220–1303, tabela
  oficial moderna de bissextos 1304–1498 e cálculo de reserva fora
  dessa faixa). A escolha muda as datas do Calendário e da lista de
  fases.
- **Mapa de visibilidade (Odeh 2006):** mapa-múndi com as seis zonas
  de visibilidade do crescente para o mês Hijri escolhido, no estilo
  do HilalMap, com o instante da conjunção, legenda e download do mapa
  em PNG. Não é um mapa dos locais de observação do usuário.
- **Lembretes:** alertas das principais fases da Lua (até o Urjoon
  al-qadeem) e lembretes próprios com data, hora e texto livre, com
  notificações locais no aparelho.
- **Backup:** exportar e importar um arquivo JSON com as configurações
  da interface, os alertas e lembretes e as fotos do calendário, cada
  foto atrelada à sua data.
- **FAQ:** perguntas frequentes sobre as fases, a conjunção, o hilal, o
  método de observação do Urjoon al-qadeem, o mapa, o critério de Odeh
  (2006) e o objetivo do app.
- **Interface:** 15 idiomas (português, espanhol, italiano, inglês,
  francês, alemão, árabe, persa, urdu, hindi, bengali, pashto, bahasa
  indonesia, turco e russo, com RTL nos idiomas de alfabeto árabe),
  quatro temas (Claro, Aqua, Alcorão Azul e Preto) e tamanho de fonte
  ajustável.

## Cálculos da Lua

- Posição lunar de baixa precisão (Meeus, cap. 47), nascer/pôr da Lua,
  pôr do Sol e conjunção verdadeira por bissecção.
- Critério de visibilidade de Odeh (2006), em seis zonas: fácil a olho
  nu; pode precisar de auxílio óptico; só com auxílio óptico; Lua sobre
  o horizonte, não visível; Lua já se pôs; antes da conjunção. É uma
  aproximação (±~1° nas fronteiras das zonas).
- Calendário islâmico tabular (kuwaitiano): o início observado do mês
  pode diferir um dia.
- Sem banco de fusos horários: o horário local é estimado pela
  longitude do lugar escolhido.

## Compilar o APK

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

O workflow do GitHub Actions (`.github/workflows/build-apk.yml`) compila
automaticamente a cada push na `main` e publica o APK como artefato com
o nome **`al-qamar-sighting.apk`**. Não há segredos nem chaves de API.
O repositório guarda só arquivos de texto: o scaffold Android é gerado
no CI e as imagens (caligrafia e ícone) vão em base64 (`.b64`) e são
decodificadas antes da compilação.

---

## English

**Al-Qamar Sighting** (رؤية القمر, *Ru'yat al-Qamar* — "the sighting of
the Moon") is an Android app, built with Flutter, to **catalog Moon
sightings (hilal)** made by the user and follow the start of the months
of the Islamic calendar. The visual theme is Islamic navy blue and
gold, in the "Blue Quran" style, with the Arabic calligraphy رؤية القمر
as the header.

### Features

- **Home:** realistic Moon in its current phase, moonrise and moonset
  times, and the "Phase dates" list of the cycle: Crescent (sighting),
  First quarter, Full Moon, Last quarter, Urjoon al-qadeem,
  Conjunction and Start of next month (expected). All data is computed
  for the selected location.
- **Location:** pick from all 196 countries and up to 100 cities per
  country (15,242 cities in total, capitals first), with city search,
  GPS, or a custom location (name + latitude/longitude).
- **Calendar:** monthly grid with a realistic Moon for each day inside
  gold blocks, from January 1800 to December 2200. Tap a day to mark
  "Moon sighted" or "Moon not sighted" and attach a photo from the
  camera or gallery — each photo stays tied to its day. Below the grid,
  a catalog of that month's main phases (including Urjoon al-qadeem)
  and the quote from Surah Al-Baqarah 189.
- **Three calendars:** Gregorian, Hijri (tabular Islamic) and Persian
  (Jalali, with layered conversion: Borji era 1220–1303, modern
  official leap-year table 1304–1498, and a fallback calculation
  outside that range). The choice changes the Calendar dates and the
  phase list.
- **Visibility map (Odeh 2006):** world map with the six crescent
  visibility zones for the chosen Hijri month, in the style of
  HilalMap, with the conjunction instant, legend and PNG map download.
  It is not a map of the user's observation places.
- **Reminders:** alerts for the main Moon phases (up to Urjoon
  al-qadeem) and your own reminders with date, time and free text, as
  local notifications on the device.
- **Backup:** export and import a JSON file with the interface
  settings, phase alerts and reminders, and the calendar photos, each
  photo tied to its date.
- **FAQ:** frequently asked questions about the phases, conjunction,
  hilal, the Urjoon al-qadeem observation method, the map, the Odeh
  (2006) criterion and the purpose of the app.
- **Interface:** 15 languages (Portuguese, Spanish, Italian, English,
  French, German, Arabic, Persian, Urdu, Hindi, Bengali, Pashto,
  Bahasa Indonesia, Turkish and Russian, with RTL for Arabic-script
  languages), four themes (Light, Aqua, Blue Quran and Black) and
  adjustable font size.

### Moon calculations

- Low-precision lunar position (Meeus, ch. 47), moonrise/moonset,
  sunset and true conjunction by bisection.
- Odeh (2006) visibility criterion, in six zones: easy for naked-eye
  sighting; may need optical aids; only visible using optical aids;
  Moon over the horizon, not visible; Moon has set; before
  conjunction. It is an approximation (±~1° on the zone boundaries).
- Tabular (Kuwaiti) Islamic calendar: the observed month start can
  differ by a day.
- No timezone database: local time is estimated from the longitude of
  the selected place.

### Build the APK

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

The GitHub Actions workflow (`.github/workflows/build-apk.yml`) builds
automatically on every push to `main` and publishes the APK as an
artifact named **`al-qamar-sighting.apk`**. No secrets or API keys are
needed. The repository holds text files only: the Android scaffold is
generated in CI and the images (calligraphy and icon) are stored
base64-encoded (`.b64`) and decoded before building.
