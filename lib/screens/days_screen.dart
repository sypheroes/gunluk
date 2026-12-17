import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/format.dart';
import '../models/day_group.dart';
import '../theme/app_theme.dart';

/// Yazı yazılmış tüm günlerin listesi (yeniden eskiye) + seri satırı.
class DaysScreen extends StatefulWidget {
  final void Function(DateTime date) onOpenDate;

  const DaysScreen({super.key, required this.onOpenDate});

  @override
  State<DaysScreen> createState() => _DaysScreenState();
}

/// Liste öğesi: ay başlığı ya da gün satırı.
class _Item {
  final String? header;
  final DayGroup? group;
  const _Item.header(String h)
      : header = h,
        group = null;
  const _Item.day(DayGroup g)
      : header = null,
        group = g;
}

class _DaysScreenState extends State<DaysScreen> {
  List<_Item> _items = <_Item>[];
  Set<int> _keys = <int>{};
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
    final groups = await AppDb.instance.dayGroups();
    if (!mounted) return;
    final items = <_Item>[];
    int? lastMonth;
    for (final g in groups) {
      final mk = g.date.year * 100 + g.date.month;
      if (mk != lastMonth) {
        lastMonth = mk;
        items.add(_Item.header(fmtMonthYear(g.date)));
      }
      items.add(_Item.day(g));
    }
    setState(() {
      _items = items;
      _keys = groups.map((g) => dayKey(g.date)).toSet();
      _loaded = true;
    });
  }

  String _streakText() {
    final today = dayOnly(DateTime.now());
    final todayHas = _keys.contains(dayKey(today));
    var cursor = todayHas ? today : DateTime(today.year, today.month, today.day - 1);
    var n = 0;
    while (_keys.contains(dayKey(cursor))) {
      n++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    if (n == 0) return 'Bugün yazmaya başla';
    final base = '$n gündür üst üste yazıyorsun';
    return todayHas ? base : '$base · bugün henüz yazmadın';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Günler')),
      body: !_loaded ? const SizedBox.shrink() : _body(),
    );
  }

  Widget _body() {
    final today = dayOnly(DateTime.now());
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: AppTokens.space24),
      itemCount: _items.length + 1,
      itemBuilder: (BuildContext context, int i) {
        if (i == 0) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space16 + 4, vertical: AppTokens.space12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTokens.border)),
            ),
            child: Text(_streakText(), style: AppTokens.body(AppTokens.sizeBodyDefault)),
          );
        }
        final item = _items[i - 1];
        if (item.header != null) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(AppTokens.space16 + 4,
                AppTokens.space24, AppTokens.space16 + 4, AppTokens.space4),
            child: Text(item.header!, style: AppTokens.sectionStyle),
          );
        }
        final g = item.group!;
        final preview = g.preview;
        return InkWell(
          onTap: () => widget.onOpenDate(g.date),
          child: Padding(
            padding: AppTokens.entryRowPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        fmtDayRow(g.date, today),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTokens.body(AppTokens.sizeBodyDefault),
                      ),
                      if (preview.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppTokens.space2),
                        Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTokens.metaStyle,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('${g.count}', style: AppTokens.timeStyle),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
