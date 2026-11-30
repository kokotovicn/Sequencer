import 'package:flutter/material.dart';
import 'package:sequencer/services/audio_engine.dart';
import 'package:sequencer/providers/pattern_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/providers/song_provider.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/screens/home_screen.dart';
import 'package:sequencer/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AudioEngine engine = AudioEngine();
  await engine.start();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SequencerProvider(engine)),
        ChangeNotifierProvider(create: (_) => PatternProvider()),
        ChangeNotifierProvider(create: (_) => SongProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppTheme.pageBackground,
        colorScheme: ColorScheme.fromSeed(seedColor: AppTheme.primary),
      ),
      home: const HomeScreen(),
    );
  }
}

class SequencerScreen extends StatelessWidget {
  const SequencerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sequencerProvider = Provider.of<SequencerProvider>(context);
    return Scaffold(body: Center(child: Text('Hello, World!')));
  }
}
