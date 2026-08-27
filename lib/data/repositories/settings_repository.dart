import 'package:cine_track/data/local/hive_boxes.dart';
import 'package:cine_track/data/models/user_profile.dart';

class SettingsRepository {
  UserProfile getProfile() {
    return HiveBoxes.profileBox.get('user') ?? UserProfile();
  }

  Future<void> saveProfile(UserProfile profile) async {
    await HiveBoxes.profileBox.put('user', profile);
  }

  String getThemeMode() {
    return HiveBoxes.settingsBox.get('themeMode', defaultValue: 'dark');
  }

  Future<void> setThemeMode(String mode) async {
    await HiveBoxes.settingsBox.put('themeMode', mode);
  }

  bool get hasSeenOnboarding {
    return HiveBoxes.settingsBox.get('hasSeenOnboarding', defaultValue: false);
  }

  Future<void> setHasSeenOnboarding(bool value) async {
    await HiveBoxes.settingsBox.put('hasSeenOnboarding', value);
  }
}
