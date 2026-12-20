import '../../../core/constants/app_strings.dart';

/// The one Big Story sample until a catalog exists.
class SampleStory {
  const SampleStory({
    required this.id,
    required this.title,
    required this.number,
    required this.total,
    required this.partLabel,
    required this.orientation,
  });

  final String id;
  final String title;
  final int number;
  final int total;
  final String partLabel;

  /// One to three plain sentences that set up the reading, shown in the
  /// reader's NOW box (KIN-171). Every Big Story unit carries one.
  final String orientation;
}

const sampleStory = SampleStory(
  id: '1',
  title: AppStrings.sampleStoryTitle,
  number: 1,
  total: 1,
  partLabel: AppStrings.sampleStoryPart,
  orientation: AppStrings.sampleStoryOrientation,
);

/// Title for the story at route id [storyId], for the reading history.
String storyTitleFor(String storyId) => storyId == sampleStory.id
    ? sampleStory.title
    : AppStrings.ledgerStoryFallbackTitle(storyId);
