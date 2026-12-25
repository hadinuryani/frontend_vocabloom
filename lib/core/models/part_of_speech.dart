import 'package:material_ui/material_ui.dart';

import '../theme/vocabloom_theme.dart';

/// Metadata for a vocabulary part-of-speech category shared uniformly
/// across Kebun, Kelas Kata, and Kuis Pilihan Ganda.
@immutable
class PartOfSpeechMeta {
  const PartOfSpeechMeta({
    required this.key,
    required this.title,
    required this.indonesian,
    required this.accent,
  });

  final String key;
  final String title;
  final String indonesian;
  final Color accent;
}

abstract final class PartOfSpeechCatalog {
  static const List<PartOfSpeechMeta> all = [
    PartOfSpeechMeta(
      key: 'verb',
      title: 'Verb',
      indonesian: 'Kata Kerja',
      accent: VocabloomColors.primaryBlue,
    ),
    PartOfSpeechMeta(
      key: 'noun',
      title: 'Noun',
      indonesian: 'Kata Benda',
      accent: VocabloomColors.skyBlue,
    ),
    PartOfSpeechMeta(
      key: 'adjective',
      title: 'Adjective',
      indonesian: 'Kata Sifat',
      accent: VocabloomColors.sproutGreen,
    ),
    PartOfSpeechMeta(
      key: 'adverb',
      title: 'Adverb',
      indonesian: 'Kata Keterangan',
      accent: VocabloomColors.royalBlue,
    ),
    PartOfSpeechMeta(
      key: 'idiom',
      title: 'Idiom',
      indonesian: 'Ungkapan & Frasa',
      accent: VocabloomColors.bloomGreen,
    ),
  ];

  static PartOfSpeechMeta byKey(String key) {
    final normalized = key.trim().toLowerCase();
    for (final item in all) {
      if (item.key == normalized) return item;
    }
    return all.first;
  }
}
