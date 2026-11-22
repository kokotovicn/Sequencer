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
