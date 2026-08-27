import 'package:flutter/material.dart';

import '../screens/splash/splash_screen.dart';
import '../screens/home/home_shell.dart';
import '../screens/movie_details/movie_details_screen.dart';
import '../screens/diary/diary_entry_form_screen.dart';
import '../screens/editlab/movie_edit_moments_screen.dart';
import '../screens/editlab/edit_template_form_screen.dart';
import '../core/constants/route_names.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case RouteNames.home:
        return MaterialPageRoute(builder: (_) => const HomeShell());
      case RouteNames.discovery:
        return MaterialPageRoute(builder: (_) => const HomeShell(initialTab: 1));
      case RouteNames.movieDetails:
        final args = settings.arguments as Map<String, dynamic>?;
        final movieId = args?['movieId'] as int? ?? 0;
        return MaterialPageRoute(
          builder: (_) => MovieDetailsScreen(movieId: movieId),
        );
      case RouteNames.wishlist:
        return MaterialPageRoute(builder: (_) => const HomeShell(initialTab: 2));
      case RouteNames.diary:
        return MaterialPageRoute(builder: (_) => const HomeShell(initialTab: 3));
      case RouteNames.diaryEntry:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => DiaryEntryFormScreen(
            prefillMovieId: args?['movieId'] as int?,
            prefillTitle: args?['title'] as String?,
            prefillPosterPath: args?['posterPath'] as String?,
            prefillBackdropPath: args?['backdropPath'] as String?,
            prefillGenres: args?['genres'] as List<String>?,
            prefillReleaseDate: args?['releaseDate'] as String?,
          ),
        );
      case RouteNames.editLab:
        return MaterialPageRoute(builder: (_) => const HomeShell(initialTab: 4));
      case RouteNames.editLabMovie:
        final args = settings.arguments as Map<String, dynamic>?;
        final movieId = args?['movieId'] as int? ?? 0;
        return MaterialPageRoute(
          builder: (_) => MovieEditMomentsScreen(movieId: movieId),
        );
      case RouteNames.editLabTemplate:
        return MaterialPageRoute(builder: (_) => const EditTemplateFormScreen());
      case RouteNames.statistics:
        return MaterialPageRoute(builder: (_) => const HomeShell(initialTab: 5));
      case RouteNames.profile:
        return MaterialPageRoute(builder: (_) => const HomeShell(initialTab: 6));
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}
