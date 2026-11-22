import 'package:flutter/material.dart';
import 'package:sequencer/services/audio_engine.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  AudioEngine engine = AudioEngine();
  await engine.start();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepPurple)),
      home: const Scaffold(body: Center(child: Text('Hello, World!'))),
    );
  }
}
