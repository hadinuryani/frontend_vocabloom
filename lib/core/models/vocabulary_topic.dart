import 'package:material_ui/material_ui.dart';

/// A single built-in word entry inside a thematic vocabulary topic.
@immutable
class TopicWordEntry {
  const TopicWordEntry({
    required this.english,
    required this.indonesian,
    required this.phonetic,
    this.partOfSpeech = 'noun',
  });

  final String english;
  final String indonesian;
  final String phonetic;
  final String partOfSpeech;
}

/// Interactive topic tile displayed in the 3-column thematic vocabulary grid.
@immutable
class VocabularyTopic {
  const VocabularyTopic({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.words,
    this.partOfSpeechKey,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final List<TopicWordEntry> words;

  /// Optional backend POS filter key (`noun`, `verb`, `adjective`, `adverb`)
  /// so Grammar topics automatically display live backend vocabulary when connected.
  final String? partOfSpeechKey;
}

/// Curriculum section tier (Basic, Daily, Advanced, Grammar).
@immutable
class VocabularySection {
  const VocabularySection({
    required this.id,
    required this.heading,
    required this.description,
    required this.accent,
    required this.topics,
  });

  final String id;
  final String heading;
  final String description;
  final Color accent;
  final List<VocabularyTopic> topics;
}
