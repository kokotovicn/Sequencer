import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/theme.dart';

Future<int?> showEffortDialog(BuildContext context) {
  return showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const EffortDialog(),
  );
}

class EffortDialog extends StatefulWidget {
  const EffortDialog({super.key});

  @override
  State<EffortDialog> createState() => _EffortDialogState();
}

class _EffortDialogState extends State<EffortDialog> {
  int? _effort;

  @override
  Widget build(BuildContext context) {
    final effort = _effort;
    final colors = Theme.of(context).colorScheme;
    final s = context.watch<LanguageProvider>().strings;

    return AlertDialog(
      title: Text(s.effortTitle),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.effortQuestion),
            const SizedBox(height: 16),
            Row(
              children: [
                for (var value = 1; value <= 9; value++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Material(
                        color: effort == value
                            ? colors.primary
                            : colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: effort == value
                                ? colors.primary
                                : colors.outlineVariant,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => setState(() => _effort = value),
                          child: SizedBox(
                            height: 40,
                            child: Center(
                              child: Text(
                                '$value',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: effort == value
                                      ? colors.onPrimary
                                      : colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              effort == null ? s.tapNumber : s.effortLabel(effort),
              style: AppTheme.sectionLabel,
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: effort == null
              ? null
              : () => Navigator.pop(context, effort),
          child: Text(s.continueButton),
        ),
      ],
    );
  }
}
