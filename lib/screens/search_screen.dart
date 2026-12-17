import 'dart:async';

import 'package:flutter/material.dart';

import '../data/db.dart';
import '../models/entry.dart';
import '../theme/app_theme.dart';
import '../widgets/entry_tile.dart';

class SearchScreen extends StatefulWidget {
  final void Function(DateTime date) onOpenDate;

  const SearchScreen({super.key, required this.onOpenDate});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _c = TextEditingController();
  Timer? _debounce;
  List<Entry> _results = <Entry>[];
  String _query = '';
  bool _searched = false;

  @override
  void initState() {
    super.initState();
    AppDb.instance.changes.addListener(_onDbChanged);
  }

  void _onDbChanged() {
    if (_searched) _run(_c.text);
  }

  @override
  void dispose() {
    AppDb.instance.changes.removeListener(_onDbChanged);
    _debounce?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () => _run(v));
  }

  Future<void> _run(String v) async {
    final q = v.trim();
    if (q.isEmpty) {
      if (!mounted) return;
      setState(() {
        _results = <Entry>[];
        _query = '';
        _searched = false;
      });
      return;
    }
    final list = await AppDb.instance.search(q);
    if (!mounted) return;
    setState(() {
      _results = list;
      _query = q;
      _searched = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: TextField(
          controller: _c,
          autofocus: false,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
          onSubmitted: _run,
          decoration: const InputDecoration(
            hintText: 'Günlükte ara…',
            border: InputBorder.none,
          ),
        ),
        actions: <Widget>[
          if (_c.text.isNotEmpty)
            IconButton(
              tooltip: 'Temizle',
              icon: const Icon(Icons.close),
              onPressed: () {
                _c.clear();
                _run('');
              },
            ),
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (!_searched) {
      return Center(
        child: Text('Aramak istediğin kelimeyi yaz.',
            style: AppTokens.metaStyle.copyWith(fontSize: 14)),
      );
    }
    if (_results.isEmpty) {
      return Center(
        child: Text('Sonuç bulunamadı.',
            style: AppTokens.metaStyle.copyWith(fontSize: 14)),
      );
    }
    return ListView.separated(
      itemCount: _results.length,
      separatorBuilder: (BuildContext c, int i) => const Divider(),
      itemBuilder: (BuildContext context, int i) {
        final e = _results[i];
        return EntryTile(
          entry: e,
          query: _query,
          showDate: true,
          onTap: () => widget.onOpenDate(e.createdAt),
        );
      },
    );
  }
}
