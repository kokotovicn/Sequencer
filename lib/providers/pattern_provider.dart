import 'package:flutter/material.dart';
import 'package:sequencer/models/pattern.dart';

class PatternProvider extends ChangeNotifier {
  final List<Pattern> patterns = [];
  int? selected;

  String buildName(String name) {
    int nameCount = patterns.where((pattern) => pattern.name == name).length;
    if (nameCount > 0) {
      name = '$name $nameCount';
    }
    return name;
  }

  void save(Pattern pattern) {
    patterns.add(pattern);
    selected = patterns.indexOf(pattern);
    notifyListeners();
  }

  void update(Pattern pattern) {
    patterns[selected!] = pattern;
    notifyListeners();
  }

  void select(int index) {
    selected = index;
    notifyListeners();
  }

  void deselect() {
    selected = null;
    notifyListeners();
  }

  void delete(int index) {
    patterns.removeAt(index);
    if (selected == index) {
      selected = null;
    } else if (selected != null && selected! > index) {
      selected = selected! - 1;
    }
    notifyListeners();
  }
}
