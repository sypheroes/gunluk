import 'package:flutter/foundation.dart';
import 'package:quick_actions/quick_actions.dart';

/// Uygulama simgesine uzun basınca çıkan kısayollar.
class QuickActionsService extends ChangeNotifier {
  QuickActionsService._();
  static final QuickActionsService instance = QuickActionsService._();

  static const String typeWrite = 'quick_write';
  static const String typeVoice = 'quick_voice';

  String? _pending;
  bool _inited = false;

  String? get pending => _pending;

  /// Bekleyen kısayolu alır ve temizler.
  String? consume() {
    final t = _pending;
    _pending = null;
    return t;
  }

  void init() {
    if (_inited) return;
    _inited = true;
    final qa = QuickActions();
    qa.initialize((String type) {
      _pending = type;
      notifyListeners();
    });
    qa.setShortcutItems(<ShortcutItem>[
      ShortcutItem(type: typeWrite, localizedTitle: 'Hızlı yaz'),
      ShortcutItem(type: typeVoice, localizedTitle: 'Sesli not'),
    ]);
  }
}
