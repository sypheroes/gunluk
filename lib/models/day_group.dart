/// "Günler" ekranındaki bir günün özeti.
class DayGroup {
  final DateTime date;
  int count;
  final String firstText;
  final bool firstHasPhoto;
  final bool firstHasAudio;

  DayGroup({
    required this.date,
    required this.count,
    required this.firstText,
    required this.firstHasPhoto,
    required this.firstHasAudio,
  });

  /// Satırda gösterilecek tek satırlık özet.
  String get preview {
    if (firstText.isNotEmpty) return firstText.replaceAll(RegExp(r'\s+'), ' ');
    if (firstHasPhoto) return '📷 Fotoğraf';
    if (firstHasAudio) return '🎙 Sesli not';
    return '';
  }
}
