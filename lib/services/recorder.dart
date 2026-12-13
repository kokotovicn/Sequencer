import 'dart:typed_data';

import 'package:flutter/services.dart';

const _channel = MethodChannel('sequencer/recorder');

class Recording {
  Recording(this.samples, this.sampleRate, this.startNanos);

  final Float32List samples;
  final double sampleRate;
  final int startNanos;

  int nanosAt(int index) =>
      startNanos + (index * 1000000000 / sampleRate).round();

  int indexAt(int nanos) =>
      ((nanos - startNanos) * sampleRate / 1000000000).round();
}

Future<bool> requestMic() async {
  try {
    return await _channel.invokeMethod<bool>('requestMic') ?? false;
  } catch (e) {
    return false;
  }
}

Future<bool> startRec() async {
  try {
    return await _channel.invokeMethod<bool>('startRec') ?? false;
  } catch (e) {
    return false;
  }
}

Future<Recording?> stopRec() async {
  try {
    final result = await _channel.invokeMethod<Map>('stopRec');
    if (result == null) return null;
    return Recording(
      result['samples'] as Float32List,
      (result['sampleRate'] as num).toDouble(),
      (result['startNanos'] as num).toInt(),
    );
  } catch (e) {
    return null;
  }
}
