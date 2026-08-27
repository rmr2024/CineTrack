import 'package:flutter/material.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/settings_repository.dart';

class ProfileProvider extends ChangeNotifier {
  final SettingsRepository _repository;
  late UserProfile _profile;

  ProfileProvider(this._repository) {
    _profile = _repository.getProfile();
  }

  UserProfile get profile => _profile;
  String get name => _profile.name;

  Future<void> updateName(String name) async {
    _profile = _profile.copyWith(name: name);
    await _repository.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> toggleFavoriteGenre(String genre) async {
    final genres = List<String>.from(_profile.favoriteGenres);
    if (genres.contains(genre)) {
      genres.remove(genre);
    } else {
      genres.add(genre);
    }
    _profile = _profile.copyWith(favoriteGenres: genres);
    await _repository.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> toggleFavoriteDirector(String director) async {
    final directors = List<String>.from(_profile.favoriteDirectors);
    if (directors.contains(director)) {
      directors.remove(director);
    } else {
      directors.add(director);
    }
    _profile = _profile.copyWith(favoriteDirectors: directors);
    await _repository.saveProfile(_profile);
    notifyListeners();
  }

  Future<void> toggleFavoriteActor(String actor) async {
    final actors = List<String>.from(_profile.favoriteActors);
    if (actors.contains(actor)) {
      actors.remove(actor);
    } else {
      actors.add(actor);
    }
    _profile = _profile.copyWith(favoriteActors: actors);
    await _repository.saveProfile(_profile);
    notifyListeners();
  }
}
