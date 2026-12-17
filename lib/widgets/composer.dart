import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/db.dart';
import '../data/format.dart';
import '../data/media_store.dart';
import '../data/settings.dart';
import '../models/entry.dart';
import '../services/location_service.dart';
import '../services/lock_service.dart';
import '../services/recorder_service.dart';
import '../services/speech_service.dart';
import '../theme/app_theme.dart';

/// Ekranın altındaki yazı alanı. Hızlı kısayollar için [focusInput] ve
/// [startVoiceNote] dışarıdan çağrılabilir.
class Composer extends StatefulWidget {
  const Composer({super.key});

  @override
  State<Composer> createState() => ComposerState();
}

class ComposerState extends State<Composer> {
  final TextEditingController _text = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ImagePicker _picker = ImagePicker();
  final RecorderService _recorder = RecorderService();
  final SpeechService _speech = SpeechService();

  final List<String> _photos = <String>[];
  String? _audio;
  int? _audioMs;
  String? _place;
  double? _lat;
  double? _lng;
  bool _locating = false;

  bool _listening = false;
  String _dictBase = '';

  bool _recording = false;
  String? _recName;
  final Stopwatch _recWatch = Stopwatch();
  Timer? _recTimer;

  bool _sending = false;

  bool get _hasLocation => _lat != null && _lng != null;

  bool get _canSend =>
      _text.text.trim().isNotEmpty || _photos.isNotEmpty || _audio != null;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _text.removeListener(_onTextChanged);
    _recTimer?.cancel();
    if (_listening) {
      _speech.cancel();
    }
    if (_recording) {
      final name = _recName;
      _recorder
          .stop()
          .then((_) => MediaStore.delete(name))
          .whenComplete(_recorder.dispose);
    } else {
      _recorder.dispose();
    }
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------------------------------------------------------------- dışarıdan

  void focusInput() {
    _focus.requestFocus();
  }

  Future<void> startVoiceNote() async {
    if (_recording) return;
    if (_listening) await _stopDictation();
    if (_audio != null) {
      _snack('Zaten bir sesli not eklendi. Önce onu kaldır.');
      return;
    }
    final name = MediaStore.newAudioName();
    var ok = false;
    try {
      ok = await LockController.instance
          .guard<bool>(() => _recorder.start(MediaStore.pathOf(name)));
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      _snack('Mikrofon izni verilmedi ya da kayıt başlatılamadı.');
      return;
    }
    _recName = name;
    _recWatch
      ..reset()
      ..start();
    _recTimer?.cancel();
    _recTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() {});
    });
    setState(() => _recording = true);
  }

  // ---------------------------------------------------------------- ses kaydı

  Future<void> _finishRecording({required bool cancel}) async {
    _recTimer?.cancel();
    _recWatch.stop();
    final ms = _recWatch.elapsedMilliseconds;
    var name = _recName;
    _recName = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {
      path = null;
    }
    if (!mounted) return;
    setState(() => _recording = false);

    if (name == null || path == null) {
      await MediaStore.delete(name);
      if (!cancel) _snack('Kayıt kaydedilemedi.');
      return;
    }
    if (cancel) {
      await MediaStore.delete(name);
      return;
    }
    if (ms < 500) {
      await MediaStore.delete(name);
      _snack('Kayıt çok kısa.');
      return;
    }
    if (path != MediaStore.pathOf(name)) {
      try {
        final imported = await MediaStore.importFile(path);
        name = imported;
      } catch (_) {
        _snack('Kayıt kaydedilemedi.');
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _audio = name;
      _audioMs = ms;
    });
  }

  // ------------------------------------------------------------- sesle yazma

  Future<void> _stopDictation() async {
    try {
      await _speech.stop();
    } catch (_) {}
    if (mounted) setState(() => _listening = false);
  }

  Future<void> _toggleDictation() async {
    if (_recording) {
      _snack('Önce sesli not kaydını bitir.');
      return;
    }
    if (_listening) {
      await _stopDictation();
      return;
    }
    _speech.onStatus = (String status) {
      if (!mounted) return;
      if (status == 'done' || status == 'notListening') {
        setState(() => _listening = false);
      }
    };
    _speech.onError = (String message) {
      if (!mounted) return;
      setState(() => _listening = false);
      if (message == 'error_no_match' ||
          message == 'error_speech_timeout' ||
          message == 'error_busy') {
        return;
      }
      _snack('Sesle yazma hatası: $message');
    };

    final ok = await LockController.instance.guard<bool>(_speech.init);
    if (!mounted) return;
    if (!ok) {
      _snack(
          'Sesle yazma kullanılamıyor. Mikrofon izni ve cihazdaki konuşma tanıma servisini kontrol et.');
      return;
    }

    _dictBase = _text.text;
    setState(() => _listening = true);
    try {
      await _speech.listen((String words, bool isFinal) {
        if (!mounted) return;
        final sep = (_dictBase.isEmpty ||
                _dictBase.endsWith(' ') ||
                _dictBase.endsWith('\n'))
            ? ''
            : ' ';
        final t = '$_dictBase$sep$words';
        _text.value = TextEditingValue(
          text: t,
          selection: TextSelection.collapsed(offset: t.length),
        );
        if (isFinal) setState(() => _listening = false);
      });
    } catch (_) {
      if (mounted) setState(() => _listening = false);
      _snack('Sesle yazma başlatılamadı.');
    }
  }

  // ---------------------------------------------------------------- fotoğraf

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final List<XFile> files = await LockController.instance
          .guard<List<XFile>>(() async {
        if (source == ImageSource.gallery) {
          return _picker.pickMultiImage(
            maxWidth: 2048,
            maxHeight: 2048,
            imageQuality: 85,
          );
        }
        final XFile? one = await _picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 2048,
          maxHeight: 2048,
          imageQuality: 85,
        );
        return one == null ? <XFile>[] : <XFile>[one];
      });
      if (files.isEmpty) return;
      final names = <String>[];
      for (final f in files) {
        names.add(await MediaStore.importFile(f.path));
      }
      if (!mounted) return;
      setState(() => _photos.addAll(names));
    } catch (_) {
      _snack('Fotoğraf eklenemedi. Kamera / galeri iznini kontrol et.');
    }
  }

  Future<void> _removePhoto(String name) async {
    setState(() => _photos.remove(name));
    await MediaStore.delete(name);
  }

  Future<void> _removeAudio() async {
    final a = _audio;
    setState(() {
      _audio = null;
      _audioMs = null;
    });
    await MediaStore.delete(a);
  }

  // ------------------------------------------------------------------- konum

  Future<void> _addLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final res = await LockController.instance
        .guard<LocationResult>(LocationService.fetch);
    if (!mounted) return;
    setState(() => _locating = false);
    if (!res.ok) {
      _snack(res.error ?? 'Konum alınamadı.');
      return;
    }
    setState(() {
      _place = res.place;
      _lat = res.lat;
      _lng = res.lng;
    });
  }

  void _removeLocation() {
    setState(() {
      _place = null;
      _lat = null;
      _lng = null;
    });
  }

  // --------------------------------------------------------------- gönderme

  Future<void> _send() async {
    if (_sending || !_canSend) return;
    _sending = true;
    try {
      if (_listening) await _stopDictation();
      final now = DateTime.now();
      final text = _text.text.trim();
      final entry = Entry(
        createdAt: now,
        text: text,
        photos: List<String>.of(_photos),
        audio: _audio,
        audioMs: _audioMs,
        place: _place,
        lat: _lat,
        lng: _lng,
        hash: Entry.makeHash(now, text),
      );
      await AppDb.instance.insert(entry);
      if (!mounted) return;
      _text.clear();
      setState(() {
        _photos.clear();
        _audio = null;
        _audioMs = null;
        _place = null;
        _lat = null;
        _lng = null;
      });
    } catch (_) {
      _snack('Yazı kaydedilemedi.');
    } finally {
      _sending = false;
    }
  }

  // ---------------------------------------------------------------- arayüz

  @override
  Widget build(BuildContext context) {
    final hasPending = _photos.isNotEmpty || _audio != null || _hasLocation;
    return Container(
      decoration: const BoxDecoration(
        color: AppTokens.surface,
        border: Border(top: BorderSide(color: AppTokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (hasPending) _buildPending(),
              if (_recording) _buildRecordingBar() else ...<Widget>[
                _buildTools(),
                _buildInputRow(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPending() {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: SizedBox(
        height: 64,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: <Widget>[
            for (final p in _photos)
              Padding(
                padding: const EdgeInsets.only(right: AppTokens.space8),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppTokens.radiusS),
                      child: Image.file(
                        File(MediaStore.pathOf(p)),
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        cacheWidth: 200,
                        errorBuilder:
                            (BuildContext c, Object e, StackTrace? s) =>
                                Container(
                          width: 60,
                          height: 60,
                          color: AppTokens.surfaceAlt,
                        ),
                      ),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: _removeBadge(() => _removePhoto(p)),
                    ),
                  ],
                ),
              ),
            if (_audio != null)
              _pendingChip(
                icon: Icons.graphic_eq,
                label:
                    'Sesli not · ${fmtDuration(Duration(milliseconds: _audioMs ?? 0))}',
                onRemove: _removeAudio,
              ),
            if (_hasLocation)
              _pendingChip(
                icon: Icons.place_outlined,
                label: _place ??
                    '${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}',
                onRemove: _removeLocation,
              ),
          ],
        ),
      ),
    );
  }

  Widget _removeBadge(VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: AppTokens.surfaceAlt,
          shape: BoxShape.circle,
          border: Border.fromBorderSide(BorderSide(color: AppTokens.border)),
        ),
        child: const Icon(Icons.close, size: 14, color: AppTokens.text),
      ),
    );
  }

  Widget _pendingChip({
    required IconData icon,
    required String label,
    required VoidCallback onRemove,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: AppTokens.space8),
      child: Container(
        padding: const EdgeInsets.only(left: 10, right: 4),
        decoration: BoxDecoration(
          color: AppTokens.surfaceAlt,
          borderRadius: BorderRadius.circular(AppTokens.radiusL),
          border: Border.all(color: AppTokens.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 18, color: AppTokens.accent),
            const SizedBox(width: AppTokens.space4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTokens.metaStyle),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              iconSize: 18,
              tooltip: 'Kaldır',
              icon: const Icon(Icons.close),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecordingBar() {
    final elapsed = Duration(milliseconds: _recWatch.elapsedMilliseconds);
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: 'İptal',
          icon: const Icon(Icons.delete_outline, color: AppTokens.textMuted),
          onPressed: () => _finishRecording(cancel: true),
        ),
        const Icon(Icons.fiber_manual_record,
            color: AppTokens.danger, size: 14),
        const SizedBox(width: AppTokens.space8),
        Text(fmtDuration(elapsed),
            style: AppTokens.body(AppTokens.sizeBodyDefault)),
        const SizedBox(width: AppTokens.space8),
        Expanded(
          child: Text('Kaydediliyor…', style: AppTokens.metaStyle),
        ),
        IconButton.filled(
          tooltip: 'Kaydı bitir',
          style: IconButton.styleFrom(
            backgroundColor: AppTokens.danger,
            foregroundColor: AppTokens.accentText,
          ),
          icon: const Icon(Icons.stop),
          onPressed: () => _finishRecording(cancel: false),
        ),
      ],
    );
  }

  Widget _tool({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    bool active = false,
  }) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: active ? AppTokens.danger : null,
        foregroundColor: active ? AppTokens.accentText : AppTokens.textMuted,
      ),
      onPressed: onPressed,
    );
  }

  Widget _buildTools() {
    return Row(
      children: <Widget>[
        _tool(
          icon: Icons.image_outlined,
          tooltip: 'Fotoğraf ekle',
          onPressed: _addPhoto,
        ),
        _locating
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : _tool(
                icon: Icons.place_outlined,
                tooltip: 'Konum ekle',
                onPressed: _addLocation,
              ),
        _tool(
          icon: _listening ? Icons.mic : Icons.mic_none,
          tooltip: 'Sesle yaz',
          active: _listening,
          onPressed: _toggleDictation,
        ),
        _tool(
          icon: Icons.graphic_eq,
          tooltip: 'Sesli not kaydet',
          onPressed: startVoiceNote,
        ),
        if (_listening)
          Padding(
            padding: const EdgeInsets.only(left: AppTokens.space8),
            child: Text('Dinleniyor…', style: AppTokens.metaStyle),
          ),
      ],
    );
  }

  Widget _buildInputRow() {
    final canSend = _canSend;
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (BuildContext context, Widget? _) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _text,
                focusNode: _focus,
                minLines: 1,
                maxLines: 6,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                style: AppTokens.body(AppSettings.instance.fontSize),
                decoration: InputDecoration(
                  hintText: 'Ne oluyor?',
                  filled: true,
                  fillColor: AppTokens.surfaceAlt,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusL),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            IconButton.filled(
              tooltip: 'Gönder',
              style: IconButton.styleFrom(
                backgroundColor:
                    canSend ? AppTokens.sendFill : AppTokens.surfaceAlt,
                foregroundColor:
                    canSend ? AppTokens.sendIcon : AppTokens.textMuted,
              ),
              icon: const Icon(Icons.arrow_upward),
              onPressed: canSend ? _send : null,
            ),
          ],
        );
      },
    );
  }
}
