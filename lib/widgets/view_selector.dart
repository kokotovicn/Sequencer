import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/theme.dart';

enum AppView { sequencer, pianoRoll, songMode, classroom }

String viewLabel(AppView view) => switch (view) {
  AppView.sequencer => 'Sequencer',
  AppView.pianoRoll => 'Piano Roll',
  AppView.songMode => 'Song Mode',
  AppView.classroom => 'Classroom',
};

class ViewSelector extends StatelessWidget {
  const ViewSelector({
    super.key,
    required this.views,
    required this.current,
    required this.onChanged,
  });

  final List<AppView> views;
  final AppView current;
  final ValueChanged<AppView> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          for (final view in views)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: GestureDetector(
                onTap: () => onChanged(view),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: view == current ? AppTheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.primary, width: 1.5),
                  ),
                  child: Text(
                    viewLabel(view),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: view == current ? Colors.white : AppTheme.primary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
