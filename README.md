# CineTrack

A cinematic Flutter app for tracking movies watched, wishlisted, reviewed, and edited into fan-edit timestamp templates — with a Netflix-inspired dark theme.

## Features

- **Home Dashboard** — time-based greeting, live stat chips, recently-watched carousel, quick navigation.
- **Discovery** — debounced TMDB search, multi-select genre filters, responsive poster grid.
- **Movie Details** — hero backdrop, parallax poster, cast/director, animated wishlist heart, "mark watched" and "edit lab" flows.
- **Wishlist** — swipe-to-remove with undo, one-tap "mark as watched" → moves to Diary.
- **Diary** — reverse-chronological log, viewing method/year filters, drag-to-rate entry form with validation.
- **Edit Lab** — trending timestamps, per-movie moments, timestamp cards, editable template builder.
- **Statistics** — donut (theatre/home split), genre bar chart, top-rated movies, all derived from your diary.
- **Profile & Settings** — animated theme toggle (light/dark), favorite genres, app info.

## Tech Stack

- Flutter (stable) + Provider (ChangeNotifier)
- TMDB REST API via Dio (`flutter_dotenv` for the API key)
- Hive for local persistence, `shared_preferences` for flags
- `fl_chart` charts, `google_fonts` typography, `flutter_animate`/`animations` motion
- `mocktail` + `flutter_test` for tests

## Setup

1. Add a TMDB API key to `.env` (copy `.env` — it is git-ignored):

```
TMDB_API_KEY=your_key_here
TMDB_BASE_URL=https://api.themoviedb.org/3
TMDB_IMAGE_BASE_URL=https://image.tmdb.org/t/p
```

2. `flutter pub get`
3. `dart run build_runner build --delete-conflicting-outputs` (regenerates Hive adapters)
4. `flutter run`

> **Windows note:** building for Windows requires Developer Mode enabled (`start ms-settings:developers`).

## Verification

```bash
flutter analyze          # should report: No issues found
flutter test             # unit + widget tests
flutter build web        # release web build
```

## Architecture

```
lib/
  main.dart / app.dart
  core/        theme, constants, utils, network
  data/        models (Hive), repositories, local
  providers/   ChangeNotifier state
  screens/     splash, home, discovery, movie_details,
               wishlist, diary, editlab, statistics, profile
  widgets/     reusable cinematic widgets
  routing/     AppRouter + named routes
test/
  models/ validators/ providers/
```

## AI Agent backend

`agent/` contains **CineTrack Agent**, a separate Python (FastAPI) service: a conversational movie-recommendation agent with LLM tool calling, persistent memory, sentence embeddings and an eval suite. It does not change the Flutter app; it shares the same TMDB key from `.env`. See [agent/README.md](agent/README.md).
