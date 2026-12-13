import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/scale.dart';
import 'package:sequencer/models/exercise_level.dart';
import 'package:sequencer/models/shared_pattern.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/exercise_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/latency_provider.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/strings.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/models/pattern.dart';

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
    final s = context.read<LanguageProvider>().strings;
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
      messenger.showSnackBar(SnackBar(content: Text(s.classroomFailed)));
    }
  }

  Future<void> _publish() async {
    final profile = context.read<ProfileProvider>().profile!;
    final teacher = profile.role == Role.teacher;
    final classroom = context.read<ClassroomProvider>();
    final s = context.read<LanguageProvider>().strings;
    final messenger = ScaffoldMessenger.of(context);
    final pattern = context.read<SequencerProvider>().snapshot('');

    if (pattern.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(s.emptyPattern)));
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
              ? s.publishFailed
              : teacher
              ? s.exercisePublished
              : s.patternShared,
        ),
      ),
    );
  }

  void _load(SharedPattern shared) {
    final memory = context.read<PatternProvider>();
    final own = context.read<ClassroomProvider>().own;
    final s = context.read<LanguageProvider>().strings;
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

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.addedToPatterns(name))));
  }

  Future<void> _joinRoom(int room) async {
    final code = context.read<ClassroomProvider>().activeCode!;
    final name = context.read<ProfileProvider>().profile!.name;
    final rooms = context.read<RoomProvider>();
    final latency = context.read<LatencyProvider>();
    final s = context.read<LanguageProvider>().strings;
    final messenger = ScaffoldMessenger.of(context);

    final result = await rooms.joinRoom(code, room, name);
    if (result != JoinResult.joined) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result == JoinResult.full ? s.roomFull : s.roomJoinFailed,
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
        title: Text(s.calibrationTitle),
        content: Text(s.calibrationInfo),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(s.start),
          ),
        ],
      ),
    );

    final error = await latency.calibrate();
    if (error != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(s.calibrationError(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final teacher =
        context.watch<ProfileProvider>().profile!.role == Role.teacher;
    final classroom = context.watch<ClassroomProvider>();
    final info = classroom.activeClassroom;
    final shared = classroom.shared;

    if (classroom.activeCode == null || _adding) {
      return _entry(s, teacher, classroom.activeCode != null);
    }
    if (info == null) {
      return Center(
        child: Text(
          s.loadingClassroom(classroom.activeCode!),
          style: AppTheme.valueLabel,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _switcher(s, teacher, classroom),
        const SizedBox(height: 4),
        Text(
          s.teacherName(info.teacherProfile.name),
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
              s.exercises(classroom.exercise.length),
              style: AppTheme.sectionLabel,
            ),
            const Spacer(),
            if (teacher)
              FilledButton(onPressed: _publish, child: Text(s.publishCurrent)),
          ],
        ),
        const SizedBox(height: 8),
        if (classroom.exercise.isEmpty)
          Text(s.noExercises, style: AppTheme.valueLabel),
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
                    '${s.level(exercise.level)} · ${s.upToPoints(exercise.level.maxPoints)}',
                    style: AppTheme.valueLabel,
                  ),
                  if (teacher)
                    Text(
                      s.effortSummary(classroom.effort(exercise.id)),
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
                s.sharedPatterns(shared.length),
                style: AppTheme.sectionLabel,
              ),
              const Spacer(),
              FilledButton(onPressed: _publish, child: Text(s.shareCurrent)),
            ],
          ),
          const SizedBox(height: 8),
          if (shared.isEmpty)
            Text(s.noSharedPatterns, style: AppTheme.valueLabel),
          for (final item in shared)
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
          Text(s.rooms, style: AppTheme.sectionLabel),
          const SizedBox(height: 8),
          for (var room = 1; room <= scaleNames.length; room++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text(s.room(room)),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () => _joinRoom(room),
                    child: Text(s.join),
                  ),
                ],
              ),
            ),
        ],
        const SizedBox(height: 24),
        Text(
          s.students(classroom.students.length),
          style: AppTheme.sectionLabel,
        ),
        const SizedBox(height: 8),
        if (classroom.students.isEmpty)
          Text(s.noStudents, style: AppTheme.valueLabel),
        for (final student in classroom.students)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(student.name),
          ),
      ],
    );
  }

  Widget _entry(Strings s, bool teacher, bool canCancel) {
    final canSubmit = _input.text.trim().isNotEmpty && !_busy;

    return Center(
      child: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(teacher ? s.createClassroom : s.joinClassroom, style: _title),
            const SizedBox(height: 16),
            TextField(
              controller: _input,
              maxLength: teacher ? maxClassroomNameLength : codeLength,
              decoration: InputDecoration(
                labelText: teacher ? s.classroomName : s.classroomCode,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) {
                if (canSubmit) _submit();
              },
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: canSubmit ? _submit : null,
              child: Text(teacher ? s.create : s.join),
            ),
            if (canCancel)
              TextButton(
                onPressed: () => setState(() {
                  _adding = false;
                  _input.clear();
                }),
                child: Text(s.cancel),
              ),
          ],
        ),
      ),
    );
  }

  Widget _switcher(Strings s, bool teacher, ClassroomProvider classroom) {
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
        DropdownMenuItem(
          value: '',
          child: Row(
            children: [
              const Icon(Icons.add, color: AppTheme.primary),
              const SizedBox(width: 8),
              Text(s.newClassroom, style: AppTheme.valueLabel),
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
    final s = context.watch<LanguageProvider>().strings;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.teacher ? s.publishExercise : s.sharePattern),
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
              decoration: InputDecoration(labelText: s.title),
              onChanged: (_) => setState(() {}),
            ),
            if (widget.teacher) ...[
              TextField(
                controller: _descriptionInput,
                maxLength: maxExerciseDescriptionLength,
                maxLines: 3,
                decoration: InputDecoration(labelText: s.description),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final level in ExerciseLevel.values)
                    ChoiceChip(
                      label: Text('${s.level(level)} · ${level.maxPoints}'),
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
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _titleInput.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, (
                  _titleInput.text,
                  _descriptionInput.text,
                  _level,
                )),
          child: Text(widget.teacher ? s.publish : s.share),
        ),
      ],
    );
  }
}
