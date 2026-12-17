import 'package:flutter/material.dart';

import '../services/lock_service.dart';
import '../theme/app_theme.dart';

/// Uygulamayı kilit katmanıyla sarar. Alt ağaç Stack içinde canlı kalır,
/// böylece kilitlenince durum (yazılan metin vb.) kaybolmaz.
class LockGate extends StatefulWidget {
  final Widget child;
  const LockGate({super.key, required this.child});

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  final LockController _lock = LockController.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lock.addListener(_onLockChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _lock.startup();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lock.removeListener(_onLockChanged);
    super.dispose();
  }

  void _onLockChanged() {
    if (_lock.locked) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lock.onLifecycle(state);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        widget.child,
        if (_lock.locked)
          Positioned.fill(
            child: Material(
              color: AppTokens.bg,
              child: SafeArea(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.lock_outline,
                          size: 56, color: AppTokens.textMuted),
                      const SizedBox(height: AppTokens.space16),
                      const Text(
                        'Günlük kilitli',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.text,
                        ),
                      ),
                      const SizedBox(height: AppTokens.space24),
                      FilledButton.icon(
                        onPressed: () => _lock.authenticate(),
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('Kilidi aç'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
