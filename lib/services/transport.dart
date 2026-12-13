import 'dart:math';

import 'audio_engine.dart';

class Transport {
  Transport(this._now) {
    _buildGrid();
  }

  final int Function() _now;

  double _bpm = 120;
  double _swing = 0.5;
  int _steps = 16;

  double get bpm => _bpm;
  double get swing => _swing;
  int get steps => _steps;

  set bpm(double value) {
    _bpm = value;
    _rebuildGrid();
  }

  set swing(double value) {
    _swing = value;
    _rebuildGrid();
  }

  set steps(int value) {
    _steps = value;
    _rebuildGrid();
  }

  final List<int> _grid = [];

  int? _startFrame;

  bool get isPlaying => _startFrame != null;
  int get loopLength => _grid.last;
  int? get startFrame => _startFrame;

  void start(int frame) {
    _startFrame = frame;
  }

  void stop() {
    _startFrame = null;
  }

  int? stepAt(int frame) {
    if (_startFrame == null) return null;
    if (frame < _startFrame!) return null;

    final loopFrame = _loopFrameAt(frame);
    return _stepAtLoopFrame(loopFrame);
  }

  void _buildGrid() {
    double framePairs = 2 * (60 / bpm / 4) * sampleRate;
    double frame = 0;
    _grid.clear();
    for (int i = 0; i < steps; i++) {
      _grid.add(frame.round());
      if (i % 2 == 0) {
        frame += framePairs * swing;
      } else {
        frame += framePairs * (1 - swing);
      }
    }
    _grid.add(frame.round());
  }

  void _rebuildGrid() {
    final start = _startFrame;
    final now = _now();

    if (start == null || now < start) {
      _buildGrid();
      return;
    }

    final loopFrame = _loopFrameAt(now);
    final oldStep = _stepAtLoopFrame(loopFrame);
    final stepProgress =
        (loopFrame - _grid[oldStep]) / (_grid[oldStep + 1] - _grid[oldStep]);

    _buildGrid();
    final newStep = min(oldStep, steps - 1);
    final newStepLength = _grid[newStep + 1] - _grid[newStep];
    final newLoopFrame =
        _grid[newStep] + (newStepLength * stepProgress).round();
    _startFrame = now - newLoopFrame;
  }

  int _loopFrameAt(int frame) => (frame - _startFrame!) % loopLength;

  int _stepAtLoopFrame(int loopFrame) =>
      _grid.lastIndexWhere((frame) => frame <= loopFrame);

  int _loopFrameOf(double position) {
    if (position >= steps) return loopLength;

    int step = position.floor();
    int stepStartFrame = _grid[step];
    int stepStartFrameLength = _grid[step + 1] - stepStartFrame;

    return (stepStartFrame + (stepStartFrameLength * (position - step)))
        .round();
  }

  int? frameInChunk(double position, int chunkStart, int chunkEnd) {
    final start = _startFrame;
    if (start == null) return null;

    int chunkLoopFrame = _loopFrameAt(chunkStart);
    int target = _loopFrameOf(position);

    int framesUntil = (target - chunkLoopFrame) % loopLength;
    int frame = chunkStart + framesUntil;

    return (frame < chunkEnd && frame >= start) ? frame : null;
  }

  int? loopEndInChunk(int chunkStart, int chunkEnd) {
    int? frame = frameInChunk(0, chunkStart, chunkEnd);
    if (frame == null || frame == _startFrame) return null;
    return frame;
  }

  void nudgeAnchor(int frames) {
    if (_startFrame != null) {
      _startFrame = _startFrame! + frames;
    }
  }
}
