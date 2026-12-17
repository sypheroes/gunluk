import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/db.dart';
import '../data/media_store.dart';
import '../data/settings.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';

/// Bir yazı üzerindeki işlemler: menü, tepki, düzenle, kopyala, sil.
class EntryActions {
  EntryActions._();

  static void _snack(BuildContext context, String msg) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  static Future<void> showMenu(BuildContext context, Entry e) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.emoji_emotions_outlined),
                title: const Text('Tepki ver'),
                onTap: () => Navigator.pop(ctx, 'react'),
              ),
              ListTile(
                leading: Icon(e.favorite ? Icons.star : Icons.star_border),
                title: Text(
                    e.favorite ? 'Favorilerden çıkar' : 'Favorilere ekle'),
                onTap: () => Navigator.pop(ctx, 'fav'),
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Düzenle'),
                onTap: () => Navigator.pop(ctx, 'edit'),
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: const Text('Kopyala'),
                onTap: () => Navigator.pop(ctx, 'copy'),
              ),
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: AppTokens.danger),
                title: const Text('Sil',
                    style: TextStyle(color: AppTokens.danger)),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case 'react':
        await pickReaction(context, e);
        break;
      case 'fav':
        if (e.id != null) await AppDb.instance.setFavorite(e.id!, !e.favorite);
        break;
      case 'edit':
        await edit(context, e);
        break;
      case 'copy':
        if (e.text.trim().isEmpty) {
          _snack(context, 'Kopyalanacak metin yok.');
        } else {
          await Clipboard.setData(ClipboardData(text: e.text));
          _snack(context, 'Kopyalandı.');
        }
        break;
      case 'delete':
        await delete(context, e);
        break;
    }
  }

  static Future<void> pickReaction(BuildContext context, Entry e) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => _ReactionDialog(current: e.reaction),
    );
    if (picked == null || e.id == null) return;
    await AppDb.instance
        .setReaction(e.id!, picked == e.reaction ? null : picked);
  }

  static Future<void> edit(BuildContext context, Entry e) async {
    final result = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => _EditDialog(initial: e.text),
    );
    if (result == null || e.id == null) return;
    final hasMedia = e.photos.isNotEmpty || e.audio != null;
    if (result.trim().isEmpty && !hasMedia) {
      if (context.mounted) {
        _snack(context, 'Boş yazı kaydedilemez. Silmek için "Sil"i kullan.');
      }
      return;
    }
    await AppDb.instance.updateText(e.id!, result.trim());
  }

  static Future<void> delete(BuildContext context, Entry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Bu yazı silinsin mi?'),
        content: const Text(
            'Yazıya ait fotoğraflar ve sesli not da silinir. Bu işlem geri alınamaz.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil',
                style: TextStyle(color: AppTokens.danger)),
          ),
        ],
      ),
    );
    if (ok != true || e.id == null) return;
    for (final p in e.photos) {
      await MediaStore.delete(p);
    }
    await MediaStore.delete(e.audio);
    await AppDb.instance.delete(e.id!);
  }
}

class _ReactionDialog extends StatelessWidget {
  final String? current;
  const _ReactionDialog({required this.current});

  @override
  Widget build(BuildContext context) {
    final reactions = AppSettings.instance.reactions;
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text('Tepki ver', style: AppTokens.sectionStyle),
            const SizedBox(height: AppTokens.space12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: <Widget>[
                for (final r in reactions)
                  InkWell(
                    borderRadius: BorderRadius.circular(AppTokens.radiusM),
                    onTap: () => Navigator.pop(context, r),
                    child: Container(
                      padding: const EdgeInsets.all(AppTokens.space8),
                      decoration: BoxDecoration(
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusM),
                        border: Border.all(
                          color: r == current
                              ? AppTokens.accent
                              : AppTokens.border,
                        ),
                      ),
                      child: Text(r,
                          style: const TextStyle(
                              fontSize: AppTokens.sizeReactionPicker)),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditDialog extends StatefulWidget {
  final String initial;
  const _EditDialog({required this.initial});

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Düzenle'),
      content: TextField(
        controller: _c,
        autofocus: true,
        minLines: 3,
        maxLines: 10,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _c.text),
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
