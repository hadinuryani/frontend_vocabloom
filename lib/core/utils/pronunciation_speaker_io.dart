import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

const MethodChannel _androidTtsChannel = MethodChannel('vocabloom/tts');

Process? _activeProcess;
Completer<void>? _activeCompleter;
int _speechToken = 0;

bool get _isFlutterTest => Platform.environment['FLUTTER_TEST'] == 'true';

bool get _isDesktop =>
    Platform.isWindows || Platform.isMacOS || Platform.isLinux;

bool get isSupported => !_isFlutterTest && (Platform.isAndroid || _isDesktop);

void speakEnglish(String text, {bool slow = false}) {
  if (!isSupported) return;

  if (Platform.isAndroid) {
    _speechToken++;
    _androidTtsChannel
        .invokeMethod<void>('speak', {
          'text': text,
          'slow': slow,
          'wait': false,
        })
        .catchError((_) {});
    return;
  }

  _startDesktopSpeech(text, slow: slow, completer: null);
}

Future<void> speakEnglishAndWait(String text, {bool slow = false}) async {
  if (!isSupported) return;

  if (Platform.isAndroid) {
    final token = ++_speechToken;
    try {
      await _androidTtsChannel
          .invokeMethod<void>('speak', {
            'text': text,
            'slow': slow,
            'wait': true,
          })
          .timeout(const Duration(seconds: 6), onTimeout: () {});
    } catch (_) {}
    if (token != _speechToken) return;
    return;
  }

  final completer = Completer<void>();
  _startDesktopSpeech(text, slow: slow, completer: completer);
  return completer.future.timeout(
    const Duration(seconds: 6),
    onTimeout: () {
      if (!completer.isCompleted) completer.complete();
    },
  );
}

void _startDesktopSpeech(
  String text, {
  required bool slow,
  Completer<void>? completer,
}) {
  if (_isFlutterTest || !_isDesktop) {
    if (completer != null && !completer.isCompleted) completer.complete();
    return;
  }
  stop();
  final token = ++_speechToken;
  _activeCompleter = completer;

  Future<Process> launch;
  if (Platform.isWindows) {
    final rate = slow ? -3 : 0;
    const script =
        'Add-Type -AssemblyName System.Speech; '
        r'$s = New-Object System.Speech.Synthesis.SpeechSynthesizer; '
        'try { '
        r'$s.SelectVoiceByHints([System.Speech.Synthesis.VoiceGender]::NotSet, '
        '[System.Speech.Synthesis.VoiceAge]::NotSet, 0, '
        '[System.Globalization.CultureInfo]::GetCultureInfo(\'en-US\')) '
        '} catch {}; '
        r'$s.Rate = [int]$env:VOCAB_SPEAK_RATE; '
        r'$s.Volume = 100; '
        r'$s.Speak($env:VOCAB_SPEAK_TEXT); '
        r'$s.Dispose()';

    launch = Process.start(
      'powershell',
      [
        '-NoProfile',
        '-NonInteractive',
        '-WindowStyle',
        'Hidden',
        '-Command',
        script,
      ],
      environment: {
        'VOCAB_SPEAK_TEXT': text,
        'VOCAB_SPEAK_RATE': rate.toString(),
      },
      runInShell: false,
    );
  } else if (Platform.isMacOS) {
    final rate = slow ? '130' : '175';
    launch = Process.start('say', ['-r', rate, text]);
  } else {
    final rate = slow ? '-35' : '0';
    launch = Process.start('spd-say', ['-r', rate, '-l', 'en', text]);
  }

  launch.then(
    (proc) {
      if (token != _speechToken) {
        try {
          proc.kill();
        } catch (_) {}
        if (completer != null && !completer.isCompleted) completer.complete();
        return;
      }
      _activeProcess = proc;
      proc.exitCode.then(
        (_) {
          if (identical(_activeProcess, proc)) {
            _activeProcess = null;
          }
          if (completer != null && !completer.isCompleted) completer.complete();
          if (identical(_activeCompleter, completer)) {
            _activeCompleter = null;
          }
        },
        onError: (_) {
          if (completer != null && !completer.isCompleted) completer.complete();
        },
      );
    },
    onError: (_) {
      if (completer != null && !completer.isCompleted) completer.complete();
    },
  );
}

void stop() {
  _speechToken++;
  if (!_isFlutterTest && Platform.isAndroid) {
    _androidTtsChannel.invokeMethod<void>('stop').catchError((_) {});
  }
  final completer = _activeCompleter;
  _activeCompleter = null;
  if (completer != null && !completer.isCompleted) {
    completer.complete();
  }
  try {
    _activeProcess?.kill();
  } catch (_) {}
  _activeProcess = null;
}
