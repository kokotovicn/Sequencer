import 'dart:math';

import 'package:flutter/material.dart';
import 'package:sequencer/theme.dart';

class Knob extends StatelessWidget {
  const Knob({
    super.key,
    required this.label,
    required this.text,
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final String label;
  final String text;
  final double value;
  final double min;
  final double max;
  final Color color;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: AppTheme.sectionDecoration,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppTheme.sectionLabel),
          const SizedBox(height: 12),
          KnobDial(
            value: value,
            min: min,
            max: max,
            color: color,
            size: 56,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
          const SizedBox(height: 10),
          Text(text, style: AppTheme.valueLabel),
        ],
      ),
    );
  }
}

class KnobDial extends StatefulWidget {
  const KnobDial({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.color,
    required this.size,
    required this.onChanged,
    this.onChangeEnd,
    this.enabled = true,
  });

  final double value;
  final double min;
  final double max;
  final Color color;
  final double size;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;
  final bool enabled;

  @override
  State<KnobDial> createState() => _KnobDialState();
}

class _KnobDialState extends State<KnobDial> {
  static const _dragPixels = 180.0;

  double _dragValue = 0;

  @override
  Widget build(BuildContext context) {
    final fraction = (widget.value - widget.min) / (widget.max - widget.min);
    final color = widget.enabled ? widget.color : AppTheme.layerMuted;

    return GestureDetector(
      onVerticalDragStart: widget.enabled
          ? (_) => _dragValue = widget.value
          : null,
      onVerticalDragUpdate: widget.enabled
          ? (details) {
              final range = widget.max - widget.min;
              final change = -details.delta.dy / _dragPixels * range;
              _dragValue = (_dragValue + change).clamp(widget.min, widget.max);
              widget.onChanged(_dragValue);
            }
          : null,
      onVerticalDragEnd: widget.enabled
          ? (_) => widget.onChangeEnd?.call(_dragValue)
          : null,
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _KnobPainter(fraction, color),
      ),
    );
  }
}

class _KnobPainter extends CustomPainter {
  _KnobPainter(this.fraction, this.color);

  static const _startAngle = 0.75 * pi;
  static const _sweepAngle = 1.5 * pi;

  final double fraction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = AppTheme.knobFace);

    final angle = _startAngle + _sweepAngle * fraction;
    final direction = Offset(cos(angle), sin(angle));
    canvas.drawLine(
      center + direction * radius * 0.42,
      center + direction * radius * 0.86,
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_KnobPainter old) =>
      old.fraction != fraction || old.color != color;
}
