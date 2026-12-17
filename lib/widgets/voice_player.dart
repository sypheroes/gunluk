import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../data/format.dart';
import '../data/media_store.dart';
import '../theme/app_theme.dart';

/// Sesli not oynatıcısı: oynat/duraklat, ilerleme çubuğu, süre.
class VoicePlayer extends StatefulWidget {
  final String fileName;
  final int? durationMs;

  const VoicePlayer({super.key, required this.fileName, this.durationMs});

  @override
  State<VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<VoicePlayer> {
  static _VoicePlayerState? _active;

  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subs =
      <StreamSubscription<dynamic>>[];
  Duration _pos = Duration.zero;
  late Duration _dur;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _dur = Duration(milliseconds: widget.durationMs ?? 0);
    _subs.add(_player.onPositionChanged.listen((Duration d) {
      if (mounted) setState(() => _pos = d);
    }));
    _subs.add(_player.onDurationChanged.listen((Duration d) {
      if (mounted && d > Duration.zero) setState(() => _dur = d);
    }));
    _subs.add(_player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _pos = Duration.zero;
        });
      }
    }));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    if (_active == this) _active = null;
    _player.dispose();
    super.dispose();
  }

  Future<void> _pauseFromOutside() async {
    await _player.pause();
    if (mounted) setState(() => _playing = false);
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
        if (mounted) setState(() => _playing = false);
        return;
      }
      final other = _active;
      if (other != null && other != this) {
        await other._pauseFromOutside();
      }
      _active = this;
      if (_pos > Duration.zero && _dur > Duration.zero && _pos < _dur) {
        await _player.resume();
      } else {
        await _player.play(DeviceFileSource(MediaStore.pathOf(widget.fileName)));
      }
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ses dosyası oynatılamadı.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _dur.inMilliseconds;
    final progress =
        total <= 0 ? 0.0 : (_pos.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
        decoration: BoxDecoration(
          color: AppTokens.surfaceAlt,
          borderRadius: BorderRadius.circular(AppTokens.radiusM),
          border: Border.all(color: AppTokens.border),
        ),
        child: Row(
          children: <Widget>[
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: _playing ? 'Duraklat' : 'Oynat',
              icon: Icon(_playing ? Icons.pause_circle : Icons.play_circle,
                  size: 32, color: AppTokens.accent),
              onPressed: _toggle,
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusS),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 4,
                  backgroundColor: AppTokens.border,
                  color: AppTokens.accent,
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            Text(
              '${fmtDuration(_pos)} / ${fmtDuration(_dur)}',
              style: AppTokens.metaStyle,
            ),
          ],
        ),
      ),
    );
  }
}
