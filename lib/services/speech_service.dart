import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Sesle yazma (konuşmayı metne çevirme).
class SpeechService {
  final SpeechToText _stt = SpeechToText();
  bool _ready = false;
  String? _localeId;

  /// Oturum durumu ('listening', 'notListening', 'done').
  void Function(String status)? onStatus;

  /// Hata mesajı (ör. 'error_no_match', 'error_speech_timeout').
  void Function(String message)? onError;

  bool get isListening => _stt.isListening;

  Future<bool> init() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize(
        onStatus: (String s) => onStatus?.call(s),
        onError: (e) => onError?.call(e.errorMsg),
      );
      if (_ready) {
        await _pickLocale();
      }
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  Future<void> _pickLocale() async {
    try {
      final locales = await _stt.locales();
      LocaleName? tr;
      for (final l in locales) {
        final id = l.localeId.toLowerCase().replaceAll('-', '_');
        if (id == 'tr_tr') {
          tr = l;
          break;
        }
        if (tr == null && id.startsWith('tr')) tr = l;
      }
      if (tr != null) {
        _localeId = tr.localeId;
        return;
      }
      final sys = await _stt.systemLocale();
      _localeId = sys?.localeId;
    } catch (_) {
      _localeId = null;
    }
  }

  Future<void> listen(void Function(String words, bool isFinal) onResult) {
    return _stt.listen(
      onResult: (SpeechRecognitionResult r) =>
          onResult(r.recognizedWords, r.finalResult),
      localeId: _localeId,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
      pauseFor: const Duration(seconds: 5),
      listenFor: const Duration(minutes: 2),
    );
  }

  Future<void> stop() => _stt.stop();

  Future<void> cancel() => _stt.cancel();
}
