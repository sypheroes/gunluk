import 'package:flutter/material.dart';

import '../data/tr_text.dart';
import '../theme/app_theme.dart';

/// [query] ile eşleşen kısımları vurgulayan metin (Türkçe i/ı duyarsız).
class HighlightText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle? style;
  final int? maxLines;

  const HighlightText({
    super.key,
    required this.text,
    required this.query,
    this.style,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    final q = query.trim();
    var shown = text;
    if (q.isEmpty) {
      return Text(shown,
          style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    }
    final foldedQ = foldTr(q);

    // Eşleşme uzun metnin sonundaysa görünür kılmak için kırp.
    var folded = foldTr(shown);
    if (folded.length != shown.length) {
      return Text(shown,
          style: style, maxLines: maxLines, overflow: TextOverflow.ellipsis);
    }
    final first = folded.indexOf(foldedQ);
    if (first > 80) {
      shown = '…${shown.substring(first - 60)}';
      folded = foldTr(shown);
    }

    final spans = <TextSpan>[];
    var start = 0;
    while (true) {
      final i = folded.indexOf(foldedQ, start);
      if (i < 0) {
        if (start < shown.length) {
          spans.add(TextSpan(text: shown.substring(start)));
        }
        break;
      }
      if (i > start) spans.add(TextSpan(text: shown.substring(start, i)));
      spans.add(TextSpan(
        text: shown.substring(i, i + foldedQ.length),
        style: const TextStyle(
          backgroundColor: AppTokens.accent,
          color: AppTokens.accentText,
        ),
      ));
      start = i + foldedQ.length;
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
