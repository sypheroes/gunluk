import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';

import '../data/settings.dart';

/// Uygulama kilidi. Cihazın biyometrik / PIN / desen doğrulamasını kullanır.
class LockController extends ChangeNotifier {
  LockController._();
  static final LockController instance = LockController._();

  static const Duration lockAfter = Duration(seconds: 60);

  final LocalAuthentication _auth = LocalAuthentication();

  /// Başlangıçta kilitli kabul edilir; [startup] açar ya da kilitli bırakır.
  bool locked = true;

  bool _authenticating = false;
  int _suppress = 0;
  DateTime? _pausedAt;

  bool get authenticating => _authenticating;

  /// Seçici / paylaşım / izin penceresi gibi kendi başlattığımız dış
  /// ekranlar açıkken yeniden kilitlenmeyi engeller.
  Future<T> guard<T>(Future<T> Function() action) async {
    _suppress++;
    try {
      return await action();
    } finally {
      // Dönüş "resumed" olayı geç gelebilir; sayacı biraz gecikmeli düş.
      Future<void>.delayed(const Duration(milliseconds: 1500), () {
        if (_suppress > 0) _suppress--;
      });
    }
  }

  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<void> startup() async {
    if (!AppSettings.instance.lockEnabled || !await isSupported()) {
      locked = false;
      notifyListeners();
      return;
    }
    locked = true;
    notifyListeners();
    await authenticate();
  }

  Future<void> authenticate() async {
    if (_authenticating) return;
    _authenticating = true;
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Günlüğünü açmak için kimliğini doğrula',
        options: const AuthenticationOptions(stickyAuth: true),
      );
      if (ok) {
        locked = false;
        notifyListeners();
      }
    } on PlatformException catch (e) {
      // Cihazda kilit yoksa kullanıcıyı dışarıda bırakma.
      if (e.code == 'NotAvailable' ||
          e.code == 'NotEnrolled' ||
          e.code == 'PasscodeNotSet') {
        locked = false;
        notifyListeners();
      }
    } catch (_) {
      // Kilitli kal.
    } finally {
      _authenticating = false;
      _pausedAt = null;
    }
  }

  /// Ayarlardan kilidi kapatırken kimlik doğrulaması ister.
  Future<bool> confirm(String reason) {
    return guard<bool>(() async {
      if (!await isSupported()) return true;
      try {
        return await _auth.authenticate(
          localizedReason: reason,
          options: const AuthenticationOptions(stickyAuth: true),
        );
      } catch (_) {
        return false;
      }
    });
  }

  Future<void> onLifecycle(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused) {
      _pausedAt ??= DateTime.now();
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    final at = _pausedAt;
    _pausedAt = null;
    if (at == null || _authenticating || _suppress > 0) return;
    if (!AppSettings.instance.lockEnabled || locked) return;
    if (DateTime.now().difference(at) <= lockAfter) return;
    if (!await isSupported()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    locked = true;
    notifyListeners();
    await authenticate();
  }
}
