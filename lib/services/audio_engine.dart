import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:sequencer/services/isolate.dart';
import 'package:sequencer/services/isolate_commands.dart';

const int sampleRate = 44100;
const int bufferSize = 512;
const int chunkFrames = 1024;

const int layers = 4;

const List<String> drumPaths = [
  'assets/sounds/kick.wav',
  'assets/sounds/snare.wav',
  'assets/sounds/hihat.wav',
  'assets/sounds/bass.wav',
];

class AudioEngine {
  AudioEngine();

  late final SendPort _sendPort;
  late final AudioSource stream;

  int _chunksSent = 0;
  final int _maxInBuffer = 2 * chunkFrames;

  void Function(int from, int to)? onChunk;

  int get framesProduced => _chunksSent * chunkFrames;
  int get framesConsumed =>
      (SoLoud.instance.getStreamTimeConsumed(stream) * sampleRate)
          .inMicroseconds ~/
      1000000;

  Future<void> start() async {
    await SoLoud.instance.init(sampleRate: sampleRate, bufferSize: bufferSize);

    List<ByteData> drumData = await Future.wait(
      drumPaths.map((path) => rootBundle.load(path)).toList(),
    );

    ByteData sounFontData = await rootBundle.load(
      'assets/soundfont/GeneralUser-GS.sf2',
    );

    ReceivePort receivePort = ReceivePort();
    Completer<void> completer = Completer<void>();

    receivePort.listen((message) {
      switch (message) {
        case SendPort sp:
          _sendPort = sp;
          completer.complete();
          break;
        case Uint8List data:
          SoLoud.instance.addAudioDataStream(stream, data);
          break;
      }
    });

    await Isolate.spawn(entry, (receivePort.sendPort, sounFontData, drumData));
    await completer.future;

    stream = SoLoud.instance.setBufferStream(
      bufferingType: BufferingType.released,
      bufferingTimeNeeds: 0,
      sampleRate: sampleRate,
      channels: Channels.mono,
      format: BufferType.s16le,
      onBuffering: (isBuffering, handle, time) =>
          debugPrint('underrun $isBuffering at $time'),
    );

    SoLoud.instance.play(stream);

    Timer.periodic(const Duration(milliseconds: 5), (timer) {
      _feed();
    });
  }

  void _feed() {
    if (framesProduced - framesConsumed < _maxInBuffer) {
      onChunk?.call(framesProduced, framesProduced + chunkFrames);
      _chunksSent++;
      _sendPort.send(Render());
    }
  }

  void drumHit(int drum, int frame, {double volume = 1.0}) {
    _sendPort.send(PlayDrum(drum, volume, frame));
  }

  void noteOn(int channel, int key, int frame, int velocity) {
    _sendPort.send(NoteOn(channel, key, frame, velocity));
  }

  void noteOff(int channel, int key, int frame) {
    _sendPort.send(NoteOff(channel, key, frame));
  }

  void allNotesOff() {
    _sendPort.send(AllNotesOff());
  }

  void selectPreset(int channel, int preset) {
    _sendPort.send(SelectPreset(channel, preset));
  }

  void setChannelVolume(int channel, int volume) {
    _sendPort.send(SetChannelVolume(channel, volume));
  }
}
