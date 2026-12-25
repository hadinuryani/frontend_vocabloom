import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool get isSupported => true;

// Keep active utterance alive in module state so Chromium does not GC it mid-speech.
web.SpeechSynthesisUtterance? _activeUtterance;
Timer? _pendingSpeakTimer;
Completer<void>? _activeCompleter;

void _finishPendingCompleter() {
  final completer = _activeCompleter;
  _activeCompleter = null;
  if (completer != null && !completer.isCompleted) {
    completer.complete();
  }
}

web.SpeechSynthesisVoice? _pickEnglishVoice(web.SpeechSynthesis synth) {
  final voices = synth.getVoices().toDart;
  if (voices.isEmpty) return null;

  web.SpeechSynthesisVoice? fallbackEn;
  for (final v in voices) {
    final lang = v.lang.toLowerCase();
    final name = v.name.toLowerCase();
    if (lang.startsWith('en-us') || lang == 'en_us') {
      if (name.contains('natural') ||
          name.contains('google') ||
          name.contains('aria') ||
          name.contains('jenny') ||
          name.contains('david') ||
          name.contains('zira')) {
        return v;
      }
      fallbackEn ??= v;
    } else if (lang.startsWith('en') && fallbackEn == null) {
      fallbackEn = v;
    }
  }
  return fallbackEn;
}

void _enqueue(
  web.SpeechSynthesis synth,
  String text, {
  required bool slow,
  Completer<void>? completer,
}) {
  try {
    if (synth.paused) {
      synth.resume();
    }

    final utterance = web.SpeechSynthesisUtterance(text)
      ..lang = 'en-US'
      ..volume = 1.0
      ..rate = slow ? 0.72 : 0.94
      ..pitch = 1.0;

    final voice = _pickEnglishVoice(synth);
    if (voice != null) {
      utterance.voice = voice;
      if (voice.lang.isNotEmpty) {
        utterance.lang = voice.lang;
      }
    }

    void handleDone(web.Event _) {
      if (identical(_activeUtterance, utterance)) {
        _activeUtterance = null;
      }
      if (identical(_activeCompleter, completer) || completer != null) {
        if (!completer!.isCompleted) {
          completer.complete();
        }
        if (identical(_activeCompleter, completer)) {
          _activeCompleter = null;
        }
      }
    }

    utterance.onend = handleDone.toJS;
    utterance.onerror = handleDone.toJS;
    _activeUtterance = utterance;

    synth.speak(utterance);
  } catch (_) {
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }
}

void speakEnglish(String text, {bool slow = false}) {
  _startSpeech(text, slow: slow, completer: null);
}

Future<void> speakEnglishAndWait(String text, {bool slow = false}) {
  final completer = Completer<void>();
  _startSpeech(text, slow: slow, completer: completer);
  return completer.future.timeout(
    const Duration(seconds: 5),
    onTimeout: _finishPendingCompleter,
  );
}

void _startSpeech(
  String text, {
  required bool slow,
  Completer<void>? completer,
}) {
  try {
    _pendingSpeakTimer?.cancel();
    _pendingSpeakTimer = null;
    _finishPendingCompleter();
    _activeCompleter = completer;

    final synth = web.window.speechSynthesis;
    if (synth.speaking || synth.pending) {
      // Chromium silently drops utterances if speak() runs immediately after cancel().
      synth.cancel();
      _pendingSpeakTimer = Timer(const Duration(milliseconds: 55), () {
        _pendingSpeakTimer = null;
        _enqueue(synth, text, slow: slow, completer: completer);
      });
      return;
    }

    _enqueue(synth, text, slow: slow, completer: completer);
  } catch (_) {
    _finishPendingCompleter();
  }
}

void stop() {
  try {
    _pendingSpeakTimer?.cancel();
    _pendingSpeakTimer = null;
    _activeUtterance = null;
    _finishPendingCompleter();
    web.window.speechSynthesis.cancel();
  } catch (_) {}
}
