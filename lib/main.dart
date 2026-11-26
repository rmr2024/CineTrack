import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/constants/api_constants.dart';
import 'core/network/api_client.dart';
import 'data/local/hive_boxes.dart';
import 'data/models/diary_entry.dart';
import 'data/models/edit_template.dart';
import 'data/models/timestamp.dart';
import 'data/models/user_profile.dart';
import 'data/models/wishlist_item.dart';
import 'data/repositories/diary_repository.dart';
import 'data/repositories/editlab_repository.dart';
import 'data/repositories/movie_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/repositories/wishlist_repository.dart';
import 'providers/diary_provider.dart';
import 'providers/editlab_provider.dart';
import 'providers/movie_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/stats_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/wishlist_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (ApiConstants.apiKey.isEmpty) {
    debugPrint('TMDB_API_KEY not set: run with --dart-define=TMDB_API_KEY=<key>. Movie search will fail.');
  }

  await Hive.initFlutter();
  Hive.registerAdapter(WishlistItemAdapter());
  Hive.registerAdapter(DiaryEntryAdapter());
  Hive.registerAdapter(ViewingMethodAdapter());
  Hive.registerAdapter(EditTimestampAdapter());
  Hive.registerAdapter(TimestampLabelAdapter());
  Hive.registerAdapter(EditTemplateAdapter());
  Hive.registerAdapter(UserProfileAdapter());

  await HiveBoxes.init();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  final apiClient = ApiClient();
  final movieRepository = MovieRepository(apiClient);
  final wishlistRepository = WishlistRepository();
  final diaryRepository = DiaryRepository();
  final editLabRepository = EditLabRepository();
  final settingsRepository = SettingsRepository();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider(settingsRepository)),
        ChangeNotifierProvider(create: (_) => ProfileProvider(settingsRepository)),
        ChangeNotifierProvider(create: (_) => WishlistProvider(wishlistRepository)),
        ChangeNotifierProvider(create: (_) => DiaryProvider(diaryRepository)),
        ChangeNotifierProvider(create: (_) => MovieProvider(movieRepository)),
        ChangeNotifierProvider(create: (_) => EditLabProvider(editLabRepository)),
        ChangeNotifierProvider(
          create: (_) => StatsProvider(
            diaryProvider: DiaryProvider(diaryRepository),
          ),
        ),
      ],
      child: const CineTrackApp(),
    ),
  );
}
