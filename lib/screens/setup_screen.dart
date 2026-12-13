import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/models/profile.dart';
import 'package:sequencer/models/role.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/profile_provider.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/language_toggle.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name = TextEditingController();
  Role? _role;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canContinue => _role != null && _name.text.isNotEmpty;

  void _continue() {
    final profiles = context.read<ProfileProvider>();
    profiles.saveProfile(
      Profile(uid: profiles.uid ?? '', name: _name.text, role: _role!),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerRight,
                child: LanguageToggle(),
              ),
              const SizedBox(height: 8),
              Text(
                s.whoAreYou,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final role in Role.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: ChoiceChip(
                        label: Text(s.role(role)),
                        selected: _role == role,
                        onSelected: (_) => setState(() => _role = role),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                maxLength: maxNameLength,
                decoration: InputDecoration(labelText: s.yourName),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (_canContinue) _continue();
                },
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _canContinue ? _continue : null,
                child: Text(s.continueButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
