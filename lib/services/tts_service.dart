import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _flutterTts.setLanguage('en-US');
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.4); // slower for elderly users
    await _flutterTts.awaitSpeakCompletion(true);
  }

  Future<void> speak(String text) async {
    if (!_initialized) {
      await init();
    }
    await _flutterTts.stop();
    await _flutterTts.speak(text);
  }

  Future<void> dispose() async {
    await _flutterTts.stop();
  }
}


