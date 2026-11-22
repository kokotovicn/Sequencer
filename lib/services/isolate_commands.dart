sealed class Command {
  const Command();
}

class PlayDrum extends Command {
  const PlayDrum(this.drum, this.volume, this.frame);

  final int drum;
  final double volume;
  final int frame;
}

class Render extends Command {
  const Render();
}

sealed class NoteCommand extends Command {
  const NoteCommand(this.channel, this.key, this.frame);

  final int channel;
  final int key;
  final int frame;
}

class NoteOn extends NoteCommand {
  const NoteOn(super.channel, super.key, super.frame, this.velocity);

  final int velocity;
}

class NoteOff extends NoteCommand {
  const NoteOff(super.channel, super.key, super.frame);
}

class AllNotesOff extends Command {
  const AllNotesOff();
}

class SelectPreset extends Command {
  const SelectPreset(this.channel, this.preset);

  final int channel;
  final int preset;
}

class SetChannelVolume extends Command {
  const SetChannelVolume(this.channel, this.volume);

  final int channel;
  final int volume;
}
