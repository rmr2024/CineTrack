import 'package:cine_track/data/local/hive_boxes.dart';
import 'package:cine_track/data/models/wishlist_item.dart';

class WishlistRepository {
  List<WishlistItem> getAll() {
    return HiveBoxes.wishlistBox.values.toList()
      ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  }

  bool isInWishlist(int movieId) {
    return HiveBoxes.wishlistBox.values.any((item) => item.movieId == movieId);
  }

  Future<void> add(WishlistItem item) async {
    await HiveBoxes.wishlistBox.put(item.movieId, item);
  }

  Future<void> remove(int movieId) async {
    await HiveBoxes.wishlistBox.delete(movieId);
  }

  int get count => HiveBoxes.wishlistBox.length;
}
