import 'dart:convert';
import 'dart:math';

/// Günlükteki tek bir yazı.
class Entry {
  final int? id;
  final DateTime createdAt;
  final String text;

  /// Fotoğrafların dosya adları (media klasörüne göre).
  final List<String> photos;

  /// Sesli not dosya adı.
  final String? audio;
  final int? audioMs;

  final String? place;
  final double? lat;
  final double? lng;

  /// Tepki emojisi.
  final String? reaction;
  final bool favorite;

  /// Yedek geri yüklemede tekrarları ayıklamak için kimlik.
  final String hash;

  const Entry({
    this.id,
    required this.createdAt,
    required this.text,
    this.photos = const <String>[],
    this.audio,
    this.audioMs,
    this.place,
    this.lat,
    this.lng,
    this.reaction,
    this.favorite = false,
    required this.hash,
  });

  bool get hasLocation => lat != null && lng != null;

  /// Konum çipinde gösterilecek metin.
  String? get locationLabel {
    final p = place;
    if (p != null && p.trim().isNotEmpty) return p.trim();
    if (hasLocation) {
      return '${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}';
    }
    return null;
  }

  Entry copyWith({String? text, bool? favorite}) {
    return Entry(
      id: id,
      createdAt: createdAt,
      text: text ?? this.text,
      photos: photos,
      audio: audio,
      audioMs: audioMs,
      place: place,
      lat: lat,
      lng: lng,
      reaction: reaction,
      favorite: favorite ?? this.favorite,
      hash: hash,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'created_at': createdAt.millisecondsSinceEpoch,
        'text': text,
        'photos': jsonEncode(photos),
        'audio': audio,
        'audio_ms': audioMs,
        'place': place,
        'lat': lat,
        'lng': lng,
        'reaction': reaction,
        'favorite': favorite ? 1 : 0,
        'hash': hash,
      };

  static Entry fromMap(Map<String, Object?> m) {
    return Entry(
      id: m['id'] as int?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
      text: (m['text'] as String?) ?? '',
      photos: _decodePhotos(m['photos']),
      audio: m['audio'] as String?,
      audioMs: (m['audio_ms'] as num?)?.toInt(),
      place: m['place'] as String?,
      lat: (m['lat'] as num?)?.toDouble(),
      lng: (m['lng'] as num?)?.toDouble(),
      reaction: m['reaction'] as String?,
      favorite: ((m['favorite'] as num?) ?? 0) != 0,
      hash: (m['hash'] as String?) ?? '',
    );
  }

  /// Yedek dosyasındaki (entries.json) biçim.
  Map<String, Object?> toJson() => <String, Object?>{
        'created_at': createdAt.millisecondsSinceEpoch,
        'text': text,
        'photos': photos,
        'audio': audio,
        'audio_ms': audioMs,
        'place': place,
        'lat': lat,
        'lng': lng,
        'reaction': reaction,
        'favorite': favorite,
        'hash': hash,
      };

  static Entry fromJson(Map<String, dynamic> j) {
    final rawPhotos = j['photos'];
    return Entry(
      createdAt:
          DateTime.fromMillisecondsSinceEpoch((j['created_at'] as num).toInt()),
      text: (j['text'] as String?) ?? '',
      photos: rawPhotos is List
          ? rawPhotos.map((e) => e.toString()).toList()
          : <String>[],
      audio: j['audio'] as String?,
      audioMs: (j['audio_ms'] as num?)?.toInt(),
      place: j['place'] as String?,
      lat: (j['lat'] as num?)?.toDouble(),
      lng: (j['lng'] as num?)?.toDouble(),
      reaction: j['reaction'] as String?,
      favorite: j['favorite'] == true || j['favorite'] == 1,
      hash: (j['hash'] as String?) ?? '',
    );
  }

  static List<String> _decodePhotos(Object? raw) {
    if (raw is! String || raw.isEmpty) return <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
    } catch (_) {}
    return <String>[];
  }

  /// Zaman + metin + rastgele tuzdan 8 haneli hex kimlik üretir.
  static String makeHash(DateTime time, String text) {
    final rnd = Random();
    var h = 0x811c9dc5;
    final bytes = utf8.encode(
        '${time.microsecondsSinceEpoch}|${rnd.nextInt(1 << 30)}|$text');
    for (final b in bytes) {
      h ^= b;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    final extra = rnd.nextInt(1 << 16);
    return h.toRadixString(16).padLeft(8, '0') +
        extra.toRadixString(16).padLeft(4, '0');
  }
}
