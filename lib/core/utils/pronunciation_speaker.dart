import 'pronunciation_speaker_stub.dart'
    if (dart.library.js_interop) 'pronunciation_speaker_web.dart'
    if (dart.library.io) 'pronunciation_speaker_io.dart'
    as impl;

/// Speaks English words or idioms aloud using Web Speech API on Flutter Web
/// and native OS TTS on Desktop platforms, safely no-oping in headless tests.
class PronunciationSpeaker {
  static bool get isSupported => impl.isSupported;

  static void speakEnglish(String text, {bool slow = false}) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;
    impl.speakEnglish(cleaned, slow: slow);
  }

  /// Speaks [text] and resolves once playback ends or is stopped.
  static Future<void> speakEnglishAndWait(String text, {bool slow = false}) {
    final cleaned = text.trim();
    if (cleaned.isEmpty) return Future<void>.value();
    return impl.speakEnglishAndWait(cleaned, slow: slow);
  }

  static void stop() => impl.stop();
}
