import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/backup.dart';
import '../data/settings.dart';
import '../services/lock_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import 'stats_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;
  String _busyLabel = '';

  AppSettings get _s => AppSettings.instance;

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ------------------------------------------------------------------ kilit

  Future<void> _toggleLock(bool value) async {
    if (value) {
      if (!await LockController.instance.isSupported()) {
        _snack('Cihazında ekran kilidi / parmak izi ayarlı değil. '
            'Önce telefonun ayarlarından bir kilit belirle.');
        return;
      }
      await _s.setLockEnabled(true);
    } else {
      final ok = await LockController.instance
          .confirm('Uygulama kilidini kapatmak için kimliğini doğrula');
      if (!ok) return;
      await _s.setLockEnabled(false);
    }
  }

  // ---------------------------------------------------------- hatırlatıcı

  Future<void> _toggleReminder(bool value) async {
    if (value) {
      final granted = await LockController.instance
          .guard<bool>(NotificationService.instance.requestPermission);
      if (!granted) {
        _snack('Bildirim izni verilmedi. Telefon ayarlarından izin verebilirsin.');
        return;
      }
      await _s.setReminderEnabled(true);
    } else {
      await _s.setReminderEnabled(false);
    }
    await NotificationService.instance.syncWithSettings();
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          TimeOfDay(hour: _s.reminderHour, minute: _s.reminderMinute),
      helpText: 'Hatırlatma saati',
      cancelText: 'Vazgeç',
      confirmText: 'Tamam',
      builder: (BuildContext ctx, Widget? child) {
        return MediaQuery(
          data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) return;
    await _s.setReminderTime(picked.hour, picked.minute);
    await NotificationService.instance.syncWithSettings();
  }

  // ------------------------------------------------------------------ yedek

  Future<void> _backup() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyLabel = 'Yedek hazırlanıyor…';
    });
    try {
      final path = await BackupService.createBackupFile();
      if (!mounted) return;
      setState(() => _busy = false);
      await LockController.instance.guard<void>(() async {
        await Share.shareXFiles(
          <XFile>[XFile(path, mimeType: 'application/zip')],
          subject: 'Günlük yedeği',
        );
      });
    } catch (_) {
      _snack('Yedek oluşturulamadı.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    try {
      final result = await LockController.instance.guard<FilePickerResult?>(
        () => FilePicker.platform.pickFiles(type: FileType.any),
      );
      if (result == null || result.files.isEmpty) return;
      final path = result.files.single.path;
      if (path == null) {
        _snack('Dosya okunamadı.');
        return;
      }
      if (!path.toLowerCase().endsWith('.zip')) {
        _snack('Lütfen bir .zip yedek dosyası seç.');
        return;
      }
      if (!mounted) return;
      setState(() {
        _busy = true;
        _busyLabel = 'Yedek geri yükleniyor…';
      });
      final r = await BackupService.restore(path);
      _snack(r.skipped > 0
          ? '${r.added} yazı geri yüklendi, ${r.skipped} tekrar eden atlandı.'
          : '${r.added} yazı geri yüklendi.');
      // Seçici önbelleğindeki kopyayı temizle (en iyi çaba).
      if (path.contains('cache')) {
        try {
          await File(path).delete();
        } catch (_) {}
      }
    } catch (_) {
      _snack('Yedek dosyası okunamadı ya da geçersiz.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------------------------------------------------------------- tepkiler

  Future<void> _editReaction(int slot) async {
    final value = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) =>
          _EmojiDialog(initial: _s.reactions[slot]),
    );
    if (value == null) return;
    await _s.setReaction(slot, value);
  }

  // ------------------------------------------------------------------ arayüz

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Ayarlar'),
      ),
      body: ListenableBuilder(
        listenable: _s,
        builder: (BuildContext context, Widget? _) {
          final time = TimeOfDay(hour: _s.reminderHour, minute: _s.reminderMinute);
          final hh = time.hour.toString().padLeft(2, '0');
          final mm = time.minute.toString().padLeft(2, '0');
          return ListView(
            children: <Widget>[
              if (_busy)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const LinearProgressIndicator(),
                    Padding(
                      padding: const EdgeInsets.all(AppTokens.space8),
                      child: Text(_busyLabel,
                          textAlign: TextAlign.center,
                          style: AppTokens.metaStyle),
                    ),
                  ],
                ),
              ListTile(
                leading: const Icon(Icons.bar_chart),
                title: const Text('İstatistikler'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (BuildContext c) => const StatsScreen()),
                ),
              ),
              _section('Güvenlik'),
              SwitchListTile(
                title: const Text('Uygulama kilidi'),
                subtitle: const Text(
                    'Açılışta ve 1 dakikadan uzun arka plandan dönünce parmak izi / PIN iste'),
                value: _s.lockEnabled,
                onChanged: _toggleLock,
              ),
              _section('Yazı'),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space16),
                child: Text(
                  'Yazı boyutu: ${_s.fontSize.round()}',
                  style: const TextStyle(color: AppTokens.text),
                ),
              ),
              Slider(
                min: 12,
                max: 28,
                divisions: 16,
                value: _s.fontSize.clamp(12.0, 28.0).toDouble(),
                label: '${_s.fontSize.round()}',
                onChanged: (double v) => _s.setFontSize(v, persist: false),
                onChangeEnd: (double v) => _s.setFontSize(v),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space16),
                child: Text(
                  'Bugün güzel bir gündü.',
                  style: AppTokens.body(_s.fontSize),
                ),
              ),
              const SizedBox(height: AppTokens.space8),
              _section('Tepkiler'),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space16),
                child: Wrap(
                  spacing: AppTokens.space8,
                  runSpacing: AppTokens.space8,
                  children: <Widget>[
                    for (var i = 0; i < _s.reactions.length; i++)
                      InkWell(
                        borderRadius:
                            BorderRadius.circular(AppTokens.radiusM),
                        onTap: () => _editReaction(i),
                        child: Container(
                          padding: const EdgeInsets.all(AppTokens.space12),
                          decoration: BoxDecoration(
                            color: AppTokens.surfaceAlt,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusM),
                            border: Border.all(color: AppTokens.border),
                          ),
                          child: Text(_s.reactions[i],
                              style: const TextStyle(fontSize: 24)),
                        ),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.space8),
                  child: TextButton(
                    onPressed: _s.resetReactions,
                    child: const Text('Varsayılana dön'),
                  ),
                ),
              ),
              _section('Hatırlatıcı'),
              SwitchListTile(
                title: const Text('Günlük hatırlatıcı'),
                subtitle: const Text('Her gün "Bugün neler oldu?" bildirimi'),
                value: _s.reminderEnabled,
                onChanged: _toggleReminder,
              ),
              ListTile(
                enabled: _s.reminderEnabled,
                leading: const Icon(Icons.schedule),
                title: const Text('Hatırlatma saati'),
                trailing: Text('$hh:$mm', style: AppTokens.timeStyle.copyWith(
                    fontSize: 16, color: AppTokens.text)),
                onTap: _s.reminderEnabled ? _pickReminderTime : null,
              ),
              _section('Yedekleme'),
              ListTile(
                leading: const Icon(Icons.ios_share),
                title: const Text('Yedek al'),
                subtitle: const Text('Yazılar ve medya tek bir zip dosyası olur'),
                enabled: !_busy,
                onTap: _backup,
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Yedekten geri yükle'),
                subtitle: const Text('Aynı yazılar tekrar eklenmez'),
                enabled: !_busy,
                onTap: _restore,
              ),
              _section('Diğer'),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('Hakkında'),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'Günlük',
                  applicationVersion: '1.0.0',
                  children: const <Widget>[
                    SizedBox(height: AppTokens.space12),
                    Text(
                      'Kişisel günlüğün. Tüm yazıların, fotoğrafların ve sesli notların '
                      'yalnızca bu telefonda saklanır.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),
            ],
          );
        },
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppTokens.space16, AppTokens.space24, AppTokens.space16, AppTokens.space8),
      child: Text(title.toUpperCase(), style: AppTokens.sectionStyle),
    );
  }
}

class _EmojiDialog extends StatefulWidget {
  final String initial;
  const _EmojiDialog({required this.initial});

  @override
  State<_EmojiDialog> createState() => _EmojiDialogState();
}

class _EmojiDialogState extends State<_EmojiDialog> {
  late final TextEditingController _c =
      TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _save() {
    final v = _c.text.trim();
    if (v.isEmpty || v.characters.length != 1 || v.runes.first < 0x80) {
      setState(() => _error = 'Lütfen tek bir emoji gir.');
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tepki emojisi'),
      content: TextField(
        controller: _c,
        autofocus: true,
        style: const TextStyle(fontSize: 28),
        decoration: InputDecoration(
          hintText: 'Bir emoji yaz',
          errorText: _error,
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        TextButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}
