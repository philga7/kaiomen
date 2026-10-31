enum SabbathDay {
  sunday('Sun', 'S', 'Sunday'),
  monday('Mon', 'M', 'Monday'),
  tuesday('Tue', 'T', 'Tuesday'),
  wednesday('Wed', 'W', 'Wednesday'),
  thursday('Thu', 'T', 'Thursday'),
  friday('Fri', 'F', 'Friday'),
  saturday('Sat', 'S', 'Saturday');

  const SabbathDay(this.label, this.shortLabel, this.fullName);

  final String label;
  final String shortLabel;
  final String fullName;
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
