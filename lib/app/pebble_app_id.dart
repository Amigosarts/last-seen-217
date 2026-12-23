/// Identifiers for the six original apps on Pebble OS (GAME_SPEC.md Section 3).
enum PebbleAppId {
  loop(label: 'Loop', semanticsLabel: 'Open Loop'),
  gallery(label: 'Gallery', semanticsLabel: 'Open Gallery'),
  recorder(label: 'Recorder', semanticsLabel: 'Open Recorder'),
  tunes(label: 'Tunes', semanticsLabel: 'Open Tunes'),
  notes(label: 'Notes', semanticsLabel: 'Open Notes'),
  settings(label: 'Settings', semanticsLabel: 'Open Settings');

  const PebbleAppId({
    required this.label,
    required this.semanticsLabel,
  });

  final String label;
  final String semanticsLabel;
}
