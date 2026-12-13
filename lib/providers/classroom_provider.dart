import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:sequencer/models/classroom.dart';
import 'package:sequencer/models/exercise_level.dart';
import 'package:sequencer/models/profile.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/models/shared_pattern.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sequencer/models/pattern.dart';
import 'package:sequencer/services/grade.dart';

import 'dart:math';

const int codeLength = 6;
const int maxClassroomNameLength = 40;

const String _codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

const _timeoutDuration = Duration(seconds: 8);

const maxExerciseTitleLength = 40;
const maxExerciseDescriptionLength = 300;

class ClassroomProvider extends ChangeNotifier {
  ClassroomProvider(this._uid);

  final String? _uid;

  final _db = FirebaseDatabase.instance;
  final _prefs = SharedPreferencesAsync();
  final _random = Random();

  List<String> _codes = [];
  Map<String, String> _names = {};

  List<StreamSubscription<DatabaseEvent>> _subscriptions = [];

  String? _activeCode;
  Classroom? _activeClass;
  List<Profile> _students = [];

  List<String> get codes => _codes;
  String? get activeCode => _activeCode;
  Classroom? get activeClassroom => _activeClass;
  List<Profile> get students => _students;

  List<SharedPattern> _exercise = [];
  Map<String, (double, int)> _effort = {};
  Set<String> _rated = {};

  List<SharedPattern> get exercise => _exercise;

  int _earned = 0;
  Set<int> _own = {};

  Set<int> get own => _own;
  int get balance => _earned - 8 * _own.length;

  List<SharedPattern> _shared = [];
  List<SharedPattern> get shared => _shared;

  (double, int)? effort(String exerciseId) {
    return _effort[exerciseId];
  }

  bool rated(String exerciseId) {
    return _rated.contains(exerciseId);
  }

  String nameOf(String code) {
    return _names[code] ?? code;
  }

  Future<void> load() async {
    List<String>? codes = await _prefs.getStringList('classroom_codes');
    String? saved = await _prefs.getString('classroom_code');

    if (_uid == null) return;

    if (codes != null) {
      _codes = List.of(codes);
    }

    if (saved != null && !_codes.contains(saved)) {
      _codes.add(saved);
    }

    _loadNames();

    if (saved != null) {
      _enter(saved);
    }
  }

  Future<bool> create(String name, String teacherName) async {
    try {
      for (int i = 0; i < 5; i++) {
        String code = _randomCode();
        final result = await _db
            .ref("classrooms/$code/meta")
            .runTransaction((current) {
              if (current != null) return Transaction.abort();

              return Transaction.success({
                'name': name.trim(),
                'teacherUid': _uid,
                'teacherName': teacherName,
              });
            })
            .timeout(_timeoutDuration);

        if (result.committed) {
          await _remember(code, name);
          _enter(code);
          return true;
        }
      }
    } catch (e) {
      // Ignore and return false
    }

    return false;
  }

  Future<bool> join(String rawCode, String studentName) async {
    String code = rawCode.toUpperCase().trim();
    if (code.length != codeLength) return false;

    try {
      final meta = await _db
          .ref("classrooms/$code/meta")
          .get()
          .timeout(_timeoutDuration);
      if (!meta.exists) return false;

      final studentsRef = _db.ref("classrooms/$code/students");

      await studentsRef
          .child(_uid!)
          .set({'name': studentName})
          .timeout(_timeoutDuration);
      await _remember(code, meta.child('name').value as String? ?? code);
      _enter(code);

      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> switchClass(String code) async {
    if (code == _activeCode) return;
    await _prefs.setString('classroom_code', code);
    _enter(code);
  }

  String _randomCode() {
    return List.generate(
      codeLength,
      (index) => _codeAlphabet[_random.nextInt(_codeAlphabet.length)],
    ).join();
  }

  Future<void> _remember(String code, String name) async {
    if (!_codes.contains(code)) {
      _codes.add(code);
    }

    _names[code] = name.trim();
    await _prefs.setStringList('classroom_codes', _codes);
    await _prefs.setString('classroom_code', code);
  }

  Future<void> _loadNames() async {
    for (int i = 0; i < _codes.length; i++) {
      String code = _codes[i];
      try {
        String codeName = await _db
            .ref("classrooms/$code/meta/name")
            .get()
            .timeout(_timeoutDuration)
            .then((snapshot) => snapshot.value as String? ?? code);
        _names[code] = codeName;
      } catch (e) {
        // Ignore and continue with the next code
      }
    }
    notifyListeners();
  }

  void _enter(String code) {
    for (int i = 0; i < _subscriptions.length; i++) {
      _subscriptions[i].cancel();
    }
    _subscriptions.clear();
    _activeCode = code;
    _activeClass = null;
    _students = [];
    _exercise = [];
    _effort = {};
    _rated = {};
    _earned = 0;
    _own = {};
    _shared = [];
    _subscriptions.add(
      _db.ref("classrooms/$code/meta").onValue.listen(_onInfo),
    );
    _subscriptions.add(
      _db.ref("classrooms/$code/students").onValue.listen(_onStudents),
    );
    _subscriptions.add(
      _db.ref("classrooms/$code/exercises").onValue.listen(_onExercises),
    );
    _subscriptions.add(
      _db.ref("classrooms/$code/results").onValue.listen(_onResults),
    );
    _subscriptions.add(
      _db.ref("classrooms/$code/wallets/$_uid").onValue.listen(_onWallet),
    );
    _subscriptions.add(
      _db.ref("classrooms/$code/shared").onValue.listen(_onShared),
    );
    notifyListeners();
  }

  void _onInfo(DatabaseEvent event) {
    if (event.snapshot.exists) {
      _activeClass = Classroom(
        name: event.snapshot.child('name').value as String,
        teacherProfile: Profile(
          name: event.snapshot.child('teacherName').value as String? ?? '',
          uid: event.snapshot.child('teacherUid').value as String? ?? '',
          role: Role.teacher,
        ),
      );
      _names[_activeCode!] = _activeClass!.name;
      notifyListeners();
    }
  }

  void _onStudents(DatabaseEvent event) {
    _students = [];
    for (final child in event.snapshot.children) {
      _students.add(
        Profile(
          uid: child.key!,
          name: child.child('name').value as String,
          role: Role.student,
        ),
      );
    }
    notifyListeners();
  }

  Future<bool> publish(
    String node,
    String title,
    String description,
    ExerciseLevel level,
    String byName,
    Pattern pattern,
  ) async {
    try {
      await _db
          .ref("classrooms/$_activeCode/$node")
          .push()
          .set({
            'title': title.trim(),
            'description': description.trim(),
            'level': level.name,
            'by': _uid,
            'byName': byName,
            'pattern': pattern.toJson(),
          })
          .timeout(_timeoutDuration);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<int?> submitPoints(
    SharedPattern exercise,
    Pattern attempt,
    Grade grade,
  ) async {
    final maxPoints = exercise.level.maxPoints;
    final points = grade.points(maxPoints);
    try {
      final snapshot = await _db
          .ref("classrooms/$_activeCode/wallets/$_uid/earned/${exercise.id}")
          .get()
          .timeout(_timeoutDuration);
      final best = snapshot.value is int ? snapshot.value as int : 0;
      final key = _db.ref().push().key!;

      await _db
          .ref("classrooms/$_activeCode")
          .update({
            if (best < maxPoints)
              'results/${exercise.id}/$_uid/attempts': ServerValue.increment(1),
            if (points > best) 'wallets/$_uid/earned/${exercise.id}': points,
            'submissions/${exercise.id}/$_uid/$key': {
              'at': ServerValue.timestamp,
              'pattern': attempt.toJson(),
              'levels': grade.levels,
            },
          })
          .timeout(_timeoutDuration);

      return points > best ? points - best : 0;
    } catch (e) {
      return null;
    }
  }

  Future<void> submitEffort(SharedPattern exercise, int effort) async {
    try {
      await _db
          .ref("classrooms/$_activeCode/results/${exercise.id}/$_uid/effort")
          .set(effort)
          .timeout(_timeoutDuration);
    } catch (e) {
      return;
    }
  }

  void _onExercises(DatabaseEvent event) {
    _exercise = _parse(event.snapshot);
    notifyListeners();
  }

  void _onResults(DatabaseEvent event) {
    final effort = <String, (double, int)>{};
    final rated = <String>{};
    for (final exercise in event.snapshot.children) {
      int sum = 0;
      int count = 0;
      for (final student in exercise.children) {
        final value = student.child('effort').value;
        if (value is int) {
          sum += value;
          count++;
          if (student.key == _uid) rated.add(exercise.key!);
        }
      }
      if (count > 0) effort[exercise.key!] = (sum / count, count);
    }
    _effort = effort;
    _rated = rated;
    notifyListeners();
  }

  List<SharedPattern> _parse(DataSnapshot snapshot) {
    final items = <SharedPattern>[];
    for (final child in snapshot.children) {
      final pattern = child.child('pattern').value;
      if (pattern is! Map) continue;
      final title = child.child('title').value as String? ?? '';
      items.add(
        SharedPattern(
          child.key!,
          title,
          child.child('description').value as String? ?? '',
          ExerciseLevel.values.asNameMap()[child.child('level').value] ??
              ExerciseLevel.easy,
          Pattern.fromJson(title, pattern),
          child.child('by').value as String? ?? '',
          child.child('byName').value as String? ?? '',
        ),
      );
    }
    return items;
  }

  Future<bool> buyInstrument(int index) async {
    if (balance < 8) return false;
    try {
      await _db
          .ref("classrooms/$_activeCode/wallets/$_uid/own/i$index")
          .set(true)
          .timeout(_timeoutDuration);
      return true;
    } catch (e) {
      return false;
    }
  }

  void _onWallet(DatabaseEvent event) {
    int points = 0;
    for (final child in event.snapshot.child('earned').children) {
      if (child.value is int) points += child.value as int;
    }
    Set<int> owned = {};
    for (final child in event.snapshot.child('own').children) {
      final index = int.tryParse(child.key!.substring(1));
      if (index != null) owned.add(index);
    }
    _earned = points;
    _own = owned;
    notifyListeners();
  }

  void _onShared(DatabaseEvent event) {
    _shared = _parse(event.snapshot);
    notifyListeners();
  }
}
