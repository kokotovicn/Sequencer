import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/instruments.dart';
import 'package:sequencer/models/note.dart';
import 'package:sequencer/models/scale.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/instrument_picker.dart';
import 'package:sequencer/widgets/transport_controls.dart';
import 'package:sequencer/widgets/view_selector.dart';

const _maxRowHeight = 44.0;
const _labelWidth = 60.0;
const _handleWidth = 12.0;
const _ghostAlpha = 0.35;

class PianoRollScreen extends StatefulWidget {
  const PianoRollScreen({super.key});

  @override
  State<PianoRollScreen> createState() => _PianoRollScreenState();
}

class _PianoRollScreenState extends State<PianoRollScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  int? _playhead;
  bool _snap = true;
  double _rowHeight = _maxRowHeight;
  double _cellWidth = 44;

  List<int> _keys = [];
  List<int>? _dragKeys;

  Offset _drag = Offset.zero;
  int _dragRow = 0;
  int _dragKey = 0;
  double _dragStart = 0;
  double _dragDuration = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((_) {
      final step = context.read<SequencerProvider>().audibleStep;
      if (step != _playhead) setState(() => _playhead = step);
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  List<int> _visibleKeys(SequencerProvider sequencer) {
    final used = {
      for (final layer in sequencer.noteLayers)
        for (final note in layer) note.key,
    };
    return [
      for (var key = highestKey; key >= lowestKey; key--)
        if (inScale(sequencer.scale, key) || used.contains(key)) key,
    ];
  }

  void _startDrag(Note note) {
    _dragKeys = _keys;
    _drag = Offset.zero;
    _dragRow = _keys.indexOf(note.key);
    _dragKey = note.key;
    _dragStart = note.start;
    _dragDuration = note.duration;
  }

  void _endDrag() {
    setState(() => _dragKeys = null);
  }

  double _snapped(double position) =>
      _snap ? position.roundToDouble() : position;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final sequencer = context.watch<SequencerProvider>();
    final inRoom = context.watch<RoomProvider>().room != null;
    _keys = _dragKeys ?? _visibleKeys(sequencer);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const PlayButton(),
                          const SizedBox(width: 12),
                          Text(
                            s.view(AppView.pianoRoll),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 16),
                          TextButton.icon(
                            onPressed: () async {
                              final picked = await showInstrumentPicker(
                                context,
                                sequencer.instrument,
                              );
                              if (picked != null) sequencer.instrument = picked;
                            },
                            icon: const Icon(Icons.unfold_more),
                            label: Text(instruments[sequencer.instrument].$1),
                          ),
                          if (!inRoom) ...[
                            const SizedBox(width: 16),
                            DropdownButton<int>(
                              value: sequencer.scale,
                              underline: const SizedBox.shrink(),
                              items: [
                                for (var i = 0; i < scaleNames.length; i++)
                                  DropdownMenuItem(
                                    value: i,
                                    child: Text(s.scale(i)),
                                  ),
                              ],
                              onChanged: (value) {
                                if (value != null) sequencer.scale = value;
                              },
                            ),
                          ],
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const StepCountDropdown(),
                          const SizedBox(width: 16),
                          Text(s.snapToGrid),
                          Switch(
                            value: _snap,
                            onChanged: (value) => setState(() => _snap = value),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: _grid(sequencer, inRoom)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _grid(SequencerProvider sequencer, bool inRoom) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _cellWidth = (constraints.maxWidth - _labelWidth - 2) / sequencer.steps;
        _rowHeight = min(
          _maxRowHeight,
          (constraints.maxHeight - 2) / _keys.length,
        );
        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.cardBorder),
              borderRadius: BorderRadius.circular(6),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    for (final key in _keys)
                      _rowLabel(key, inScale(sequencer.scale, key)),
                  ],
                ),
                SizedBox(
                  width: sequencer.steps * _cellWidth,
                  height: _keys.length * _rowHeight,
                  child: Stack(
                    children: [
                      _background(sequencer),
                      _tapLayer(sequencer),
                      for (
                        var layer = 0;
                        layer < sequencer.noteLayers.length;
                        layer++
                      )
                        if (layer != sequencer.mySlot)
                          for (final note in sequencer.noteLayers[layer])
                            if (_keys.contains(note.key))
                              _ghostNote(note, AppTheme.layerColors[layer]),
                      for (final note in sequencer.notes)
                        if (_keys.contains(note.key))
                          _note(
                            sequencer,
                            note,
                            inRoom
                                ? AppTheme.myLayer
                                : AppTheme.noteColor(note.key),
                          ),
                      if (_playhead != null) _playheadBand(_playhead!),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _rowLabel(int key, bool scaleRow) {
    return Container(
      width: _labelWidth,
      height: _rowHeight,
      alignment: Alignment.center,
      color: scaleRow ? AppTheme.rowHeaderColor(key) : AppTheme.outOfScaleRow,
      child: Text(
        noteName(key),
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: scaleRow ? null : AppTheme.textSecondary,
        ),
      ),
    );
  }

  Widget _background(SequencerProvider sequencer) {
    return Column(
      children: [
        for (final key in _keys)
          Row(
            children: [
              for (var step = 0; step < sequencer.steps; step++)
                Container(
                  width: _cellWidth,
                  height: _rowHeight,
                  decoration: BoxDecoration(
                    color: !inScale(sequencer.scale, key)
                        ? AppTheme.outOfScaleRow
                        : (step ~/ 2).isEven
                        ? Colors.white
                        : const Color(0xFFF5F5F5),
                    border: const Border(
                      right: BorderSide(color: AppTheme.cardBorder),
                      bottom: BorderSide(color: AppTheme.cardBorder),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _tapLayer(SequencerProvider sequencer) {
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          final row = details.localPosition.dy ~/ _rowHeight;
          if (row < 0 || row >= _keys.length) return;
          final key = _keys[row];
          if (!inScale(sequencer.scale, key)) return;
          final position = details.localPosition.dx / _cellWidth;
          sequencer.addNote(key, _snap ? position.floorToDouble() : position);
          sequencer.preview(key);
        },
      ),
    );
  }

  Widget _ghostNote(Note note, Color color) {
    return Positioned(
      key: ValueKey('ghost ${note.id}'),
      left: note.start * _cellWidth,
      top: _keys.indexOf(note.key) * _rowHeight,
      width: note.duration * _cellWidth,
      height: _rowHeight,
      child: IgnorePointer(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 1),
          decoration: BoxDecoration(
            color: color.withValues(alpha: _ghostAlpha),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
        ),
      ),
    );
  }

  Widget _note(SequencerProvider sequencer, Note note, Color color) {
    return Positioned(
      key: ValueKey(note.id),
      left: note.start * _cellWidth,
      top: _keys.indexOf(note.key) * _rowHeight,
      width: note.duration * _cellWidth,
      height: _rowHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => sequencer.removeNote(note),
        onPanStart: (_) => _startDrag(note),
        onPanUpdate: (details) {
          _drag += details.delta;
          final keys = _dragKeys!;
          final row = (_dragRow + (_drag.dy / _rowHeight).round()).clamp(
            0,
            keys.length - 1,
          );
          final key = keys[row];
          if (inScale(sequencer.scale, key)) {
            final start = _snapped(_dragStart + _drag.dx / _cellWidth);
            sequencer.moveNote(note, key, start);
          } else {
            sequencer.moveNote(note, _dragKey, _dragStart);
          }
        },
        onPanEnd: (_) => _endDrag(),
        onPanCancel: _endDrag,
        child: Stack(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 1),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: Color.lerp(color, Colors.black, 0.18)!,
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: _handleWidth,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (_) => _startDrag(note),
                onPanUpdate: (details) {
                  _drag += details.delta;
                  final duration = _dragDuration + _drag.dx / _cellWidth;
                  sequencer.resizeNote(
                    note,
                    _snap ? max(1.0, duration.roundToDouble()) : duration,
                  );
                },
                onPanEnd: (_) => _endDrag(),
                onPanCancel: _endDrag,
                child: const MouseRegion(
                  cursor: SystemMouseCursors.resizeLeftRight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _playheadBand(int step) {
    return Positioned(
      left: step * _cellWidth,
      top: 0,
      bottom: 0,
      width: _cellWidth,
      child: IgnorePointer(
        child: Container(color: AppTheme.primary.withValues(alpha: 0.10)),
      ),
    );
  }
}
