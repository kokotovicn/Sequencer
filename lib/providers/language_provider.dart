import 'package:flutter/foundation.dart';
import 'package:sequencer/strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  final _prefs = SharedPreferencesAsync();
  bool _sl = false;

  bool get sl => _sl;
  Strings get strings => Strings(_sl);

  Future<void> load() async {
    _sl = await _prefs.getBool('sl') ?? false;
  }

  Future<void> setSlovene(bool sl) async {
    _sl = sl;
    notifyListeners();
    await _prefs.setBool('sl', sl);
  }
}
