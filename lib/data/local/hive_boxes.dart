import 'package:hive/hive.dart';
import '../models/diary_entry.dart';
import '../models/edit_template.dart';
import '../models/timestamp.dart';
import '../models/user_profile.dart';
import '../models/wishlist_item.dart';

class HiveBoxes {
  HiveBoxes._();

  static late Box<WishlistItem> wishlistBox;
  static late Box<DiaryEntry> diaryBox;
  static late Box<EditTimestamp> timestampBox;
  static late Box<EditTemplate> templateBox;
  static late Box<UserProfile> profileBox;
  static late Box settingsBox;

  static Future<void> init() async {
    wishlistBox = await Hive.openBox<WishlistItem>('wishlist');
    diaryBox = await Hive.openBox<DiaryEntry>('diary');
    timestampBox = await Hive.openBox<EditTimestamp>('timestamps');
    templateBox = await Hive.openBox<EditTemplate>('templates');
    profileBox = await Hive.openBox<UserProfile>('profile');
    settingsBox = await Hive.openBox('settings');
  }
}
