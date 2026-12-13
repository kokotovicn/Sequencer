import 'package:flutter/foundation.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/latency_calibrator.dart';
import 'package:sequencer/services/recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CalibrationError { noMicrophone, failed }

class LatencyProvider extends ChangeNotifier {
  LatencyProvider(this._engine);

  static const minDelayMs = -300;
  static const maxDelayMs = 300;

  final AudioEngine _engine;
  final _prefs = SharedPreferencesAsync();

  int _measuredMs = 0;
  bool _measured = false;
  int _delayMs = 0;
  bool _calibrating = false;

  int get measuredMs => _measuredMs;
  bool get measured => _measured;
  int get delayMs => _delayMs;
  int get totalMs => _measuredMs + _delayMs;
  bool get calibrating => _calibrating;

  Future<void> load() async {
    final saved = await _prefs.getInt('measured_ms');
    _measured = saved != null;
    _measuredMs = saved ?? 0;
    _delayMs = await _prefs.getInt('delay_ms') ?? 0;
  }

  void changeDelay(int change) {
    _delayMs = (_delayMs + change).clamp(minDelayMs, maxDelayMs);
    _prefs.setInt('delay_ms', _delayMs);
    notifyListeners();
  }

  Future<CalibrationError?> calibrate() async {
    if (_calibrating) return null;
    if (!await requestMic()) return CalibrationError.noMicrophone;

    _calibrating = true;
    notifyListeners();

    final measured = await measureLatency(_engine);
    if (measured != null) {
      _measuredMs = measured;
      _measured = true;
      _prefs.setInt('measured_ms', measured);
    }

    _calibrating = false;
    notifyListeners();
    return measured == null ? CalibrationError.failed : null;
  }
}
