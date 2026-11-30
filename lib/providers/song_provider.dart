import 'package:flutter/material.dart';
import 'package:sequencer/models/pattern.dart';

class SongProvider extends ChangeNotifier {
  final List<SongItem> songItems = [];

  void add(SongItem item) {
    songItems.add(item);
    notifyListeners();
  }

  void remove(int index) {
    songItems.removeAt(index);
    notifyListeners();
  }

  void setRepeats(int index, int repeats) {
    songItems[index].repeats = repeats.clamp(1, 16);
    notifyListeners();
  }

  void move(int oldIndex, int newIndex) {
    final item = songItems.removeAt(oldIndex);
    songItems.insert(newIndex, item);
    notifyListeners();
  }

  List<Pattern> playlist() {
    final List<Pattern> playlist = [];
    for (final item in songItems) {
      for (int i = 0; i < item.repeats; i++) {
        playlist.add(item.pattern);
      }
    }
    return playlist;
  }
}
