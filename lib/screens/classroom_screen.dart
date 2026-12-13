import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/exercise_level.dart';
import 'package:sequencer/models/pattern.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/models/scale.dart';
import 'package:sequencer/models/shared_pattern.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/exercise_provider.dart';
import 'package:sequencer/providers/latency_provider.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/room_bar.dart';

String _levelName(ExerciseLevel level) => switch (level) {
  ExerciseLevel.easy => 'Easy',
  ExerciseLevel.medium => 'Medium',
  ExerciseLevel.hard => 'Hard',
};

String _effortSummary((double, int)? effort) {
  if (effort == null) return 'No effort ratings yet';
  final (average, count) = effort;
  final ratings = count == 1 ? '1 rating' : '$count ratings';
  return 'Average effort ${average.toStringAsFixed(1)} / 9 · $ratings';
}

const _title = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.w700,
  color: AppTheme.textPrimary,
);

class ClassroomScreen extends StatefulWidget {
  const ClassroomScreen({super.key});

  @override
  State<ClassroomScreen> createState() => _ClassroomScreenState();
}

class _ClassroomScreenState extends State<ClassroomScreen> {
  final _input = TextEditingController();
  bool _busy = false;

  bool _adding = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final profile = context.read<ProfileProvider>().profile!;
    final classroom = context.read<ClassroomProvider>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _busy = true);
    final ok = profile.role == Role.teacher
        ? await classroom.create(_input.text, profile.name)
        : await classroom.join(_input.text, profile.name);
    if (!mounted) return;

    setState(() {
      _busy = false;
      if (ok) {
        _adding = false;
        _input.clear();
      }
    });

    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('That did not work. Check the code and the connection.'),
        ),
      );
    }
  }

  Future<void> _publish() async {
    final profile = context.read<ProfileProvider>().profile!;
    final teacher = profile.role == Role.teacher;
    final classroom = context.read<ClassroomProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final pattern = context.read<SequencerProvider>().snapshot('');

    if (pattern.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('The current pattern is empty.')),
      );
      return;
    }

    final details = await showDialog<(String, String, ExerciseLevel)>(
      context: context,
      builder: (_) => _PublishDialog(teacher: teacher),
    );
    if (details == null || !mounted) return;

    final ok = await classroom.publish(
      teacher ? 'exercises' : 'shared',
      details.$1,
      details.$2,
      details.$3,
      profile.name,
      pattern,
    );
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          !ok
              ? 'Could not publish. Check the connection.'
              : teacher
              ? 'Exercise published.'
              : 'Pattern shared.',
        ),
      ),
    );
  }

  void _load(SharedPattern shared) {
    final memory = context.read<PatternProvider>();
    final own = context.read<ClassroomProvider>().own;
    final pattern = shared.pattern;
    final instrument =
        pattern.instrument < 8 || own.contains(pattern.instrument)
        ? pattern.instrument
        : 0;
    final name = memory.buildName('${shared.byName}: ${shared.title}');

    memory.save(
      Pattern(
        name: name,
        tracks: pattern.tracks,
        notes: pattern.notes,
        bpm: pattern.bpm,
        swing: pattern.swing,
        accentVolume: pattern.accentVolume,
        instrument: instrument,
        steps: pattern.steps,
        scale: pattern.scale,
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"$name" added to your patterns.')),
    );
  }

  Future<void> _joinRoom(int room) async {
    final code = context.read<ClassroomProvider>().activeCode!;
    final name = context.read<ProfileProvider>().profile!.name;
    final rooms = context.read<RoomProvider>();
    final latency = context.read<LatencyProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final result = await rooms.joinRoom(code, room, name);
    if (result != JoinResult.joined) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result == JoinResult.full
                ? 'The room is full.'
                : 'Could not join. Check the connection.',
          ),
        ),
      );
      return;
    }

    if (latency.measured || !mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sound calibration'),
        content: const Text(
          'This device will now calibrate its sound. Turn your volume up and '
          'make sure the room is quiet. Calibration takes about 5 seconds.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Start'),
          ),
        ],
      ),
    );

    final error = await latency.calibrate();
    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(calibrationMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacher =
        context.watch<ProfileProvider>().profile!.role == Role.teacher;
    final classroom = context.watch<ClassroomProvider>();
    final info = classroom.activeClassroom;

    if (classroom.activeCode == null || _adding) {
      return _entry(teacher, classroom.activeCode != null);
    }
    if (info == null) {
      return Center(
        child: Text(
          'Loading classroom ${classroom.activeCode}…',
          style: AppTheme.valueLabel,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _switcher(classroom),
        const SizedBox(height: 4),
        Text(
          'Teacher: ${info.teacherProfile.name}',
          style: AppTheme.valueLabel,
        ),
        const SizedBox(height: 16),
        SelectableText(
          classroom.activeCode!,
          style: const TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w700,
            letterSpacing: 8,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Text(
              'Exercises (${classroom.exercise.length})',
              style: AppTheme.sectionLabel,
            ),
            const Spacer(),
            if (teacher)
              FilledButton(
                onPressed: _publish,
                child: const Text('Publish current pattern'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (classroom.exercise.isEmpty)
          const Text('No exercises yet.', style: AppTheme.valueLabel),
        for (final exercise in classroom.exercise)
          InkWell(
            onTap: teacher
                ? null
                : () => context.read<ExerciseProvider>().enter(exercise),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${_levelName(exercise.level)} · up to ${exercise.level.maxPoints} points',
                    style: AppTheme.valueLabel,
                  ),
                  if (teacher)
                    Text(
                      _effortSummary(classroom.effort(exercise.id)),
                      style: AppTheme.valueLabel,
                    ),
                  if (exercise.description.isNotEmpty)
                    Text(exercise.description, style: AppTheme.valueLabel),
                ],
              ),
            ),
          ),
        if (!teacher) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'Shared patterns (${classroom.shared.length})',
                style: AppTheme.sectionLabel,
              ),
              const Spacer(),
              FilledButton(
                onPressed: _publish,
                child: const Text('Share current pattern'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (classroom.shared.isEmpty)
            const Text('No shared patterns yet.', style: AppTheme.valueLabel),
          for (final item in classroom.shared)
            InkWell(
              onTap: () => _load(item),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(item.byName, style: AppTheme.valueLabel),
                  ],
                ),
              ),
            ),
        ],
        if (!teacher) ...[
          const SizedBox(height: 24),
          const Text('Rooms', style: AppTheme.sectionLabel),
          const SizedBox(height: 8),
          for (var room = 1; room <= scaleNames.length; room++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text('${scaleNames[room - 1]} room'),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () => _joinRoom(room),
                    child: const Text('Join'),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 24),
        Text(
          'Students (${classroom.students.length})',
          style: AppTheme.sectionLabel,
        ),
        const SizedBox(height: 8),
        if (classroom.students.isEmpty)
          const Text('No students yet.', style: AppTheme.valueLabel),
        for (final student in classroom.students)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(student.name),
          ),
      ],
    );
  }

  Widget _entry(bool teacher, bool canCancel) {
    final canSubmit = _input.text.trim().isNotEmpty && !_busy;

    return Center(
      child: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              teacher ? 'Create a classroom' : 'Join a classroom',
              style: _title,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _input,
              maxLength: teacher ? maxClassroomNameLength : codeLength,
              decoration: InputDecoration(
                labelText: teacher ? 'Classroom name' : 'Classroom code',
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (canSubmit) _submit();
              },
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: canSubmit ? _submit : null,
              child: Text(teacher ? 'Create' : 'Join'),
            ),
            if (canCancel)
              TextButton(
                onPressed: () => setState(() {
                  _adding = false;
                  _input.clear();
                }),
                child: const Text('Cancel'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _switcher(ClassroomProvider classroom) {
    return DropdownButton<String>(
      value: classroom.activeCode,
      isExpanded: true,
      underline: const SizedBox(),
      style: _title,
      items: [
        for (final code in classroom.codes)
          DropdownMenuItem(
            value: code,
            child: Text(
              classroom.nameOf(code),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const DropdownMenuItem(
          value: '',
          child: Row(
            children: [
              Icon(Icons.add, color: AppTheme.primary),
              SizedBox(width: 8),
              Text('New classroom', style: AppTheme.valueLabel),
            ],
          ),
        ),
      ],
      onChanged: (code) {
        if (code == null) return;
        if (code.isEmpty) {
          setState(() => _adding = true);
        } else {
          context.read<ClassroomProvider>().switchClass(code);
        }
      },
    );
  }
}

class _PublishDialog extends StatefulWidget {
  const _PublishDialog({required this.teacher});

  final bool teacher;

  @override
  State<_PublishDialog> createState() => _PublishDialogState();
}

class _PublishDialogState extends State<_PublishDialog> {
  final _titleInput = TextEditingController();
  final _descriptionInput = TextEditingController();
  ExerciseLevel _level = ExerciseLevel.easy;

  @override
  void dispose() {
    _titleInput.dispose();
    _descriptionInput.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(widget.teacher ? 'Publish exercise' : 'Share pattern'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleInput,
              autofocus: true,
              maxLength: maxExerciseTitleLength,
              decoration: const InputDecoration(labelText: 'Title'),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.teacher) ...[
              TextField(
                controller: _descriptionInput,
                maxLength: maxExerciseDescriptionLength,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final level in ExerciseLevel.values)
                    ChoiceChip(
                      label: Text('${_levelName(level)} · ${level.maxPoints}'),
                      selected: _level == level,
                      onSelected: (_) => setState(() => _level = level),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _titleInput.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, (
                  _titleInput.text,
                  _descriptionInput.text,
                  _level,
                )),
          child: Text(widget.teacher ? 'Publish' : 'Share'),
        ),
      ],
    );
  }
}
