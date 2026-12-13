import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class ConnectionProvider extends ChangeNotifier {
  final bool signedIn;
  bool _online = false;
  bool get online => _online;
  bool _cut = false;
  bool get cut => _cut;

  ConnectionProvider({required this.signedIn}) {
    if (!signedIn) return;
    _online = true;

    FirebaseDatabase.instance
        .ref('.info/connected')
        .onValue
        .listen(_onConnection);
  }

  void toggleCut() {
    _cut = !_cut;
    if (_cut) {
      FirebaseDatabase.instance.goOffline();
    } else {
      FirebaseDatabase.instance.goOnline();
    }
    notifyListeners();
  }

  void _onConnection(DatabaseEvent event) {
    _online = event.snapshot.value as bool? ?? false;
    notifyListeners();
  }
}
