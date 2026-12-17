/// Türkçe harflere duyarlı küçük yardımcılar.

String trLower(String s) =>
    s.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

String trUpper(String s) =>
    s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

String _capitalize(String s) {
  if (s.isEmpty) return s;
  final first = s.substring(0, 1);
  return trUpper(first) + s.substring(1);
}

/// Her karakteri tek karaktere eşleyen (uzunluğu koruyan) arama katlaması.
/// i, İ, ı, I hepsi 'i' olur.
String foldTr(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    if (ch == 'İ' || ch == 'I' || ch == 'ı') {
      b.write('i');
      continue;
    }
    final l = ch.toLowerCase();
    b.write(l.length == ch.length ? l : ch);
  }
  return b.toString();
}

/// SQL LIKE (yalnızca ASCII için büyük/küçük harf duyarsız) için
/// Türkçe büyük/küçük harf varyantları.
Set<String> searchVariants(String q) {
  final lower = trLower(q);
  return <String>{
    q,
    lower,
    trUpper(q),
    _capitalize(lower),
    q.toLowerCase(),
    q.toUpperCase(),
  };
}

String escapeLike(String s) => s
    .replaceAll(r'\', r'\\')
    .replaceAll('%', r'\%')
    .replaceAll('_', r'\_');
