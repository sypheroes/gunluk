import 'package:flutter/material.dart';

import '../data/db.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../widgets/entry_row.dart';

/// Tek bir günün yazıları (eskiden yeniye, alt alta düz satırlar).
class DayPage extends StatefulWidget {
  final DateTime date;
  final bool isToday;

  const DayPage({super.key, required this.date, required this.isToday});

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  final ScrollController _sc = ScrollController();
  List<Entry> _entries = <Entry>[];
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
    _sc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await AppDb.instance.entriesForDay(widget.date);
    if (!mounted) return;
    final first = !_loaded;
    final grew = _loaded && list.length > _entries.length;
    setState(() {
      _entries = list;
      _loaded = true;
    });
    if (widget.isToday && (first || grew)) {
      _scrollToBottom(animate: !first);
    }
  }

  void _scrollToBottom({required bool animate}) {
    void go() {
      if (!mounted || !_sc.hasClients) return;
      final max = _sc.position.maxScrollExtent;
      if (animate) {
        _sc.animateTo(
          max,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      } else {
        _sc.jumpTo(max);
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => go());
    // Fotoğraflar yüklenince uzunluk değişebilir.
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted || !_sc.hasClients) return;
      final max = _sc.position.maxScrollExtent;
      if ((_sc.offset - max).abs() > 1 && widget.isToday) {
        _sc.jumpTo(max);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    if (_entries.isEmpty) {
      return Center(
        child: Text(
          widget.isToday
              ? 'Bugün henüz bir şey yazmadın.'
              : 'Bu güne ait yazı yok.',
          style: AppTokens.metaStyle.copyWith(fontSize: 14),
        ),
      );
    }
    return ListView.builder(
      controller: _sc,
      padding: const EdgeInsets.only(top: 4, bottom: 72),
      itemCount: _entries.length,
      itemBuilder: (BuildContext context, int i) {
        final e = _entries[i];
        return EntryRow(key: ValueKey<int?>(e.id), entry: e);
      },
    );
  }
}
