# Copilot / AI Instructions for App Mareas

Short, actionable guidance to help AI coding agents be immediately productive in this repo.

- Big picture:
  - Single-screen Flutter app structured around three main UI components: `HomeScreen`, `DetailScreen`, and `MapScreen` (see `lib/screens/`).
  - The canonical data model is a global, mutable list `playasCantabrico` in `lib/data/playas_cantabrico.dart`. UI and services mutate this list directly and persist it.
  - Persistence is local via `shared_preferences` (see `lib/services/beaches_storage.dart` and `lib/services/favorites_service.dart`). `BeachesStorage.inicializar()` is awaited in `main()` before `runApp()` — do not remove this initialization.

- Key files to inspect or change (examples):
  - [lib/main.dart](lib/main.dart) — app entry; awaits `BeachesStorage.inicializar()`.
  - [lib/data/playas_cantabrico.dart](lib/data/playas_cantabrico.dart) — source of truth: list of beach maps with keys `nombre`, `municipio`, `zona`, `lat`, `lng`, optional `webcam`.
  - [lib/services/beaches_storage.dart](lib/services/beaches_storage.dart) — stores JSON under key `playas_guardadas` using `SharedPreferences`.
  - [lib/services/favorites_service.dart](lib/services/favorites_service.dart) — favorites saved as `StringList` under key `playas_favoritas`.
  - [lib/services/weather_service.dart](lib/services/weather_service.dart) — fetches two external APIs (open-meteo & marine-api); returns a map with `ahora` and `pronostico` keys. Note indexing assumptions (uses `forecast_days=5` and `i*24+12`).
  - [lib/screens/home_screen.dart](lib/screens/home_screen.dart) — uses `ReorderableListView` and calls `BeachesStorage.guardar()` after reorder.
  - [lib/screens/map_screen.dart](lib/screens/map_screen.dart) — long-press to add, tap marker to delete; calls `BeachesStorage.guardar()` after changes.
  - [lib/screens/detail_screen.dart](lib/screens/detail_screen.dart) — calls `WeatherService.getDatosMaritimos()` and `FavoritesService` methods; expects fields present in each beach map.

- Project-specific conventions & pitfalls:
  - Spanish UI and identifiers: variable names, comments and text are Spanish. Keep messages consistent when editing UI strings.
  - Mutable global list pattern: `playasCantabrico` is modified in place across screens; changes are persisted by explicit calls to `BeachesStorage.guardar(playasCantabrico)`. When refactoring, update all call-sites.
  - SharedPreferences shape:
    - `playas_guardadas` — JSON-encoded List<Map<String,dynamic>>
    - `playas_favoritas` — List<String>
  - `WeatherService` assumes arrays are at least 5 days long and accesses `hourly` with `i*24+12` — be careful changing `forecast_days` or hourly alignment.
  - Image assets live under `assets/` (e.g., `assets/fondo_playa.jpg`). Keep `pubspec.yaml` asset entry intact.

- External integrations:
  - HTTP APIs: `open-meteo.com` and `marine-api.open-meteo.com` used in `WeatherService`.
  - Maps: `flutter_map` + `latlong2` with OpenStreetMap tiles (no API key). `pubspec.yaml` lists `flutter_map` and `latlong2`.
  - Native features: `url_launcher` for opening webcams; `shared_preferences` for local persistence.

- Recommended developer workflows / commands (Windows):
  - Install deps: `flutter pub get`
  - Run on connected device (or Windows): `flutter run -d windows` or `flutter run -d android`
  - Build release APK: `flutter build apk`
  - Debug hotspots: set breakpoints in `DetailScreen._cargarDatos`, `WeatherService.getDatosMaritimos`, or `BeachesStorage.inicializar()`.

- How to make safe changes (examples):
  - To add a new beach programmatically: append a Map with keys `nombre`, `lat`, `lng`, etc. to `playasCantabrico` and call `BeachesStorage.guardar(playasCantabrico)`.
  - To change the persisted schema: update `BeachesStorage.inicializar()` and `guardar()` together and migrate existing saved JSON — search for `playas_guardadas` key.
  - To change API day span: update `forecast_days` in `WeatherService` and adjust the indexing logic (`i*24+12`). Add defensive checks to avoid range errors.

- Small style notes for AI edits:
  - Preserve Spanish comments and UX text.
  - Keep mutation-and-save pattern instead of introducing a new state store unless you update all callers.
  - Avoid changing `BeachesStorage.inicializar()` order; app startup relies on it being awaited.

If anything above is unclear or you want a different tone (English vs Spanish) or to expand examples, tell me which parts to iterate on.
