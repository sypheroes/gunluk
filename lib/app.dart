import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/shell_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'widgets/lock_gate.dart';

class GunlukApp extends StatefulWidget {
  const GunlukApp({super.key});

  @override
  State<GunlukApp> createState() => _GunlukAppState();
}

class _GunlukAppState extends State<GunlukApp> {
  @override
  void initState() {
    super.initState();
    // Hatırlatıcıyı ayarlara göre yeniden kur (cihaz saati/dilimi değişmiş olabilir).
    NotificationService.instance.syncWithSettings();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Günlük',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildTheme(),
      themeMode: ThemeMode.dark,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const <Locale>[Locale('tr', 'TR')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (BuildContext context, Widget? child) {
        return LockGate(child: child ?? const SizedBox.shrink());
      },
      home: const ShellScreen(),
    );
  }
}
