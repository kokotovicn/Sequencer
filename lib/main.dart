import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/firebase_options.dart';
import 'package:sequencer/providers/classroom_provider.dart';
import 'package:sequencer/providers/connection_provider.dart';
import 'package:sequencer/providers/exercise_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/latency_provider.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/providers/song_provider.dart';
import 'package:sequencer/screens/home_screen.dart';
import 'package:sequencer/screens/setup_screen.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/services/clock_sync.dart';
import 'package:sequencer/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AudioEngine engine = AudioEngine();
  await engine.start();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final uid = await signIn();
  final connection = ConnectionProvider(signedIn: uid != null);

  final clock = uid == null ? null : ClockSync(uid);
  clock?.start();

  final profiles = ProfileProvider(uid: uid);
  await profiles.loadProfile();

  final language = LanguageProvider();
  await language.load();

  final classroom = ClassroomProvider(uid);
  await classroom.load();

  final latency = LatencyProvider(engine);
  await latency.load();

  final sequencer = SequencerProvider(engine, clock, latency);

  final exercises = ExerciseProvider(sequencer, classroom);

  final rooms = RoomProvider(sequencer, connection, clock, uid);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: connection),
        ChangeNotifierProvider.value(value: profiles),
        ChangeNotifierProvider.value(value: language),
        ChangeNotifierProvider.value(value: classroom),
        ChangeNotifierProvider.value(value: sequencer),
        ChangeNotifierProvider.value(value: exercises),
        ChangeNotifierProvider.value(value: rooms),
        ChangeNotifierProvider.value(value: latency),
        ChangeNotifierProvider(create: (_) => PatternProvider()),
        ChangeNotifierProvider(create: (_) => SongProvider()),
      ],
      child: const App(),
    ),
  );
}

Future<String?> signIn() async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user != null) {
    return user.uid;
  }
  try {
    final credential = await auth.signInAnonymously().timeout(
      const Duration(seconds: 8),
    );
    return credential.user?.uid;
  } catch (e) {
    debugPrint('sign in failed: $e');
    return null;
  }
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppTheme.pageBackground,
        colorScheme: ColorScheme.fromSeed(seedColor: AppTheme.primary),
      ),
      home: const Root(),
    );
  }
}

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>().profile;
    if (profile == null) {
      return const SetupScreen();
    }
    return const HomeScreen();
  }
}
