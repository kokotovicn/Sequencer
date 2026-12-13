import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/models/scale.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/theme.dart';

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

  Future<void> _joinRoom(int room) async {
    final code = context.read<ClassroomProvider>().activeCode!;
    final name = context.read<ProfileProvider>().profile!.name;
    final rooms = context.read<RoomProvider>();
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
