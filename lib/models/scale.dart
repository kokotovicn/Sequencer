const scaleNames = [
  'Pentatonic',
  'Major',
  'Aeolian',
  'Dorian',
  'Phrygian',
  'Harmonic minor',
];

const pentatonicScale = [0, 2, 4, 7, 9];
const majorScale = [0, 2, 4, 5, 7, 9, 11];
const aeolianScale = [0, 2, 3, 5, 7, 8, 10];
const dorianScale = [0, 2, 3, 5, 7, 9, 10];
const phrygianScale = [0, 1, 3, 5, 7, 8, 10];
const harmonicMinorScale = [0, 2, 3, 5, 7, 8, 11];

const Map<int, List<int>> scaleMap = {
  0: pentatonicScale,
  1: majorScale,
  2: aeolianScale,
  3: dorianScale,
  4: phrygianScale,
  5: harmonicMinorScale,
};

bool inScale(int scale, int key) {
  return scaleMap[scale]?.contains(key % 12) ?? false;
}
