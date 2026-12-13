import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/connection_provider.dart';
import 'package:sequencer/providers/exercise_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/screens/classroom_screen.dart';
import 'package:sequencer/screens/piano_roll_screen.dart';
import 'package:sequencer/screens/sequencer_screen.dart';
import 'package:sequencer/screens/song_mode_screen.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/language_toggle.dart';
import 'package:sequencer/widgets/room_bar.dart';
import 'package:sequencer/widgets/view_selector.dart';
import 'package:sequencer/widgets/exercise_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppView _view = AppView.sequencer;

  @override
  void initState() {
    super.initState();
    context.read<RoomProvider>().onEvicted = () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.read<LanguageProvider>().strings.removedFromRoom,
          ),
        ),
      );
    };
  }

  @override
  Widget build(BuildContext context) {
    final slo = context.watch<LanguageProvider>().strings;
    final profile = context.watch<ProfileProvider>().profile!;
    final online = context.watch<ConnectionProvider>().online;
    final inExercise = context.watch<ExerciseProvider>().active != null;
    final inRoom = context.watch<RoomProvider>().room != null;
    final views = AppView.values
        .where((v) => online || v != AppView.classroom)
        .where(
          (v) =>
              (!inExercise && !inRoom) ||
              v == AppView.sequencer ||
              v == AppView.pianoRoll,
        )
        .toList();
    final view = views.contains(_view) ? _view : AppView.sequencer;
    final classroom = context.watch<ClassroomProvider>();
    final balance = profile.role == Role.student && classroom.activeCode != null;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: ViewSelector(
                    views: views,
                    current: view,
                    onChanged: (v) => setState(() => _view = v),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 16, 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!online) ...[
                        const _OfflineBadge(),
                        const SizedBox(width: 12),
                      ],
                      Text(
                        balance
                            ? '${profile.name} · ${slo.role(profile.role)} · ${slo.points(classroom.balance)}'
                            : '${profile.name} · ${slo.role(profile.role)}',
                        style: AppTheme.valueLabel,
                      ),
                      const SizedBox(width: 12),
                      const LanguageToggle(),
                    ],
                  ),
                ),
              ],
            ),
            const ExerciseBar(),
            const RoomBar(),
            Expanded(
              child: switch (view) {
                AppView.sequencer => const SequencerScreen(),
                AppView.pianoRoll => const PianoRollScreen(),
                AppView.songMode => const SongModeScreen(),
                AppView.classroom => const ClassroomScreen(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBadge extends StatelessWidget {
  const _OfflineBadge();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 14, color: AppTheme.danger),
          const SizedBox(width: 4),
          Text(
            s.offline,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.danger,
            ),
          ),
        ],
      ),
    );
  }
}
