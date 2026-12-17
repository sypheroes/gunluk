import 'dart:io';

import 'package:flutter/material.dart';

import '../data/format.dart';
import '../data/media_store.dart';
import '../data/settings.dart';
import '../models/entry.dart';
import '../screens/photo_gallery_screen.dart';
import '../theme/app_theme.dart';
import 'entry_actions.dart';
import 'voice_player.dart';

/// Günün sayfasındaki tek satır (balon değil, düz satır).
class EntryRow extends StatelessWidget {
  final Entry entry;
  const EntryRow({super.key, required this.entry});

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (BuildContext context, Widget? _) {
        final fontSize = AppSettings.instance.fontSize;
        final label = e.locationLabel;
        final badges = <Widget>[
          if (label != null) _chip('📍 $label'),
          if (e.reaction != null)
            _chip(e.reaction!, fontSize: AppTokens.sizeReactionBadge),
          if (e.favorite)
            const Icon(Icons.star,
                size: AppTokens.iconSizeSmall, color: AppTokens.favorite),
        ];
        return InkWell(
          onDoubleTap: () => EntryActions.pickReaction(context, e),
          onLongPress: () => EntryActions.showMenu(context, e),
          child: Padding(
            padding: AppTokens.entryRowPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: AppTokens.timeColumnWidth,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(fmtTime(e.createdAt),
                        style: AppTokens.timeStyle),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (e.text.isNotEmpty)
                        Text(e.text, style: AppTokens.body(fontSize)),
                      if (e.photos.isNotEmpty) ...<Widget>[
                        if (e.text.isNotEmpty)
                          const SizedBox(height: AppTokens.entryContentGap),
                        _PhotoStrip(photos: e.photos),
                      ],
                      if (e.audio != null) ...<Widget>[
                        const SizedBox(height: AppTokens.entryContentGap),
                        VoicePlayer(
                          fileName: e.audio!,
                          durationMs: e.audioMs,
                        ),
                      ],
                      if (badges.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppTokens.entryContentGap),
                        Wrap(
                          spacing: AppTokens.space8,
                          runSpacing: AppTokens.space4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: badges,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _chip(String text, {double fontSize = AppTokens.sizeMeta}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppTokens.surfaceAlt,
        borderRadius: BorderRadius.circular(AppTokens.radiusL),
        border: Border.all(color: AppTokens.border),
      ),
      child: Text(
        text,
        style: AppTokens.metaStyle.copyWith(fontSize: fontSize),
      ),
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  final List<String> photos;
  const _PhotoStrip({required this.photos});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppTokens.thumbSize,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: photos.length,
        separatorBuilder: (BuildContext c, int i) =>
            const SizedBox(width: AppTokens.thumbGap),
        itemBuilder: (BuildContext context, int i) {
          return GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext c) => PhotoGalleryScreen(
                    photos: photos,
                    initialIndex: i,
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusM),
              child: Image.file(
                File(MediaStore.pathOf(photos[i])),
                width: AppTokens.thumbSize,
                height: AppTokens.thumbSize,
                fit: BoxFit.cover,
                cacheWidth: 300,
                errorBuilder: (BuildContext c, Object err, StackTrace? s) =>
                    Container(
                  width: AppTokens.thumbSize,
                  height: AppTokens.thumbSize,
                  color: AppTokens.surfaceAlt,
                  child: const Icon(Icons.broken_image_outlined,
                      color: AppTokens.textMuted),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
