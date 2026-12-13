import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/instruments.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/connection_provider.dart';
import 'package:sequencer/providers/exercise_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/strings.dart';

Future<int?> showInstrumentPicker(BuildContext context, int selected) {
  return showDialog<int>(
    context: context,
    builder: (_) => _InstrumentPicker(selected),
  );
}

class _InstrumentPicker extends StatelessWidget {
  const _InstrumentPicker(this.selected);

  final int selected;

  Future<void> _buy(BuildContext context, Strings s, int index) async {
    final classroom = context.read<ClassroomProvider>();
    final online = context.read<ConnectionProvider>().online;
    final canBuy = online && classroom.activeCode != null && classroom.balance >= 8;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.buyInstrument(instruments[index].$1)),
        content: Text(s.instrumentCost(classroom.balance)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: canBuy ? () => Navigator.pop(dialogContext, true) : null,
            child: Text(s.buy),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final ok = await classroom.buyInstrument(index);
    if (!context.mounted) return;
    if (ok) {
      Navigator.pop(context, index);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.buyFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final classroom = context.watch<ClassroomProvider>();
    final teacher =
        context.watch<ProfileProvider>().profile!.role == Role.teacher;
    final inExercise = context.watch<ExerciseProvider>().active != null;
    final inRoom = context.watch<RoomProvider>().room != null;

    bool locked(int index) =>
        !teacher &&
        !inExercise &&
        !inRoom &&
        index >= 8 &&
        !classroom.own.contains(index);

    return AlertDialog(
      title: Text(s.instrument),
      content: SizedBox(
        width: 480,
        height: 480,
        child: ListView.builder(
          itemCount: instrumentCategories.length,
          itemBuilder: (context, category) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 8),
                child: Text(
                  s.category(category),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final index in instrumentsIn(category))
                    ChoiceChip(
                      avatar: locked(index)
                          ? const Icon(Icons.lock_outline, size: 16)
                          : null,
                      label: Text(
                        locked(index)
                            ? '${instruments[index].$1} · 8'
                            : instruments[index].$1,
                      ),
                      selected: index == selected,
                      onSelected: (_) => locked(index)
                          ? _buy(context, s, index)
                          : Navigator.of(context).pop(index),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
      ],
    );
  }
}
