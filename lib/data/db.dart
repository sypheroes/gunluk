import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/day_group.dart';
import '../models/entry.dart';
import 'format.dart';
import 'tr_text.dart';

/// SQLite veritabanı. [changes] her değişiklikte artar; açık sayfalar
/// bunu dinleyip yeniden yükler.
class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  final ValueNotifier<int> changes = ValueNotifier<int>(0);
  Database? _db;

  Database get db => _db!;

  Future<void> open() async {
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'gunluk.db'),
      version: 1,
      onCreate: (Database d, int version) async {
        await d.execute('''
CREATE TABLE entries(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  created_at INTEGER NOT NULL,
  text TEXT,
  photos TEXT,
  audio TEXT,
  audio_ms INTEGER,
  place TEXT,
  lat REAL,
  lng REAL,
  reaction TEXT,
  favorite INTEGER NOT NULL DEFAULT 0,
  hash TEXT
)''');
        await d.execute(
            'CREATE INDEX idx_entries_created_at ON entries(created_at)');
      },
    );
  }

  void notifyChanged() {
    changes.value++;
  }

  List<Entry> _fromRows(List<Map<String, Object?>> rows) =>
      rows.map(Entry.fromMap).toList();

  Future<int> insert(Entry e, {bool notify = true}) async {
    final id = await db.insert('entries', e.toMap());
    if (notify) notifyChanged();
    return id;
  }

  Future<void> updateText(int id, String text) async {
    await db.update('entries', <String, Object?>{'text': text},
        where: 'id = ?', whereArgs: <Object?>[id]);
    notifyChanged();
  }

  Future<void> setReaction(int id, String? reaction) async {
    await db.update('entries', <String, Object?>{'reaction': reaction},
        where: 'id = ?', whereArgs: <Object?>[id]);
    notifyChanged();
  }

  Future<void> setFavorite(int id, bool fav) async {
    await db.update('entries', <String, Object?>{'favorite': fav ? 1 : 0},
        where: 'id = ?', whereArgs: <Object?>[id]);
    notifyChanged();
  }

  Future<void> delete(int id) async {
    await db.delete('entries', where: 'id = ?', whereArgs: <Object?>[id]);
    notifyChanged();
  }

  Future<List<Entry>> entriesForDay(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final rows = await db.query(
      'entries',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: <Object?>[
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'created_at ASC, id ASC',
    );
    return _fromRows(rows);
  }

  Future<List<Entry>> favorites() async {
    final rows = await db.query(
      'entries',
      where: 'favorite = 1',
      orderBy: 'created_at DESC, id DESC',
    );
    return _fromRows(rows);
  }

  Future<List<Entry>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return <Entry>[];
    final variants = searchVariants(q).toList();
    final where = List<String>.filled(
      variants.length,
      "text LIKE ? ESCAPE '\\'",
    ).join(' OR ');
    final args = variants.map((v) => '%${escapeLike(v)}%').toList();
    final rows = await db.query(
      'entries',
      where: where,
      whereArgs: args,
      orderBy: 'created_at DESC, id DESC',
      limit: 300,
    );
    return _fromRows(rows);
  }

  Future<List<Entry>> all() async {
    final rows = await db.query('entries', orderBy: 'created_at ASC, id ASC');
    return _fromRows(rows);
  }

  Future<bool> exists(String hash, int createdAt) async {
    final rows = await db.query(
      'entries',
      columns: <String>['id'],
      where: 'hash = ? AND created_at = ?',
      whereArgs: <Object?>[hash, createdAt],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// En eski yazının günü (yoksa null).
  Future<DateTime?> earliestDate() async {
    final rows = await db.rawQuery('SELECT MIN(created_at) AS m FROM entries');
    final v = Sqflite.firstIntValue(rows);
    if (v == null) return null;
    return dayOnly(DateTime.fromMillisecondsSinceEpoch(v));
  }

  /// İstatistikler için (created_at, reaction) satırları.
  Future<List<Map<String, Object?>>> statRows() {
    return db.rawQuery(
        'SELECT created_at, reaction FROM entries ORDER BY created_at ASC');
  }

  /// Yazısı olan günler, yeniden eskiye. Tek sorgu, Dart'ta günlere gruplanır.
  Future<List<DayGroup>> dayGroups() async {
    final rows = await db.rawQuery(
        'SELECT created_at, substr(text, 1, 160) AS t, photos, audio '
        'FROM entries ORDER BY created_at ASC, id ASC');
    final map = <int, DayGroup>{};
    for (final r in rows) {
      final dt = DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int);
      final day = dayOnly(dt);
      final k = dayKey(day);
      final existing = map[k];
      if (existing != null) {
        existing.count++;
        continue;
      }
      final photos = (r['photos'] as String?) ?? '';
      map[k] = DayGroup(
        date: day,
        count: 1,
        firstText: ((r['t'] as String?) ?? '').trim(),
        firstHasPhoto: photos.isNotEmpty && photos != '[]',
        firstHasAudio: ((r['audio'] as String?) ?? '').isNotEmpty,
      );
    }
    final list = map.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }
}
