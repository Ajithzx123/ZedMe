import 'package:project2027/data/services/legacy_importer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads the old tracker's data from `shared_preferences`.
class PrefsLegacySource implements LegacyPrefsSource {
  PrefsLegacySource(this._prefs);

  final SharedPreferences _prefs;

  @override
  Future<String?> readString(String key) async => _prefs.getString(key);
}
