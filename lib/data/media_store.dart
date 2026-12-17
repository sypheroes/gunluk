import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Fotoğraf ve ses dosyalarını uygulamanın kendi klasöründe tutar.
/// Veritabanında yalnızca dosya adları saklanır.
class MediaStore {
  MediaStore._();

  static Directory? _dir;

  static Future<void> init() async {
    final docs = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(docs.path, 'media'));
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d;
  }

  static String pathOf(String name) => p.join(_dir!.path, p.basename(name));

  static String _uniqueName(String ext) {
    final r = Random().nextInt(1 << 24).toRadixString(16);
    return '${DateTime.now().microsecondsSinceEpoch}_$r$ext';
  }

  static String newAudioName() => _uniqueName('.m4a');

  /// Dışarıdaki bir dosyayı media klasörüne kopyalar, dosya adını döndürür.
  static Future<String> importFile(String srcPath) async {
    var ext = p.extension(srcPath).toLowerCase();
    if (ext.isEmpty) ext = '.jpg';
    final name = _uniqueName(ext);
    await File(srcPath).copy(pathOf(name));
    return name;
  }

  static Future<void> writeBytes(String name, List<int> bytes) async {
    await File(pathOf(name)).writeAsBytes(bytes, flush: true);
  }

  static Future<bool> exists(String name) => File(pathOf(name)).exists();

  static Future<void> delete(String? name) async {
    if (name == null || name.isEmpty) return;
    try {
      final f = File(pathOf(name));
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
