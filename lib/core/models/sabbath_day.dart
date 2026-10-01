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

const int sabbathDisabledStorageValue = -1;

/// 0 = Sunday … 6 = Saturday; null (disabled) -> -1.
int sabbathDayToStorage(SabbathDay? day) =>
    day?.index ?? sabbathDisabledStorageValue;

/// Out-of-range values (including -1) -> null (disabled).
SabbathDay? sabbathDayFromStorage(int value) =>
    value >= 0 && value < SabbathDay.values.length
        ? SabbathDay.values[value]
        : null;
