import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';

class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<LanguageProvider>();
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(value: false, label: Text('EN')),
        ButtonSegment(value: true, label: Text('SL')),
      ],
      selected: {language.sl},
      showSelectedIcon: false,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onSelectionChanged: (selection) => language.setSlovene(selection.first),
    );
  }
}
