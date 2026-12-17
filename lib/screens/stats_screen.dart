import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/format.dart';
import '../theme/app_theme.dart';

class _Stats {
  int total = 0;
  int daysWritten = 0;
  int currentStreak = 0;
  int longestStreak = 0;
  int thisMonth = 0;
  List<int> byHour = List<int>.filled(24, 0);
  String? topReaction;
  int topReactionCount = 0;
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  _Stats? _s;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.statRows();
    final s = _Stats();
    final now = DateTime.now();
    final today = dayOnly(now);
    final days = <DateTime>{};
    final reactions = <String, int>{};

    for (final r in rows) {
      final dt = DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int);
      s.total++;
      days.add(dayOnly(dt));
      s.byHour[dt.hour]++;
      if (dt.year == now.year && dt.month == now.month) s.thisMonth++;
      final re = r['reaction'] as String?;
      if (re != null && re.isNotEmpty) {
        reactions[re] = (reactions[re] ?? 0) + 1;
      }
    }

    s.daysWritten = days.length;
    final sorted = days.toList()..sort();

    // En uzun seri.
    var run = 0;
    DateTime? prev;
    for (final d in sorted) {
      if (prev != null && daysBetween(prev, d) == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > s.longestStreak) s.longestStreak = run;
      prev = d;
    }

    // Güncel seri: bugün ya da dünden geriye doğru.
    if (sorted.isNotEmpty) {
      final last = sorted.last;
      final gap = daysBetween(last, today);
      if (gap == 0 || gap == 1) {
        var cur = 1;
        for (var i = sorted.length - 1; i > 0; i--) {
          if (daysBetween(sorted[i - 1], sorted[i]) == 1) {
            cur++;
          } else {
            break;
          }
        }
        s.currentStreak = cur;
      }
    }

    reactions.forEach((String k, int v) {
      if (v > s.topReactionCount) {
        s.topReaction = k;
        s.topReactionCount = v;
      }
    });

    if (!mounted) return;
    setState(() => _s = s);
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
      appBar: AppBar(title: const Text('İstatistikler')),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppTokens.space16),
              children: <Widget>[
                _row('Toplam yazı', '${s.total}'),
                _row('Yazılan gün', '${s.daysWritten}'),
                _row('Güncel seri', '${s.currentStreak} gün'),
                _row('En uzun seri', '${s.longestStreak} gün'),
                _row('Bu ay', '${s.thisMonth} yazı'),
                _row(
                  'En çok kullanılan tepki',
                  s.topReaction == null
                      ? '—'
                      : '${s.topReaction}  ×${s.topReactionCount}',
                ),
                const SizedBox(height: AppTokens.space24),
                Text('Saate göre yazılar', style: AppTokens.sectionStyle),
                const SizedBox(height: AppTokens.space12),
                _Histogram(values: s.byHour),
              ],
            ),
    );
  }

  Widget _row(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTokens.border)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(label,
                style: const TextStyle(color: AppTokens.textMuted)),
          ),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: AppTokens.text)),
        ],
      ),
    );
  }
}

class _Histogram extends StatelessWidget {
  final List<int> values;
  const _Histogram({required this.values});

  @override
  Widget build(BuildContext context) {
    var maxV = 0;
    for (final v in values) {
      if (v > maxV) maxV = v;
    }
    return Column(
      children: <Widget>[
        SizedBox(
          height: AppTokens.histogramHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              for (var h = 0; h < 24; h++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: maxV == 0
                            ? 2.0
                            : 2 +
                                (AppTokens.histogramHeight - 2) *
                                    values[h] /
                                    maxV,
                        decoration: BoxDecoration(
                          color: values[h] == 0
                              ? AppTokens.border
                              : AppTokens.accent,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusS / 2),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space4),
        Row(
          children: <Widget>[
            for (var h = 0; h < 24; h++)
              Expanded(
                child: Text(
                  h % 6 == 0 ? '$h' : '',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: AppTokens.timeStyle.copyWith(fontSize: 10),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
