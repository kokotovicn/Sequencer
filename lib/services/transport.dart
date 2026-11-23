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
    _buildGrid();
  }

  set swing(double value) {
    _swing = value;
    _buildGrid();
  }

  set steps(int value) {
    _steps = value;
    _buildGrid();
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

  int _loopFrameAt(int frame) => (frame - _startFrame!) % loopLength;

  int _stepAtLoopFrame(int loopFrame) =>
      _grid.lastIndexWhere((frame) => frame <= loopFrame);
}
