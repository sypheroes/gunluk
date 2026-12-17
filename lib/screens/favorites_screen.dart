import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/format.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../widgets/entry_tile.dart';

class FavoritesScreen extends StatefulWidget {
  final void Function(DateTime date) onOpenDate;

  const FavoritesScreen({super.key, required this.onOpenDate});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<Entry> _items = <Entry>[];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    AppDb.instance.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    AppDb.instance.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final list = await AppDb.instance.favorites();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Favoriler'),
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (!_loaded) return const SizedBox.shrink();
    if (_items.isEmpty) {
      return Center(
        child: Text(
          'Henüz favori yok.\nBir yazıya basılı tutup "Favorilere ekle"yi seç.',
          textAlign: TextAlign.center,
          style: AppTokens.metaStyle.copyWith(fontSize: 14),
        ),
      );
    }
    final children = <Widget>[];
    int? lastKey;
    for (final e in _items) {
      final k = dayKey(e.createdAt);
      if (k != lastKey) {
        lastKey = k;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(
              AppTokens.space16, AppTokens.space16, AppTokens.space16, 4),
          child: Text(fmtFullDate(e.createdAt), style: AppTokens.sectionStyle),
        ));
      }
      children.add(EntryTile(
        entry: e,
        onTap: () => widget.onOpenDate(e.createdAt),
      ));
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      children: children,
    );
  }
}
