import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/entry.dart';
import 'db.dart';
import 'format.dart';
import 'media_store.dart';

class RestoreResult {
  final int added;
  final int skipped;
  const RestoreResult(this.added, this.skipped);
}

class BackupService {
  BackupService._();

  /// entries.json + media dosyalarını içeren zip'i geçici klasörde oluşturur,
  /// dosya yolunu döndürür.
  static Future<String> createBackupFile() async {
    final entries = await AppDb.instance.all();
    final archive = Archive();

    final jsonText = jsonEncode(<String, Object?>{
      'version': 1,
      'exported_at': DateTime.now().millisecondsSinceEpoch,
      'entries': entries.map((e) => e.toJson()).toList(),
    });
    final jsonBytes = utf8.encode(jsonText);
    archive.addFile(ArchiveFile('entries.json', jsonBytes.length, jsonBytes));

    final added = <String>{};
    for (final e in entries) {
      final names = <String>[...e.photos];
      if (e.audio != null) names.add(e.audio!);
      for (final name in names) {
        final base = p.basename(name);
        if (!added.add(base)) continue;
        final f = File(MediaStore.pathOf(base));
        if (!await f.exists()) continue;
        final bytes = await f.readAsBytes();
        archive.addFile(ArchiveFile('media/$base', bytes.length, bytes));
      }
    }

    final data = ZipEncoder().encode(archive);
    if (data == null) {
      throw const FormatException('Zip oluşturulamadı');
    }
    final tmp = await getTemporaryDirectory();
    final out = File(
      p.join(tmp.path, 'gunluk-yedek-${fmtFileDate(DateTime.now())}.zip'),
    );
    await out.writeAsBytes(data, flush: true);
    return out.path;
  }

  /// Zip'ten yazıları ve medya dosyalarını geri yükler.
  /// (hash + created_at) aynı olanlar atlanır.
  static Future<RestoreResult> restore(String zipPath) async {
    final bytes = await File(zipPath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);

    ArchiveFile? jsonFile;
    final media = <String, ArchiveFile>{};
    for (final f in archive.files) {
      if (!f.isFile) continue;
      if (f.name == 'entries.json') {
        jsonFile = f;
      } else if (f.name.startsWith('media/')) {
        media[p.posix.basename(f.name)] = f;
      }
    }
    if (jsonFile == null) {
      throw const FormatException('entries.json bulunamadı');
    }

    final decoded = jsonDecode(utf8.decode(jsonFile.content as List<int>));
    if (decoded is! Map || decoded['entries'] is! List) {
      throw const FormatException('Geçersiz yedek');
    }
    final list = decoded['entries'] as List;

    var added = 0;
    var skipped = 0;
    for (final raw in list) {
      if (raw is! Map) continue;
      final Entry entry;
      try {
        entry = Entry.fromJson(Map<String, dynamic>.from(raw));
      } catch (_) {
        continue;
      }
      final hash = entry.hash.isEmpty
          ? Entry.makeHash(entry.createdAt, entry.text)
          : entry.hash;
      final createdMs = entry.createdAt.millisecondsSinceEpoch;
      if (await AppDb.instance.exists(hash, createdMs)) {
        skipped++;
        continue;
      }

      final names = <String>[...entry.photos];
      if (entry.audio != null) names.add(entry.audio!);
      for (final name in names) {
        final base = p.basename(name);
        final src = media[base];
        if (src == null) continue;
        if (await MediaStore.exists(base)) continue;
        await MediaStore.writeBytes(base, src.content as List<int>);
      }

      await AppDb.instance.insert(
        Entry(
          createdAt: entry.createdAt,
          text: entry.text,
          photos: entry.photos.map(p.basename).toList(),
          audio: entry.audio == null ? null : p.basename(entry.audio!),
          audioMs: entry.audioMs,
          place: entry.place,
          lat: entry.lat,
          lng: entry.lng,
          reaction: entry.reaction,
          favorite: entry.favorite,
          hash: hash,
        ),
        notify: false,
      );
      added++;
    }
    AppDb.instance.notifyChanged();
    return RestoreResult(added, skipped);
  }
}
