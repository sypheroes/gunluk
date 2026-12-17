import 'package:flutter/material.dart';

import '../data/format.dart';
import '../data/settings.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import 'highlight_text.dart';

/// Arama ve favoriler listelerinde kullanılan özet satırı.
class EntryTile extends StatelessWidget {
  final Entry entry;
  final String query;
  final bool showDate;
  final VoidCallback onTap;

  const EntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.query = '',
    this.showDate = false,
  });

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final meta = showDate
        ? '${fmtShortDate(e.createdAt)} · ${fmtTime(e.createdAt)}'
        : fmtTime(e.createdAt);
    final extras = <String>[
      if (e.photos.isNotEmpty) '📷 ${e.photos.length}',
      if (e.audio != null) '🎙',
      if (e.locationLabel != null) '📍 ${e.locationLabel}',
      if (e.reaction != null) e.reaction!,
    ];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: AppTokens.entryRowPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text(meta, style: AppTokens.timeStyle),
                if (e.favorite) ...<Widget>[
                  const SizedBox(width: AppTokens.space8),
                  const Icon(Icons.star,
                      size: AppTokens.iconSizeSmall,
                      color: AppTokens.favorite),
                ],
              ],
            ),
            const SizedBox(height: AppTokens.space4),
            if (e.text.isNotEmpty)
              HighlightText(
                text: e.text,
                query: query,
                maxLines: 4,
                style: AppTokens.body(AppSettings.instance.fontSize),
              ),
            if (extras.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppTokens.space4),
              Text(
                extras.join('   '),
                style: AppTokens.metaStyle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
