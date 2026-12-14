import 'dart:collection';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:math';

import 'package:dart_melty_soundfont/synthesizer.dart';
import 'package:dart_melty_soundfont/synthesizer_settings.dart';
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

void entry((SendPort, ByteData, List<ByteData>) args) {
  SendPort sendPort = args.$1;
  ByteData sounFontData = args.$2;
  List<ByteData> drumData = args.$3;

  List<Int16List> drumSamples = drumData.map(readWav).toList();

  Synthesizer synth = Synthesizer.loadByteData(
    sounFontData,
    SynthesizerSettings(sampleRate: sampleRate),
  );

  for (int i = 0; i < layers; i++) {
    synth.processMidiMessage(
      channel: i,
      command: 0xB0,
      data1: 0x07,
      data2: 127,
    );
  }

  SplayTreeMap<int, List<NoteCommand>> noteCommands = SplayTreeMap();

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
        Uint8List chunk = renderChunk(
          synth,
          framesProduced,
          noteCommands,
          drumVoices,
        );
        framesProduced += chunkFrames;
        sendPort.send(chunk);
        break;

      case NoteCommand():
        noteCommands[command.frame] ??= [];
        noteCommands[command.frame]!.add(command);
        break;

      case AllNotesOff():
        noteCommands.clear();
        drumVoices.clear();
        synth.noteOffAll();
        break;

      case SelectPreset():
        synth.processMidiMessage(
          channel: command.channel,
          command: 0xC0,
          data1: command.preset,
          data2: 0,
        );
        break;

      case SetChannelVolume():
        synth.processMidiMessage(
          channel: command.channel,
          command: 0xB0,
          data1: 0x07,
          data2: command.volume,
        );
        break;
    }
  });
}

void applyCommand(Synthesizer synth, NoteCommand command) {
  switch (command) {
    case NoteOn():
      synth.noteOn(
        channel: command.channel,
        key: command.key,
        velocity: command.velocity,
      );
      break;
    case NoteOff():
      synth.noteOff(channel: command.channel, key: command.key);
      break;
  }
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

Uint8List renderChunk(
  Synthesizer synth,
  int startFrame,
  SplayTreeMap<int, List<NoteCommand>> pendingNotes,
  List<DrumVoice> drumVoices,
) {
  Float32List mix = Float32List(chunkFrames);
  mixDrums(mix, drumVoices);

  final left = Float32List(chunkFrames);
  final right = Float32List(chunkFrames);
  final endFrame = startFrame + chunkFrames;

  var done = 0;
  while (pendingNotes.isNotEmpty && pendingNotes.firstKey()! < endFrame) {
    final frame = pendingNotes.firstKey()!;
    final commands = pendingNotes.remove(frame)!;

    final offset = max(frame - startFrame, 0);
    if (offset > done) {
      synth.render(
        Float32List.sublistView(left, done, offset),
        Float32List.sublistView(right, done, offset),
      );
      done = offset;
    }

    for (final command in commands) {
      applyCommand(synth, command);
    }
  }

  if (done < chunkFrames) {
    synth.render(
      Float32List.sublistView(left, done),
      Float32List.sublistView(right, done),
    );
  }

  Int16List output = Int16List(chunkFrames);
  for (int i = 0; i < mix.length; i++) {
    mix[i] += (left[i] + right[i]) / 2;

    int sample = (mix[i] * scale * masterGain)
        .round()
        .clamp(int16min, int16max)
        .toInt();
    output[i] = sample;
  }
  return output.buffer.asUint8List();
}
