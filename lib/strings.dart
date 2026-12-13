import 'dart:io';

import 'package:sequencer/models/instruments.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/models/exercise_level.dart';
import 'package:sequencer/providers/latency_provider.dart';
import 'package:sequencer/models/track.dart';
import 'package:sequencer/services/grade.dart';
import 'package:sequencer/widgets/view_selector.dart';
import 'package:sequencer/models/scale.dart';

class Strings {
  const Strings(this.sl);

  final bool sl;

  String get whoAreYou => sl ? 'Kdo si?' : 'Who are you?';
  String get yourName => sl ? 'Tvoje ime' : 'Your name';
  String get continueButton => sl ? 'Naprej' : 'Continue';
  String get offline => sl ? 'Brez povezave' : 'Offline';

  String get cancel => sl ? 'Prekliči' : 'Cancel';
  String get join => sl ? 'Pridruži se' : 'Join';

  String get createClassroom => sl ? 'Ustvari razred' : 'Create a classroom';
  String get newClassroom => sl ? 'Nov razred' : 'New classroom';
  String get joinClassroom => sl ? 'Pridruži se razredu' : 'Join a classroom';
  String get classroomName => sl ? 'Ime razreda' : 'Classroom name';
  String get classroomCode => sl ? 'Koda razreda' : 'Classroom code';
  String get create => sl ? 'Ustvari' : 'Create';
  String get classroomFailed => sl
      ? 'Ni uspelo. Preveri kodo in povezavo.'
      : 'That did not work. Check the code and the connection.';
  String loadingClassroom(String code) =>
      sl ? 'Nalagam razred $code …' : 'Loading classroom $code…';
  String teacherName(String name) => sl ? 'Učitelj: $name' : 'Teacher: $name';

  String exercises(int n) => sl ? 'Vaje ($n)' : 'Exercises ($n)';
  String get publishCurrent =>
      sl ? 'Objavi trenutni vzorec' : 'Publish current pattern';
  String get noExercises => sl ? 'Še ni vaj.' : 'No exercises yet.';
  String upToPoints(int n) => sl ? 'do $n točk' : 'up to $n points';

  String sharedPatterns(int n) =>
      sl ? 'Deljeni vzorci ($n)' : 'Shared patterns ($n)';
  String get shareCurrent =>
      sl ? 'Deli trenutni vzorec' : 'Share current pattern';
  String get noSharedPatterns =>
      sl ? 'Še ni deljenih vzorcev.' : 'No shared patterns yet.';
  String addedToPatterns(String name) => sl
      ? '»$name« dodan med tvoje vzorce.'
      : '"$name" added to your patterns.';

  String get rooms => sl ? 'Sobe' : 'Rooms';
  String room(int n) =>
      sl ? 'Soba: ${scale(n - 1)}' : '${scaleNames[n - 1]} room';
  String get roomJoinFailed => sl
      ? 'Pridružitev ni uspela. Preveri povezavo.'
      : 'Could not join. Check the connection.';
  String get leaveRoom => sl ? 'Zapusti sobo' : 'Leave room';
  String get roomFull => sl ? 'Soba je polna.' : 'The room is full.';
  String get removedFromRoom => sl
      ? 'Predolgo si bil brez povezave, zato si bil odstranjen iz sobe.'
      : 'You were offline too long and were removed from the room.';

  String students(int n) => sl ? 'Učenci ($n)' : 'Students ($n)';
  String get noStudents => sl ? 'Še ni učencev.' : 'No students yet.';

  String get emptyPattern =>
      sl ? 'Trenutni vzorec je prazen.' : 'The current pattern is empty.';
  String get publishExercise => sl ? 'Objavi vajo' : 'Publish exercise';
  String get sharePattern => sl ? 'Deli vzorec' : 'Share pattern';
  String get title => sl ? 'Naslov' : 'Title';
  String get description => sl ? 'Opis' : 'Description';
  String get publish => sl ? 'Objavi' : 'Publish';
  String get share => sl ? 'Deli' : 'Share';
  String get publishFailed => sl
      ? 'Objava ni uspela. Preveri povezavo.'
      : 'Could not publish. Check the connection.';
  String get exercisePublished =>
      sl ? 'Vaja je objavljena.' : 'Exercise published.';
  String get patternShared => sl ? 'Vzorec je deljen.' : 'Pattern shared.';

  String level(ExerciseLevel level) => switch (level) {
    ExerciseLevel.easy => sl ? 'Lahka' : 'Easy',
    ExerciseLevel.medium => sl ? 'Srednja' : 'Medium',
    ExerciseLevel.hard => sl ? 'Težka' : 'Hard',
  };

  String effortSummary((double, int)? effort) {
    if (effort == null) {
      return sl ? 'Še ni ocen miselnega napora' : 'No effort ratings yet';
    }
    final (average, count) = effort;
    final value = average.toStringAsFixed(1);
    if (!sl) {
      final ratings = count == 1 ? '1 rating' : '$count ratings';
      return 'Average effort $value / 9 · $ratings';
    }
    final ratings = _count(count, 'ocena', 'oceni', 'ocene', 'ocen');
    return 'Povprečni napor ${value.replaceAll('.', ',')} / 9 · $ratings';
  }

  String view(AppView view) => switch (view) {
    AppView.sequencer => sl ? 'Sekvencer' : 'Sequencer',
    AppView.pianoRoll => sl ? 'Melodija' : 'Piano Roll',
    AppView.songMode => sl ? 'Skladba' : 'Song Mode',
    AppView.classroom => sl ? 'Razred' : 'Classroom',
  };

  String get tempo => sl ? 'TEMPO' : 'TEMPO';
  String get swing => sl ? 'SWING' : 'SWING';
  String get accent => sl ? 'AKCENT' : 'ACCENT';
  String steps(int n) => sl ? '$n korakov' : '$n Steps';
  String track(int index) => sl
      ? const ['Veliki boben', 'Mali boben', 'Hi-hat', 'Bas'][index]
      : trackNames[index];

  String get patternMemory => sl ? 'SHRANJENI VZORCI' : 'PATTERN MEMORY';
  String get update => sl ? 'Posodobi' : 'Update';
  String get saveAs => sl ? 'Shrani kot' : 'Save As';
  String get newPattern => sl ? 'Nov' : 'New';
  String get defaultPatternName => sl ? 'Vzorec' : 'Pattern';
  String get noSavedPatterns =>
      sl ? 'Še ni shranjenih vzorcev.' : 'No saved patterns yet.';
  String get savePatternAs => sl ? 'Shrani vzorec kot' : 'Save pattern as';
  String get name => sl ? 'Ime' : 'Name';
  String get save => sl ? 'Shrani' : 'Save';
  String get deletePattern => sl ? 'Izbriši vzorec' : 'Delete pattern';
  String confirmDelete(String name) => sl
      ? 'Izbrišem »$name«? Tega ni mogoče razveljaviti.'
      : 'Delete "$name"? This cannot be undone.';
  String get delete => sl ? 'Izbriši' : 'Delete';

  String get snapToGrid => sl ? 'Poravnaj na mrežo' : 'Snap to grid';

  String get stop => sl ? 'Ustavi' : 'Stop';
  String get playSong => sl ? 'Predvajaj skladbo' : 'Play song';
  String playingSong(int position, int length, String name) => sl
      ? 'Predvajam $position od $length: $name'
      : 'Playing $position of $length: $name';
  String get patternsLabel => sl ? 'VZORCI' : 'PATTERNS';
  String get savePatternsFirst => sl
      ? 'Najprej shrani vzorce v sekvencerju.'
      : 'Save patterns in the Sequencer first.';
  String get arrangement => sl ? 'ZAPOREDJE' : 'ARRANGEMENT';
  String get tapToAdd => sl
      ? 'Tapni vzorec zgoraj, da ga dodaš.'
      : 'Tap a pattern above to add it.';
  String deleted(String name) => sl ? '$name (izbrisan)' : '$name (deleted)';

  String speaker(int ms) => sl ? 'Zvočnik $ms ms' : 'Speaker $ms ms';
  String delay(int ms) => sl ? 'Zamik $ms ms' : 'Delay $ms ms';
  String get calibrate => sl ? 'Umeri' : 'Calibrate';
  String get listening => sl ? 'Poslušam …' : 'Listening…';

  String calibrationError(CalibrationError error) {
    if (error == CalibrationError.failed) {
      return sl
          ? 'Umerjanje ni uspelo. Pojačaj zvok, poskrbi za tišino v prostoru '
                'in poskusi znova.'
          : 'Calibration failed. Turn the volume up, keep the room quiet and '
                'try again.';
    }
    if (Platform.isAndroid) {
      return sl
          ? 'Dostop do mikrofona je izklopljen. Dovoli ga v Nastavitve → '
                'Aplikacije → sequencer → Dovoljenja → Mikrofon.'
          : 'Microphone access is off. Allow it in Settings → Apps → '
                'sequencer → Permissions → Microphone.';
    }
    if (Platform.isIOS) {
      return sl
          ? 'Dostop do mikrofona je izklopljen. Dovoli ga v Nastavitve → '
                'Zasebnost in varnost → Mikrofon.'
          : 'Microphone access is off. Allow it in Settings → '
                'Privacy & Security → Microphone.';
    }
    return sl
        ? 'Dostop do mikrofona je izklopljen. Dovoli ga v Sistemske '
              'nastavitve → Zasebnost in varnost → Mikrofon.'
        : 'Microphone access is off. Allow it in System Settings → '
              'Privacy & Security → Microphone.';
  }

  String role(Role role) => switch (role) {
    Role.student => sl ? 'Učenec' : 'Student',
    Role.teacher => sl ? 'Učitelj' : 'Teacher',
  };

  String points(int n) {
    if (!sl) return n == 1 ? '1 point' : '$n points';
    return _count(n, 'točka', 'točki', 'točke', 'točk');
  }

  String _count(int n, String one, String two, String few, String many) {
    final rest = n.abs() % 100;
    if (rest == 1) return '$n $one';
    if (rest == 2) return '$n $two';
    if (rest == 3 || rest == 4) return '$n $few';
    return '$n $many';
  }

  String category(int index) => sl
      ? const [
          'Klavir',
          'Kromatična tolkala',
          'Orgle',
          'Kitara',
          'Bas',
          'Godala',
          'Ansambel',
          'Trobila',
          'Pihala z jezičkom',
          'Flavte in piščali',
          'Sintetizator (solo)',
          'Sintetizator (podlaga)',
          'Sintetizator (efekti)',
          'Folk',
          'Tolkala',
          'Zvoki',
        ][index]
      : instrumentCategories[index];

  String get instrument => sl ? 'Inštrument' : 'Instrument';
  String buyInstrument(String name) => sl ? 'Kupi $name?' : 'Buy $name?';
  String instrumentCost(int balance) => sl
      ? 'Stane 8 točk. Imaš ${points(balance)}.'
      : 'It costs 8 points. You have $balance.';
  String get buy => sl ? 'Kupi' : 'Buy';
  String get buyFailed => sl
      ? 'Nakup ni uspel. Preveri povezavo.'
      : 'Could not buy. Check the connection.';

  String get calibrationTitle => sl ? 'Umerjanje zvoka' : 'Sound calibration';
  String get calibrationInfo => sl
      ? 'Naprava bo zdaj umerila zvok. Pojačaj zvok in poskrbi, da je v '
            'prostoru tiho. Umerjanje traja približno 5 sekund.'
      : 'This device will now calibrate its sound. Turn your volume up and '
            'make sure the room is quiet. Calibration takes about 5 seconds.';
  String get start => sl ? 'Začni' : 'Start';

  String get playTarget => sl ? 'Predvajaj cilj' : 'Play target';
  String get stopTarget => sl ? 'Ustavi cilj' : 'Stop target';
  String get submit => sl ? 'Oddaj' : 'Submit';
  String get exitExercise => sl ? 'Zapusti vajo' : 'Exit exercise';

  String get result => sl ? 'Rezultat' : 'Result';
  String get close => sl ? 'Zapri' : 'Close';
  String get noNewPoints => sl ? 'Ni novih točk' : 'No new points';
  String score(int points, int maxPoints) =>
      '$points / ${this.points(maxPoints)}';
  String gained(int n) => '+${points(n)}';

  String measure(int index) => sl
      ? const [
          'Ritem',
          'Akcenti',
          'Melodija',
          'Tempo',
          'Swing',
          'Glasnost akcentov',
        ][index]
      : const [
          'Rhythm',
          'Accents',
          'Melody',
          'Tempo',
          'Swing',
          'Accent volume',
        ][index];

  String gradeLevel(GradeLevel level) => switch (level) {
    GradeLevel.correct => sl ? 'Pravilno' : 'Correct',
    GradeLevel.close => sl ? 'Blizu' : 'Close',
    GradeLevel.wrong => sl ? 'Napačno' : 'Wrong',
  };

  String get effortTitle => sl ? 'Miselni trud' : 'Mental effort';
  String get effortQuestion => sl
      ? 'Koliko miselnega truda si vložil v to vajo?'
      : 'How much mental effort did you put into this exercise?';
  String get tapNumber => sl ? 'Tapni številko.' : 'Tap a number.';
  String effortLabel(int value) => sl
      ? const [
          'Zelo, zelo majhen miselni trud',
          'Zelo majhen miselni trud',
          'Majhen miselni trud',
          'Razmeroma majhen miselni trud',
          'Ne majhen ne velik miselni trud',
          'Razmeroma velik miselni trud',
          'Velik miselni trud',
          'Zelo velik miselni trud',
          'Zelo, zelo velik miselni trud',
        ][value - 1]
      : const [
          'Very, very low mental effort',
          'Very low mental effort',
          'Low mental effort',
          'Rather low mental effort',
          'Neither low nor high mental effort',
          'Rather high mental effort',
          'High mental effort',
          'Very high mental effort',
          'Very, very high mental effort',
        ][value - 1];

  String get you => sl ? 'Ti' : 'You';

  String scale(int index) => sl
      ? const [
          'Pentatonika',
          'Dur',
          'Eolski',
          'Dorski',
          'Frigijski',
          'Harmonični mol',
        ][index]
      : scaleNames[index];
}
