import 'package:flutter/material.dart';

import '../data/db.dart';
import '../data/format.dart';
import '../services/quick_actions_service.dart';
import '../theme/app_theme.dart';
import '../widgets/composer.dart';
import 'day_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  static const int _minDaysBack = 13;

  late DateTime _today;
  late DateTime _base;
  late PageController _pc;
  late int _index;
  final GlobalKey<ComposerState> _composerKey = GlobalKey<ComposerState>();

  int get _count => daysBetween(_base, _today) + 1;

  DateTime _dateFor(int i) =>
      DateTime(_today.year, _today.month, _today.day - (_count - 1 - i));

  int _indexFor(DateTime d) =>
      (_count - 1 - daysBetween(dayOnly(d), _today))
          .clamp(0, _count - 1)
          .toInt();

  bool get _onToday => _index == _count - 1;

  @override
  void initState() {
    super.initState();
    _today = dayOnly(DateTime.now());
    _base = DateTime(_today.year, _today.month, _today.day - _minDaysBack);
    _index = _count - 1;
    _pc = PageController(initialPage: _index);

    WidgetsBinding.instance.addObserver(this);
    AppDb.instance.changes.addListener(_refreshBounds);

    _refreshBounds();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppDb.instance.changes.removeListener(_refreshBounds);
    _pc.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    final nt = dayOnly(DateTime.now());
    if (nt == _today) return;
    // Gece yarısı geçti: "bugün" kaydı.
    final focus = _onToday ? nt : _dateFor(_index);
    _applyBounds(nt, _base, focus);
  }

  Future<void> _refreshBounds() async {
    final first = await AppDb.instance.earliestDate();
    if (!mounted) return;
    final minBase =
        DateTime(_today.year, _today.month, _today.day - _minDaysBack);
    final newBase = (first != null && first.isBefore(minBase)) ? first : minBase;
    if (newBase == _base) return;
    _applyBounds(_today, newBase, _dateFor(_index));
  }

  void _applyBounds(DateTime newToday, DateTime newBase, DateTime focus) {
    setState(() {
      _today = newToday;
      _base = newBase;
      _index = _indexFor(focus);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pc.hasClients) _pc.jumpToPage(_index);
    });
  }

  // ------------------------------------------------------------ kısayollar

  /// Hızlı kısayol: bugüne git, sonra yazı alanını odakla / ses kaydı başlat.
  void runQuick(String type) {
    if (!mounted) return;
    setState(() => _index = _count - 1);
    if (_pc.hasClients) _pc.jumpToPage(_count - 1);

    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final c = _composerKey.currentState;
      if (c == null) return;
      if (type == QuickActionsService.typeVoice) {
        c.startVoiceNote();
      } else {
        c.focusInput();
      }
    });
  }

  // ------------------------------------------------------------- gezinme

  /// Verilen güne atlar (diğer sekmelerden çağrılır).
  void jumpToDate(DateTime d) {
    final idx = _indexFor(d);
    setState(() => _index = idx);
    if (_pc.hasClients) _pc.jumpToPage(idx);
  }

  void _goToday() {
    final last = _count - 1;
    if (!_pc.hasClients) return;
    if ((last - _index).abs() <= 3) {
      _pc.animateToPage(
        last,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      _pc.jumpToPage(last);
      setState(() => _index = last);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateFor(_index),
      firstDate: _base,
      lastDate: _today,
      helpText: 'Gün seç',
      cancelText: 'Vazgeç',
      confirmText: 'Git',
    );
    if (picked != null && mounted) jumpToDate(picked);
  }

  // ---------------------------------------------------------------- arayüz

  @override
  Widget build(BuildContext context) {
    final date = _dateFor(_index);
    final isToday = _onToday;
    final label = dayLabel(date, _today);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(fmtFullDate(date)),
            ),
            if (label != null)
              Text(
                label,
                style: const TextStyle(
                  fontSize: AppTokens.sizeSubtitle,
                  fontWeight: FontWeight.w500,
                  color: AppTokens.accent,
                ),
              ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Tarihe git',
            icon: const Icon(Icons.calendar_month_outlined),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              children: <Widget>[
                PageView.builder(
                  controller: _pc,
                  itemCount: _count,
                  onPageChanged: (int i) {
                    setState(() => _index = i);
                    if (i != _count - 1) {
                      FocusManager.instance.primaryFocus?.unfocus();
                    }
                  },
                  itemBuilder: (BuildContext context, int i) {
                    final d = _dateFor(i);
                    return DayPage(
                      key: ValueKey<int>(dayKey(d)),
                      date: d,
                      isToday: i == _count - 1,
                    );
                  },
                ),
                if (!isToday)
                  Positioned(
                    right: AppTokens.space12,
                    bottom: AppTokens.space12,
                    child: ActionChip(
                      avatar: const Icon(Icons.today, size: 18),
                      label: const Text('Bugüne dön'),
                      onPressed: _goToday,
                    ),
                  ),
              ],
            ),
          ),
          Offstage(
            offstage: !isToday,
            child: Composer(key: _composerKey),
          ),
          if (!isToday) const _PastHint(),
        ],
      ),
    );
  }
}

class _PastHint extends StatelessWidget {
  const _PastHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppTokens.surface,
        border: Border(top: BorderSide(color: AppTokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16, vertical: AppTokens.space12),
          child: Text(
            'Geçmiş günlere sadece bakabilirsin; düzenlemek için yazıya basılı tut',
            textAlign: TextAlign.center,
            style: AppTokens.metaStyle,
          ),
        ),
      ),
    );
  }
}
