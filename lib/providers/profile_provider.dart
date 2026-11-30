import 'package:flutter/material.dart';
import 'package:sequencer/models/profile.dart';
import 'package:sequencer/models/role.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileProvider extends ChangeNotifier {
  final String? uid;

  ProfileProvider({this.uid});

  final prefs = SharedPreferencesAsync();
  Profile? profile;

  Future<void> loadProfile() async {
    final Role? role = Role.values.asNameMap()[await prefs.getString('role')];
    final String? name = await prefs.getString('name');

    if (role != null && name != null) {
      profile = Profile(uid: uid ?? '', name: name, role: role);
    }
  }

  Future<void> saveProfile(Profile profile) async {
    this.profile = profile;
    await prefs.setString('name', profile.name);
    await prefs.setString('role', profile.role.name);
    notifyListeners();
  }
}
