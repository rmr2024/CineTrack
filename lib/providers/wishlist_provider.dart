import 'package:flutter/material.dart';
import '../data/models/wishlist_item.dart';
import '../data/repositories/wishlist_repository.dart';

class WishlistProvider extends ChangeNotifier {
  final WishlistRepository _repository;

  WishlistProvider(this._repository);

  List<WishlistItem> get items => _repository.getAll();
  int get count => _repository.count;

  bool isInWishlist(int movieId) => _repository.isInWishlist(movieId);

  Future<void> addToWishlist(WishlistItem item) async {
    await _repository.add(item);
    notifyListeners();
  }

  Future<void> removeFromWishlist(int movieId) async {
    await _repository.remove(movieId);
    notifyListeners();
  }

  Future<void> toggleWishlist({
    required int movieId,
    required String title,
    String? posterPath,
    String? backdropPath,
    double voteAverage = 0.0,
    String? releaseDate,
    List<String> genres = const [],
  }) async {
    if (isInWishlist(movieId)) {
      await removeFromWishlist(movieId);
    } else {
      await addToWishlist(WishlistItem(
        movieId: movieId,
        addedAt: DateTime.now(),
        title: title,
        posterPath: posterPath,
        backdropPath: backdropPath,
        voteAverage: voteAverage,
        releaseDate: releaseDate,
        genres: genres,
      ));
    }
  }
}
