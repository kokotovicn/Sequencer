import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:sequencer/models/classroom.dart';
import 'package:sequencer/models/profile.dart';
import 'package:sequencer/models/role.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:math';

const int codeLength = 6;
const int maxClassroomNameLength = 40;

const String _codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

const _timeoutDuration = Duration(seconds: 8);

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
    _subscriptions.add(
      _db.ref("classrooms/$code/meta").onValue.listen(_onInfo),
    );
    _subscriptions.add(
      _db.ref("classrooms/$code/students").onValue.listen(_onStudents),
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
}
