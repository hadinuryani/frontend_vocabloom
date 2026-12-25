import '../models/vocabulary_topic.dart';
import '../theme/vocabloom_theme.dart';
import 'thematic_topics_advanced_grammar.dart';
import 'thematic_topics_basic_daily.dart';

/// 4-tier thematic curriculum catalog inspired by modern vocabulary builders,
/// styled cohesively with Vocabloom's Blue · Emerald · White palette.
class ThematicCatalog {
  static const List<VocabularySection> sections = [
    VocabularySection(
      id: 'basic',
      heading: 'BASIC VOCABULARY',
      description: 'Kosakata dasar untuk kehidupan sehari-hari',
      accent: VocabloomColors.primaryBlue,
      topics: basicVocabularyTopics,
    ),
    VocabularySection(
      id: 'daily',
      heading: 'DAILY VOCABULARY',
      description: 'Digunakan dalam aktivitas sehari-hari',
      accent: VocabloomColors.bloomGreen,
      topics: dailyVocabularyTopics,
    ),
    VocabularySection(
      id: 'advanced',
      heading: 'ADVANCED VOCABULARY',
      description: 'Kosakata untuk situasi lebih kompleks',
      accent: VocabloomColors.skyBlue,
      topics: advancedVocabularyTopics,
    ),
    VocabularySection(
      id: 'grammar',
      heading: 'GRAMMAR VOCABULARY',
      description: 'Kosakata untuk memahami struktur bahasa',
      accent: VocabloomColors.sproutGreen,
      topics: grammarVocabularyTopics,
    ),
  ];
}
