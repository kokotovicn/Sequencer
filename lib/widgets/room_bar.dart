import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sequencer/providers/connection_provider.dart';
import 'package:sequencer/providers/language_provider.dart';
import 'package:sequencer/providers/room_provider.dart';
import 'package:sequencer/providers/latency_provider.dart';
import 'package:sequencer/providers/sequencer_provider.dart';
import 'package:sequencer/theme.dart';
import 'package:sequencer/widgets/knob.dart';

class RoomBar extends StatelessWidget {
  const RoomBar({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<LanguageProvider>().strings;
    final rooms = context.watch<RoomProvider>();
    final latency = context.watch<LatencyProvider>();
    final sequencer = context.watch<SequencerProvider>();
    final connection = context.watch<ConnectionProvider>();
    final room = rooms.room;
    if (room == null) return const SizedBox.shrink();

    final members = [
      ...rooms.members.where((member) => member.slot == rooms.mySlot),
      ...rooms.members.where((member) => member.slot != rooms.mySlot),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppTheme.cardBorder)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(s.room(room), style: AppTheme.sectionLabel),
              ),
              for (final member in members)
                _LayerChip(
                  member: member,
                  label: member.slot == rooms.mySlot ? s.you : member.name,
                  color: member.slot == rooms.mySlot
                      ? AppTheme.myLayer
                      : AppTheme.layerColors[member.slot],
                ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(s.speaker(latency.measuredMs), style: AppTheme.valueLabel),
              TextButton(
                onPressed: latency.calibrating || sequencer.isPlaying
                    ? null
                    : () async {
                        final error = await latency.calibrate();
                        if (error != null && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(s.calibrationError(error))),
                          );
                        }
                      },
                child: Text(latency.calibrating ? s.listening : s.calibrate),
              ),
              IconButton(
                onPressed: () => sequencer.changeDelay(-5),
                icon: const Icon(Icons.remove),
              ),
              Text(s.delay(latency.delayMs), style: AppTheme.valueLabel),
              IconButton(
                onPressed: () => sequencer.changeDelay(5),
                icon: const Icon(Icons.add),
              ),
              if (kDebugMode)
                IconButton(
                  key: const Key('cutConnection'),
                  onPressed: connection.toggleCut,
                  icon: Icon(connection.cut ? Icons.cloud_off : Icons.cloud),
                  color: connection.cut ? Colors.red : null,
                ),
              const SizedBox(width: 12),
              OutlinedButton(onPressed: rooms.leave, child: Text(s.leaveRoom)),
            ],
          ),
        ],
      ),
    );
  }
}

class _LayerChip extends StatelessWidget {
  const _LayerChip({
    required this.member,
    required this.label,
    required this.color,
  });

  final RoomMember member;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final sequencer = context.watch<SequencerProvider>();
    final muted = sequencer.layerMuted[member.slot];
    final chipColor = muted ? AppTheme.layerMuted : color;

    return Opacity(
      opacity: member.online ? 1 : 0.5,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
        decoration: BoxDecoration(
          color: chipColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => sequencer.toggleLayerMute(member.slot),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      muted ? Icons.volume_off : Icons.volume_up,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            KnobDial(
              value: sequencer.layerVolume[member.slot].toDouble(),
              min: 0,
              max: 127,
              color: color,
              size: 30,
              enabled: !muted,
              onChanged: (value) =>
                  sequencer.setLayerVolume(member.slot, value.round()),
            ),
          ],
        ),
      ),
    );
  }
}
