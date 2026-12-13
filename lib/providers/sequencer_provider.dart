import 'package:flutter/foundation.dart';
import 'package:sequencer/models/instruments.dart';
import 'package:sequencer/models/note.dart';
import 'package:sequencer/models/track.dart';
import 'package:sequencer/providers/latency_provider.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/clock_sync.dart';
import 'package:sequencer/services/transport.dart';
import 'package:sequencer/models/pattern.dart';

import 'dart:math';

const _alpha = 0.04;
const toleranceFrames = sampleRate * 5 ~/ 1000;
const _maxNudgeFrames = sampleRate * 3 ~/ 1000;
const _snapFrames = sampleRate * 30 ~/ 1000;
const _leadMs = 500;

class SequencerProvider extends ChangeNotifier {
  SequencerProvider(this._engine, this._clock, this._latency) {
    _transport = Transport(() => _engine.framesProduced);
    _targetTransport = Transport(() => _engine.framesProduced);
    _engine.onChunk = _scheduleChunk;

    for (int i = 0; i < layers; i++) {
      _engine.selectPreset(i, instruments[0].$2);
    }
  }

  final AudioEngine _engine;
  final ClockSync? _clock;
  final LatencyProvider _latency;
  late final Transport _transport;
  late final Transport _targetTransport;

  int? _startAtServerMs;
  int? _sharedAnchor;
  double _anchorError = 0;
  int _largeErrors = 0;

  void Function(Map<String, Object?> changes)? onEdit;

  final List<Track> tracks = [
    Track(trackNames[0], 16),
    Track(trackNames[1], 16),
    Track(trackNames[2], 16),
    Track(trackNames[3], 16),
  ];
  final List<List<Note>> noteLayers = List<List<Note>>.generate(
    layers,
    (_) => [],
  );

  final List<int> layerInstruments = List<int>.generate(layers, (_) => 0);

  final List<int> layerVolume = List<int>.generate(layers, (_) => 127);
  final List<bool> layerMuted = List<bool>.generate(layers, (_) => false);

  final _random = Random();

  int _mySlot = 0;
  double _accentVolume = 1.5;
  int _scale = 0;

  int? roomScale;

  int get mySlot => _mySlot;
  double get accentVolume => _accentVolume;
  int get scale => _scale;
  int get instrument => layerInstruments[_mySlot];

  List<Note> get notes => noteLayers[_mySlot];
  int? get audibleStep => _transport.stepAt(_engine.framesConsumed);

  bool get isPlaying => _transport.isPlaying;
  double get bpm => _transport.bpm;
  double get swing => _transport.swing;
  int get steps => _transport.steps;

  final List<Pattern> _song = [];
  int? _songPosition;

  int? get songPosition => _songPosition;
  int get songLength => _song.length;
  String? get songPatternName =>
      _songPosition == null ? null : _song[_songPosition!].name;

  Pattern? _target;

  bool get isPlayingTarget => _target != null;

  set bpm(double value) {
    _transport.bpm = value;
    notifyListeners();
  }

  set swing(double value) {
    _transport.swing = value;
    notifyListeners();
  }

  set steps(int value) {
    for (final track in tracks) {
      track.resize(value);
    }
    notes.removeWhere((note) => note.start >= value);
    for (final note in notes) {
      if (note.end > value) note.duration = value - note.start;
    }
    _transport.steps = value;
    onEdit?.call(_workspace());
    notifyListeners();
  }

  set accentVolume(double value) {
    _accentVolume = value;
    notifyListeners();
  }

  set scale(int value) {
    _scale = value;
    notifyListeners();
  }

  set mySlot(int value) {
    _mySlot = value;
    notifyListeners();
  }

  set instrument(int value) {
    layerInstruments[_mySlot] = value;
    _engine.selectPreset(_mySlot, instruments[layerInstruments[_mySlot]].$2);
    onEdit?.call({'layers/l$_mySlot/instrument': value});
    notifyListeners();
  }

  void play() {
    if (isPlaying) return;
    if (isPlayingTarget) stop();

    final now = _clock?.serverNowMicros;
    if (onEdit != null && now != null) {
      final start = now ~/ 1000 + _leadMs;
      startAt(start);
      onEdit?.call({
        'transport/playing': true,
        'transport/startAtServerMs': start,
      });
    } else {
      _transport.start(_engine.framesProduced);
    }
    notifyListeners();
  }

  void stop() {
    _stopLocal();
    onEdit?.call({'transport/playing': false});
  }

  void _stopLocal() {
    _transport.stop();
    _targetTransport.stop();
    _engine.allNotesOff();
    _song.clear();
    _songPosition = null;
    _startAtServerMs = null;
    _sharedAnchor = null;
    if (_target != null) {
      _target = null;
      _engine.selectPreset(0, instruments[layerInstruments[0]].$2);
    }
    notifyListeners();
  }

  void playSong(List<Pattern> patterns) {
    if (patterns.isEmpty) return;
    stop();
    _song.addAll(patterns);
    _songPosition = 0;
    _apply(patterns.first);
    _transport.start(_engine.framesProduced);
    notifyListeners();
  }

  void playTarget(Pattern target) {
    stop();
    _target = target;
    _targetTransport.steps = target.steps;
    _targetTransport.bpm = target.bpm;
    _targetTransport.swing = target.swing;
    _engine.selectPreset(0, instruments[target.instrument].$2);
    _targetTransport.start(_engine.framesProduced);
    notifyListeners();
  }

  Pattern snapshot(String name) => Pattern(
    name: name,
    tracks: [for (final track in tracks) track.copy()],
    notes: [for (final note in notes) note.copy()],
    bpm: bpm,
    swing: swing,
    accentVolume: _accentVolume,
    instrument: instrument,
    steps: steps,
    scale: _scale,
  );

  void load(Pattern pattern) {
    if (isPlaying) _engine.allNotesOff();
    _apply(pattern);
    onEdit?.call(_workspace());
    notifyListeners();
  }

  void clear() {
    if (isPlaying) _engine.allNotesOff();
    for (int i = 0; i < tracks.length; i++) {
      tracks[i] = Track(tracks[i].name, steps);
    }
    notes.clear();
    onEdit?.call(_workspace());
    notifyListeners();
  }

  void _apply(Pattern pattern) {
    for (int i = 0; i < tracks.length; i++) {
      tracks[i] = pattern.tracks[i].copy();
    }
    for (final layer in noteLayers) {
      layer.clear();
    }
    notes.addAll([for (final note in pattern.notes) note.copy()]);

    _transport.steps = pattern.steps;
    _transport.bpm = pattern.bpm;
    _transport.swing = pattern.swing;
    _accentVolume = pattern.accentVolume;
    _scale = roomScale ?? pattern.scale;

    for (int layer = 0; layer < layers; layer++) {
      layerInstruments[layer] = layer == _mySlot ? pattern.instrument : 0;
      _engine.selectPreset(layer, instruments[layerInstruments[layer]].$2);
    }
  }

  Map<String, Object?> _settings() => {
    'transport/bpm': bpm,
    'transport/swing': swing * 100,
    'transport/stepCount': steps,
    'transport/accentVolume': _accentVolume,
    ..._movedStart(),
  };

  Map<String, Object?> _movedStart() {
    final start = _startAtServerMs;
    final shared = _sharedAnchor;
    final anchor = _transport.startFrame;
    if (start == null || shared == null || anchor == null) return {};
    if (anchor == shared) return {};

    _startAtServerMs = start + (anchor - shared) * 1000 ~/ sampleRate;
    _sharedAnchor = anchor;
    return {
      'transport/playing': true,
      'transport/startAtServerMs': _startAtServerMs,
    };
  }

  void shareSettings() => onEdit?.call(_settings());

  Map<String, Object?> _workspace() => {
    ..._settings(),
    'tracks': {
      for (int i = 0; i < tracks.length; i++) 't$i': tracks[i].toJson(),
    },
    'layers/l$_mySlot/notes': {
      for (final note in notes) note.id: note.toJson(),
    },
    'layers/l$_mySlot/instrument': instrument,
  };

  void applyWorkspace(Object? json) {
    final workspace = json is Map ? json : {};
    final settings = workspace['transport'];
    if (settings is Map) {
      final stepCount = settings['stepCount'];
      final bpm = settings['bpm'];
      final swing = settings['swing'];
      final accentVolume = settings['accentVolume'];

      if (stepCount is int &&
          [8, 16, 32].contains(stepCount) &&
          stepCount != steps) {
        _transport.steps = stepCount;
      }
      if (bpm is num && bpm != this.bpm) _transport.bpm = bpm.toDouble();
      if (swing is num && swing / 100 != this.swing) {
        _transport.swing = swing / 100;
      }
      if (accentVolume is num) _accentVolume = accentVolume.toDouble();

      _applyStart(settings);
    }
    applyTracks(workspace['tracks']);
    final layersJson = workspace['layers'];
    for (int layer = 0; layer < layers; layer++) {
      applyLayer(layer, layersJson is Map ? layersJson['l$layer'] : null);
    }
  }

  void _applyStart(Map settings) {
    final playing = settings['playing'];
    final start = settings['startAtServerMs'];

    if (playing == false && isPlaying) {
      _stopLocal();
      return;
    }
    if (playing != true || start is! num) return;
    if (isPlaying && start.toInt() == _startAtServerMs) return;

    startAt(start.toInt());
  }

  void applyTracks(Object? json) {
    for (int i = 0; i < tracks.length; i++) {
      tracks[i] = Track.fromJson(
        tracks[i].name,
        steps,
        json is Map ? json['t$i'] : null,
      );
    }
    notifyListeners();
  }

  void applyLayer(int layer, Object? json) {
    final data = json is Map ? json : {};

    final value = data['instrument'];
    final instrument = value is int && value >= 0 && value < instruments.length
        ? value
        : 0;
    if (instrument != layerInstruments[layer]) {
      layerInstruments[layer] = instrument;
      _engine.selectPreset(layer, instruments[instrument].$2);
    }

    final incoming = <String, Note>{};
    final notesJson = data['notes'];
    if (notesJson is Map) {
      for (final entry in notesJson.entries) {
        final value = entry.value;
        if (value is! Map) continue;
        final note = Note.fromJson('${entry.key}', value, steps);
        if (note != null) incoming[note.id] = note;
      }
    }

    final notes = noteLayers[layer];
    final frame = _engine.framesProduced;
    for (final note in [...notes]) {
      final update = incoming.remove(note.id);
      if (update == null) {
        _engine.noteOff(layer, note.key, frame);
        notes.remove(note);
        continue;
      }
      if (update.key != note.key ||
          update.start != note.start ||
          update.duration != note.duration) {
        _engine.noteOff(layer, note.key, frame);
        note.key = update.key;
        note.start = update.start;
        note.duration = update.duration;
      }
    }
    notes.addAll(incoming.values);
    notifyListeners();
  }

  void toggleStep(int track, int step) {
    tracks[track].toggleStep(step);
    onEdit?.call({
      'tracks/t$track/steps/s$step': tracks[track].steps[step],
      'tracks/t$track/accents/s$step': tracks[track].accents[step],
    });
    notifyListeners();
  }

  void toggleAccent(int track, int step) {
    tracks[track].toggleAccent(step);
    onEdit?.call({
      'tracks/t$track/accents/s$step': tracks[track].accents[step],
    });
    notifyListeners();
  }

  void setTrackVolume(int track, double volume) {
    tracks[track].volume = volume;
    onEdit?.call({'tracks/t$track/volume': volume});
    notifyListeners();
  }

  void setLayerVolume(int layer, int volume) {
    layerVolume[layer] = volume.clamp(0, 127);
    _sendLayerVolume(layer);
    notifyListeners();
  }

  void toggleLayerMute(int layer) {
    layerMuted[layer] = !layerMuted[layer];
    _sendLayerVolume(layer);
    notifyListeners();
  }

  void resetLayerMix(int layer) {
    if (layerVolume[layer] == 127 && !layerMuted[layer]) return;
    layerVolume[layer] = 127;
    layerMuted[layer] = false;
    _sendLayerVolume(layer);
    notifyListeners();
  }

  void _sendLayerVolume(int layer) {
    _engine.setChannelVolume(layer, layerMuted[layer] ? 0 : layerVolume[layer]);
  }

  Note? noteAt(int key, double position) {
    for (final note in notes) {
      if (note.key == key && position >= note.start && position < note.end) {
        return note;
      }
    }
    return null;
  }

  void addNote(int key, double start, {double duration = 1}) {
    final clampedStart = start.clamp(0.0, steps - duration);
    if (notes.any((note) => note.key == key && note.start == clampedStart)) {
      return;
    }
    final note = Note(
      id: 'n${DateTime.now().microsecondsSinceEpoch}${_random.nextInt(1000)}',
      key: key,
      start: clampedStart,
      duration: duration,
    );
    notes.add(note);
    onEdit?.call({'layers/l$_mySlot/notes/${note.id}': note.toJson()});
    notifyListeners();
  }

  void moveNote(Note note, int key, double start) {
    _engine.noteOff(_mySlot, note.key, _engine.framesProduced);
    note.key = key;
    note.start = start.clamp(0.0, steps - note.duration);
    onEdit?.call({'layers/l$_mySlot/notes/${note.id}': note.toJson()});
    notifyListeners();
  }

  void resizeNote(Note note, double duration) {
    _engine.noteOff(_mySlot, note.key, _engine.framesProduced);
    note.duration = duration.clamp(0.25, steps - note.start);
    onEdit?.call({'layers/l$_mySlot/notes/${note.id}': note.toJson()});
    notifyListeners();
  }

  void removeNote(Note note) {
    _engine.noteOff(_mySlot, note.key, _engine.framesProduced);
    notes.remove(note);
    onEdit?.call({'layers/l$_mySlot/notes/${note.id}': null});
    notifyListeners();
  }

  void preview(int key) {
    final frame = _engine.framesProduced;
    _engine.noteOn(_mySlot, key, frame, 120);
    _engine.noteOff(_mySlot, key, frame + sampleRate ~/ 5);
  }

  void _scheduleChunk(int chunkStart, int chunkEnd) {
    _correctAnchor(chunkStart);

    final target = _target;
    if (target != null) {
      _scheduleRange(
        _targetTransport,
        target.tracks,
        [target.notes],
        target.accentVolume,
        chunkStart,
        chunkEnd,
      );
      return;
    }

    final loopEnd = _songPosition == null
        ? null
        : _transport.loopEndInChunk(chunkStart, chunkEnd);

    if (loopEnd == null) {
      _scheduleRange(
        _transport,
        tracks,
        noteLayers,
        _accentVolume,
        chunkStart,
        chunkEnd,
      );
      return;
    }

    _scheduleRange(
      _transport,
      tracks,
      noteLayers,
      _accentVolume,
      chunkStart,
      loopEnd,
    );
    _nextSongPattern(loopEnd);
    if (isPlaying) {
      _scheduleRange(
        _transport,
        tracks,
        noteLayers,
        _accentVolume,
        loopEnd,
        chunkEnd,
      );
    }
  }

  void _nextSongPattern(int frame) {
    for (int layer = 0; layer < noteLayers.length; layer++) {
      for (final note in noteLayers[layer]) {
        _engine.noteOff(layer, note.key, frame);
      }
    }
    _songPosition = _songPosition! + 1;
    if (_songPosition == _song.length) {
      _transport.stop();
      _song.clear();
      _songPosition = null;
    } else {
      _apply(_song[_songPosition!]);
      _transport.start(frame);
    }
    notifyListeners();
  }

  void _scheduleRange(
    Transport transport,
    List<Track> tracks,
    List<List<Note>> layers,
    double accentVolume,
    int chunkStart,
    int chunkEnd,
  ) {
    for (int step = 0; step < transport.steps; step++) {
      final frame = transport.frameInChunk(
        step.toDouble(),
        chunkStart,
        chunkEnd,
      );
      if (frame != null) _scheduleDrums(tracks, accentVolume, step, frame);
    }

    for (int layer = 0; layer < layers.length; layer++) {
      for (final note in layers[layer]) {
        final frame = transport.frameInChunk(note.end, chunkStart, chunkEnd);
        if (frame != null) _engine.noteOff(layer, note.key, frame);
      }
    }

    for (int layer = 0; layer < layers.length; layer++) {
      for (final note in layers[layer]) {
        final frame = transport.frameInChunk(note.start, chunkStart, chunkEnd);
        if (frame != null) _engine.noteOn(layer, note.key, frame, 120);
      }
    }
  }

  void _scheduleDrums(
    List<Track> tracks,
    double accentVolume,
    int step,
    int frame,
  ) {
    for (int track = 0; track < tracks.length; track++) {
      if (tracks[track].steps[step]) {
        final accent = tracks[track].accents[step] ? accentVolume : 1;
        _engine.drumHit(track, frame, volume: tracks[track].volume * accent);
      }
    }
  }

  int? _frameFor(int serverMs) {
    final now = _clock?.serverNowMicros;
    if (now == null) return null;

    return _engine.framesConsumed +
        (serverMs * 1000 - now) * sampleRate ~/ 1000000 -
        _latency.totalMs * sampleRate ~/ 1000;
  }

  void changeDelay(int change) {
    final before = _latency.totalMs;
    _latency.changeDelay(change);
    final moved = (_latency.totalMs - before) * sampleRate ~/ 1000;
    if (_startAtServerMs != null && moved != 0) _moveAnchor(-moved);
  }

  void startAt(int startAt) {
    final frame = _frameFor(startAt);
    if (frame == null) return;

    if (isPlaying) _engine.allNotesOff();
    _transport.start(frame);

    _startAtServerMs = startAt;
    _sharedAnchor = frame;
    _anchorError = 0;
    _largeErrors = 0;
  }

  void _correctAnchor(int chunkStart) {
    final startAt = _startAtServerMs;
    final anchor = _transport.startFrame;
    if (startAt == null || anchor == null) return;

    final expected = _frameFor(startAt);
    if (expected == null) return;

    final error = expected - anchor;
    if (error.abs() >= _snapFrames) {
      _largeErrors++;
      if (_largeErrors < 2) return;
      _engine.allNotesOff();
      _moveAnchor(error);
      return;
    }
    _largeErrors = 0;

    _anchorError = _anchorError * (1 - _alpha) + error * _alpha;
    if (_anchorError.abs() < toleranceFrames) return;
    if (_transport.stepAt(chunkStart - _maxNudgeFrames) !=
        _transport.stepAt(chunkStart + _maxNudgeFrames)) {
      return;
    }

    final nudge = _anchorError.round().clamp(-_maxNudgeFrames, _maxNudgeFrames);
    _moveAnchor(nudge);
  }

  void _moveAnchor(int frames) {
    _transport.nudgeAnchor(frames);
    _sharedAnchor = _transport.startFrame;
    _anchorError = 0;
    _largeErrors = 0;
  }
}
