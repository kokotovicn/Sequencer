import 'package:sequencer/models/role.dart';

const maxNameLength = 20;

class Profile {
  final String uid;
  final String name;
  final Role role;

  Profile({required this.uid, required this.name, required this.role});
}
