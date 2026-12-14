# Sequencer

**A mobile application for collaborative and gamified music creation**
*(Mobilna aplikacija za sodelovalno in igrificirano glasbeno ustvarjanje)*

Flutter app built for the bachelor's thesis of **Nikola Kokotović** at the Faculty of Computer and Information Science, University of Ljubljana (mentor: izr. prof. dr. Matevž Pesek).

Music education tends to focus on performing from notation, leaving composing and improvisation in the background. This app is a tool meant to support the musical creativity of music-school pupils. It extends the drum sequencer / piano-roll app that Emir Hodžić built for his diploma thesis, adding a classroom shared by a teacher and pupils, rooms where several pupils edit the same pattern on separate devices in real time, sharing patterns with the class, and ear-training exercises that are graded automatically and reward points. Free creation is never scored.

## Features

- **Sequencer, piano roll and song mode** – the views inherited from Hodžić's prototype. A pattern holds drum tracks with accents plus four layers of notes, each with its own instrument (TimGM6mb SoundFont). They work offline.
- **Profile and roles** – on first launch the user picks *pupil* or *teacher* and a name. No registration; the app signs in to Firebase anonymously in the background. UI in Slovene or English.
- **Classroom** – a teacher creates a classroom and gets a six-character code (no look-alike characters such as O/0). Pupils join with the code. Teachers can run several classrooms and pupils can be in several.
- **Exercises** – the teacher publishes the current pattern as an exercise (title, description, difficulty). A pupil listens to the hidden target and rebuilds it by ear. The submission is graded on six measures:

  | Measure | Correct | Close | Basis |
  |---|---|---|---|
  | Rhythm, accents, melody | Dice ≥ 0.9 | Dice ≥ 0.6 | own choice |
  | Tempo | ≤ 3 % | ≤ 8 % | Drake & Botte (1993) |
  | Swing | ≤ 8 ms | ≤ 18 ms | Frane & Shams (2017) |
  | Accent volume | ≤ 1 dB | ≤ 2 dB | Jesteadt et al. (1977) |

  Correct = 2 units, close = 1. Points are the unit sum / 12 × the exercise maximum (easy 8, medium 12, hard 16). Only the best attempt counts. The pupil sees the level per measure, not which notes are wrong. On leaving an exercise the pupil rates invested mental effort (Paas 1–9 scale), and the teacher sees the average per exercise.
- **Points and shop** – the first 8 instruments are free, the other 120 cost 8 points each. The balance is never stored; it is computed from best exercise scores minus purchases. Everything is unlocked for teachers, and for pupils inside exercises and rooms.
- **Pattern sharing** – pupils publish patterns to the class, in the same shape as exercises.
- **Rooms** – up to four pupils edit one pattern together. Each pupil owns one note layer (mute/volume per layer). Presence uses Firebase `onDisconnect`. Notes carry a stable id (microsecond timestamp + random number), so concurrent edits on different devices stay consistent.
- **Synchronised playback** – when anyone presses play, the pattern sounds at the same moment on every device (see below).

## Architecture

Four layers, as in the prototype: UI → providers (state, `provider` package) → services → models.

```
lib/
  models/     Note, Pattern, Track, Scale, Profile, Classroom, SharedPattern, …
  providers/  Sequencer, Song, Pattern, Profile, Language, Connection,
              Classroom, Exercise, Room, Latency
  services/   AudioEngine, isolate (SoundFont synthesis), Transport,
              ClockSync, grade, LatencyCalibrator, recorder, host clock
  screens/    setup, home, sequencer, piano roll, song mode, classroom
  widgets/    grid, knobs, room bar, exercise bar, instrument picker, dialogs
```

Changes compared with the prototype:

- The separate drum / synth / melody / song controllers are replaced by one **`AudioEngine`** and an isolate that renders the melody with `dart_melty_soundfont` and mixes the drums into it.
- `PianoRollProvider` is merged into **`SequencerProvider`**, so drums and notes share one step count. Tempo, swing and step count live in the **`Transport`**.
- A note stores its **MIDI key** (60–84, C4–C6) instead of a piano-roll row, so it means the same pitch in every scale. Start and duration are in steps and may be fractional.

### Audio engine

Time is measured in **audio frames** (44,100 per second), not milliseconds. The engine tracks two numbers: frames requested from the isolate and frames SoLoud has actually played. A single 5 ms timer tops the queue up in 1024-frame chunks whenever fewer than 2 × 1024 frames (46.4 ms) are waiting. That closed loop keeps latency from growing, which happened in the prototype. Drums and notes are scheduled at exact frames on the transport's grid.

### Clock sync and output latency

- **`ClockSync`** estimates the Firebase server clock (Cristian's algorithm over timestamped writes to `clock/{uid}`). Playback starts at a shared server time, `startAtServerMs`, and each device converts it to a frame on its own counter.
- The **anchor** is reconciled continuously between the played-frame counter and the server clock, so underruns and drift do not pile up.
- **Output latency** (OS buffers, driver, DAC) differs per device. Each device measures its own with the microphone: six snare hits, onset detection on the recording, median of at least four consistent hits. The result is subtracted when the shared start is converted to a frame. A manual ±300 ms offset is also available.

### Firebase

Firebase Authentication (anonymous) and Realtime Database in `europe-west1`. RTDB was chosen over Firestore for writes at any depth (one toggled step = one value), built-in presence / `onDisconnect`, and immediate listener updates.

```
clock/{uid}
classrooms/{code}/
  meta                         name, teacherUid, teacherName
  students/{uid}               name
  exercises/{id}               title, description, level, by, byName, pattern
  shared/{id}                  same as exercises
  results/{exerciseId}/{uid}   attempts, effort
  submissions/{exerciseId}/{uid}/{id}   at, pattern, levels
  wallets/{uid}/earned/{exerciseId}, own/i{index}
  rooms/{n}/
    members/{uid}              name, online, slot, offlineAt
    slots/{k}                  uid
    workspace/
      transport                bpm, swing, stepCount, accentVolume, playing, startAtServerMs
      tracks/t{i}              steps/s{j}, accents/s{j}, volume
      layers/l{k}/             instrument, notes/{noteId}
```

Actions where the user must know the result (create classroom, submit, buy) wait at most 8 s for server confirmation, then report an error.

## Platform

Developed and tested on **Android** (tablet). Almost everything is Dart. Kotlin is used only for microphone recording during latency calibration (`AudioRecord` at 48 kHz, low-latency source, timestamps on `CLOCK_MONOTONIC`), called over a platform channel. The clock is read synchronously through `dart:ffi`. SoLoud plays through AAudio. `flutter_soloud` is vendored under `packages/`.

## Running

```bash
flutter pub get
flutter run --release      # use --profile for logs; debug-mode JIT causes audio underruns
```

The Firebase config (`lib/firebase_options.dart`, `android/app/google-services.json`) points to the thesis project. To use your own backend, run `flutterfire configure`.

## Evaluation (summary)

Tested with ten students of the Academy of Music using UEQ, the Creativity Support Index, the TENS-Task scale, automatic grading of one exercise and a mental-effort rating. All UEQ scales reached at least *above average*. The mean CSI was 76.5 / 100, and participants reported autonomy and competence during collaborative creation. One of four groups solved the exercise completely. The stored submissions showed that the grading cannot tell a pattern shifted by one step from a wrong one. The study measures perceived creativity support, not creativity development, and the participants are not the app's target users (music-school pupils).

## Acknowledgements

Based on the app by Emir Hodžić from his diploma thesis at UL FRI. Instrument sounds from the TimGM6mb SoundFont.
