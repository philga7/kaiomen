import '../../../core/constants/app_strings.dart';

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
  title: AppStrings.sampleStoryTitle,
  number: 1,
  total: 1,
  partLabel: AppStrings.sampleStoryPart,
);
