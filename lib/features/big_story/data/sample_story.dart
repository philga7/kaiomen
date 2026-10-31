/// The one Big Story sample until a catalog exists.
class SampleStory {
  const SampleStory({
    required this.id,
    required this.title,
    required this.number,
    required this.total,
    required this.partLabel,
  });

  final String id;
  final String title;
  final int number;
  final int total;
  final String partLabel;
}

const sampleStory = SampleStory(
  id: '1',
  title: 'The Arrival',
  number: 1,
  total: 1,
  partLabel: 'Part 1: The Protagonist',
);
