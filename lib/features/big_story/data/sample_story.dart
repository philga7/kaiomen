import '../../../core/constants/app_strings.dart';

/// Home's stand-in for story 1 until it reads the catalog (KIN-199). The
/// story screens read the story files.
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
  title: AppStrings.sampleStoryTitle,
  number: 1,
  total: 1,
  partLabel: AppStrings.sampleStoryPart,
);

/// Story 1's reading minutes, shown on Home's TODAY panel (KIN-173).
const int sampleStoryMinutes = 5;
