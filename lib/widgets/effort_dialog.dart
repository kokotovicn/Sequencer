import 'package:flutter/material.dart';
import 'package:sequencer/theme.dart';

const _effortLabels = [
  'Very, very low mental effort',
  'Very low mental effort',
  'Low mental effort',
  'Rather low mental effort',
  'Neither low nor high mental effort',
  'Rather high mental effort',
  'High mental effort',
  'Very high mental effort',
  'Very, very high mental effort',
];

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

    return AlertDialog(
      title: const Text('Mental effort'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'How much mental effort did you put into this exercise?',
            ),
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
              effort == null ? 'Tap a number.' : _effortLabels[effort - 1],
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
          child: const Text('Continue'),
        ),
      ],
    );
  }
}
