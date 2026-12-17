import 'package:record/record.dart';

/// Sesli not kaydı (AAC / .m4a).
class RecorderService {
  final AudioRecorder _rec = AudioRecorder();

  /// İzin yoksa ister; verilmezse false döner.
  Future<bool> start(String path) async {
    if (!await _rec.hasPermission()) return false;
    await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path);
    return true;
  }

  Future<String?> stop() => _rec.stop();

  Future<bool> isRecording() => _rec.isRecording();

  Future<void> dispose() => _rec.dispose();
}
