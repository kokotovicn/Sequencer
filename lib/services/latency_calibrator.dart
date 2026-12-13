import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/host_clock.dart';
import 'package:sequencer/services/recorder.dart';

const _clicks = 6;
const _quietMs = 300;
const _leadMs = 400;
const _spacingMs = 600;
const _windowMs = 450;
const _snare = 1;

Future<int?> measureLatency(AudioEngine engine) async {
  if (!await startRec()) return null;
  await Future.delayed(Duration(milliseconds: _quietMs));
  double offsetSum = 0;
  int offsetCount = 0;
  final sampler = Timer.periodic(Duration(milliseconds: 2), (timer) {
    offsetSum += hostNanos() - engine.framesConsumed * 1000000000 / sampleRate;
    offsetCount++;
  });

  final firstFrame = engine.framesProduced + _leadMs * sampleRate ~/ 1000;
  final frames = <int>[];
  for (int i = 0; i < _clicks; i++) {
    frames.add(firstFrame + i * _spacingMs * sampleRate ~/ 1000);
  }

  for (int i = 0; i < frames.length; i++) {
    engine.drumHit(_snare, frames[i]);
  }

  await Future.delayed(
    Duration(milliseconds: _clicks * _spacingMs + _leadMs + _windowMs),
  );

  sampler.cancel();

  final recording = await stopRec();
  if (recording == null || offsetCount == 0) return null;

  final offset = offsetSum / offsetCount;
  final latencies = await compute(_latencies, (recording, offset, frames));

  if (latencies.length < 4) return null;

  latencies.sort();
  final median = latencies[latencies.length ~/ 2];
  final agreeing = latencies.where((l) => (l - median).abs() <= 10).length;
  if (agreeing < 4) return null;
  return median.round();
}

List<double> _latencies((Recording, double, List<int>) input) {
  List<double> latencies = [];

  final recording = input.$1;
  final offset = input.$2;
  final frames = input.$3;

  final envelope = _envelope(recording.samples, recording.sampleRate);
  final quietEnd = recording
      .indexAt(handoff(offset, frames.first).round())
      .clamp(1, envelope.length);
  final floor = _percentile(envelope.sublist(0, quietEnd), 0.95);
  final window = (_windowMs * recording.sampleRate / 1000).round();

  for (final frame in frames) {
    final handoffNanos = handoff(offset, frame).round();
    final start = recording.indexAt(handoffNanos);
    final end = start + window;
    if (start < 0 || end > envelope.length) continue;

    double peak = 0;
    for (int i = start; i < end; i++) {
      peak = max(peak, envelope[i]);
    }
    if (peak <= 0 || peak < floor * 8) continue;

    final threshold = floor + 0.3 * (peak - floor);
    int onset = start;
    while (envelope[onset] < threshold) {
      onset++;
    }
    latencies.add((recording.nanosAt(onset) - handoffNanos) / 1e6);
  }
  return latencies;
}

Float64List _envelope(Float32List samples, double sampleRate) {
  final width = max(1, (sampleRate / 2000).round());
  final envelope = Float64List(samples.length);
  double sum = 0;
  for (int i = 1; i < samples.length; i++) {
    sum += (samples[i] - samples[i - 1]).abs();
    if (i > width) {
      sum -= (samples[i - width] - samples[i - width - 1]).abs();
    }
    envelope[i] = sum / width;
  }
  return envelope;
}

double _percentile(List<double> values, double p) {
  final copy = List.of(values)..sort();
  return copy[((values.length - 1) * p).round()];
}

double handoff(double offset, int frame) {
  return offset + frame * 1e9 / sampleRate;
}
