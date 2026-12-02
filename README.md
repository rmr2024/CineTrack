# CineTrack



https://github.com/user-attachments/assets/1c1c48cf-5588-4f18-9f0c-e89e1fcca95c


CineTrack is a Flutter application for tracking films: what you have watched, what you want to watch, how you rated it, and the moments you want to use in fan edits. It uses The Movie Database (TMDB) for film data and stores the user's diary locally on the device.

## Features

- **Home dashboard:** time-based greeting, summary statistics, a carousel of recently watched films and quick navigation.
- **Discovery:** TMDB search with debounced input, multi-select genre filters and a responsive poster grid.
- **Film details:** backdrop and poster, cast and director, and actions to add to the wishlist, mark as watched or open the Edit Lab.
- **Wishlist:** swipe to remove with undo, and one-tap "mark as watched" to move a film to the diary.
- **Diary:** a reverse-chronological viewing log with filters by viewing method and year, and a validated entry form with rating.
- **Edit Lab:** trending timestamps, per-film moments and an editable template builder for fan edits.
- **Statistics:** theatre versus home split, genre distribution and top-rated films, all derived from the diary.
- **Profile and settings:** light and dark themes, favourite genres and application information.

## Technology

| Area | Technology |
|---|---|
| Framework | Flutter (stable channel) |
| State management | Provider (`ChangeNotifier`) |
| Networking | TMDB REST API through Dio; API key loaded with `flutter_dotenv` |
| Storage | Hive for local persistence, `shared_preferences` for flags |
| Charts and UI | `fl_chart`, `google_fonts`, `flutter_animate`, `animations` |
| Testing | `flutter_test`, `mocktail` |

## Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- A TMDB API key from [themoviedb.org](https://www.themoviedb.org/settings/api)
- For Windows builds: Developer Mode enabled (`start ms-settings:developers`)

## Getting started

1. Create a `.env` file in the project root (see `.env.example`; the file is excluded from Git):

   ```
   TMDB_API_KEY=your_key_here
   TMDB_BASE_URL=https://api.themoviedb.org/3
   TMDB_IMAGE_BASE_URL=https://image.tmdb.org/t/p
   ```

2. Install dependencies and generate the Hive adapters:

   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```

3. Run the application:

   ```bash
   flutter run
   ```

## Testing and verification

```bash
flutter analyze     # static analysis
flutter test        # unit and widget tests
flutter build web   # release web build
```

## Project structure

```
lib/
  main.dart, app.dart  Entry point and application setup
  core/                Theme, constants, utilities and networking
  data/                Hive models, repositories and local storage
  providers/           ChangeNotifier state
  screens/             Splash, home, discovery, film details, wishlist,
                       diary, Edit Lab, statistics and profile
  widgets/             Reusable UI components
  routing/             Application router and named routes
test/
  models/, validators/, providers/
```

## Acknowledgements

Film data is provided by [TMDB](https://www.themoviedb.org/). This product uses the TMDB API but is not endorsed or certified by TMDB.
