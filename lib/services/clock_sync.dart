import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

const int _keepBest = 3;
const int _maxUncertaintyMicros = 60000;
const int _maxSpreadMicros = 5000;
const int _maxJumpMicros = 1000000;
const int _maxCorrectionMicros = 1500;

class ClockSync {
  ClockSync(String uid) {
    _ref = FirebaseDatabase.instance.ref("clock/$uid");
  }

  late DatabaseReference _ref;

  final _watch = Stopwatch()..start();
  int? _offset;
  bool _reliable = false;
  int _runs = 0;
  bool _busy = false;

  int? get serverNowMicros =>
      _offset != null ? _watch.elapsedMicroseconds + _offset! : null;

  void start() {
    _acquire();

    Timer.periodic(Duration(seconds: 30), (timer) {
      _run(7, Duration(milliseconds: 250));
    });
  }

  Future<void> _acquire() async {
    await _run(5, Duration(milliseconds: 40));
    for (int i = 0; i < 3; i++) {
      if (_reliable) break;

      await _run(8, Duration(milliseconds: 40));
    }

    _reliable = true;
  }

  Future<void> _run(int samples, Duration gap) async {
    if (_busy) return;
    List<Map<String, int>> measurements = [];

    _busy = true;

    for (int i = 0; i < samples; i++) {
      final measurement = await _measure();

      if (i > 0 && measurement != null) {
        measurements.add(measurement);
      }

      await Future.delayed(gap);
    }

    _busy = false;

    if (measurements.isEmpty) return;

    measurements.sort((a, b) => a['rtt']!.compareTo(b['rtt']!));
    List<Map<String, int>> best = measurements.take(_keepBest).toList();
    best.sort((a, b) => a['offset']!.compareTo(b['offset']!));

    final spread = best.last['offset']! - best.first['offset']!;
    final uncertainty = measurements.first['rtt']! ~/ 2;
    final good =
        uncertainty <= _maxUncertaintyMicros && spread <= _maxSpreadMicros;

    _runs++;
    final offset = best[best.length ~/ 2]['offset']!;

    final previous = _offset;

    if ((previous == null || !_reliable) ||
        (uncertainty < _maxUncertaintyMicros &&
            (offset - previous).abs() > _maxJumpMicros)) {
      _offset = offset;
    } else if (good) {
      _offset =
          previous +
          (offset - previous).clamp(
            -_maxCorrectionMicros,
            _maxCorrectionMicros,
          );
    }

    if (!_reliable && good && _runs >= 2) _reliable = true;
  }

  Future<Map<String, int>?> _measure() async {
    try {
      int t0 = _watch.elapsedMicroseconds;
      await _ref.set(ServerValue.timestamp).timeout(Duration(seconds: 8));
      int t1 = _watch.elapsedMicroseconds;

      final num serverTime =
          (await _ref.get().timeout(Duration(seconds: 8))).value as num;

      return {
        'rtt': t1 - t0,
        'offset': serverTime.toInt() * 1000 - ((t0 + t1) ~/ 2),
      };
    } catch (e) {
      return null;
    }
  }
}
