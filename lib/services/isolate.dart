import 'dart:isolate';
import 'dart:typed_data';
import 'dart:math';

import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/isolate_commands.dart';

const int int16min = -32768;
const int int16max = 32767;
const int scale = 32768;

const double masterGain = 0.5;

class DrumVoice {
  Int16List samples;
  double volume;
  int position;

  DrumVoice(this.samples, this.volume, this.position);
}

Int16List readWav(ByteData data) {
  int offset = 12;

  while (offset + 8 <= data.lengthInBytes) {
    final String id = String.fromCharCodes([
      data.getUint8(offset),
      data.getUint8(offset + 1),
      data.getUint8(offset + 2),
      data.getUint8(offset + 3),
    ]);
    final int size = data.getUint32(offset + 4, Endian.little);
    if (id == 'data') {
      int count = size ~/ 2;
      Int16List samples = Int16List(count);
      for (int i = 0; i < count; i++) {
        samples[i] = data.getInt16(offset + 8 + i * 2, Endian.little);
      }
      return samples;
    }
    offset += 8 + size + (size & 1);
  }

  throw StateError('Data chunk not found');
}

void entry((SendPort, List<ByteData>) args) {
  SendPort sendPort = args.$1;
  List<ByteData> drumData = args.$2;

  List<Int16List> drumSamples = drumData.map(readWav).toList();

  int framesProduced = 0;

  List<DrumVoice> drumVoices = [];

  ReceivePort receivePort = ReceivePort();
  sendPort.send(receivePort.sendPort);

  receivePort.listen((message) {
    final command = message as Command;
    switch (command) {
      case PlayDrum():
        drumVoices.add(
          DrumVoice(
            drumSamples[command.drum],
            command.volume,
            min(framesProduced - command.frame, 0),
          ),
        );
        break;
      case Render():
        Uint8List chunk = renderChunk(framesProduced, drumVoices);
        framesProduced += chunkFrames;
        sendPort.send(chunk);
        break;
    }
  });
}

void mixDrums(Float32List mix, List<DrumVoice> drumVoices) {
  for (int i = 0; i < mix.length; i++) {
    for (DrumVoice voice in drumVoices) {
      int index = voice.position + i;
      if (0 <= index && index < voice.samples.length) {
        mix[i] += voice.samples[index] / scale * voice.volume;
      }
    }
  }
  for (DrumVoice voice in drumVoices) {
    voice.position += mix.length;
  }
  drumVoices.removeWhere((voice) => voice.position >= voice.samples.length);
}

Uint8List renderChunk(int startFrame, List<DrumVoice> drumVoices) {
  Float32List mix = Float32List(chunkFrames);
  mixDrums(mix, drumVoices);

  Int16List output = Int16List(chunkFrames);
  for (int i = 0; i < mix.length; i++) {
    int sample = (mix[i] * scale * masterGain)
        .round()
        .clamp(int16min, int16max)
        .toInt();
    output[i] = sample;
  }
  return output.buffer.asUint8List();
}
