import 'package:flutter_test/flutter_test.dart';

import 'package:gunluk/models/entry.dart';

void main() {
  test('hash 7 haneli olur', () {
    final h = Entry.makeHash(DateTime(2026, 12, 17, 21, 52), 'merhaba');
    expect(h.length, 7);
  });
}
