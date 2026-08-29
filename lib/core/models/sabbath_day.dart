enum SabbathDay {
  sunday('Sun', 'S'),
  monday('Mon', 'M'),
  tuesday('Tue', 'T'),
  wednesday('Wed', 'W'),
  thursday('Thu', 'T'),
  friday('Fri', 'F'),
  saturday('Sat', 'S');

  const SabbathDay(this.label, this.shortLabel);

  final String label;
  final String shortLabel;
}
