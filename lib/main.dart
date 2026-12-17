import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'data/db.dart';
import 'data/media_store.dart';
import 'data/settings.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  await AppSettings.instance.load();
  await MediaStore.init();
  await AppDb.instance.open();
  try {
    await NotificationService.instance.init();
  } catch (_) {
    // Bildirimler başlatılamazsa uygulama yine de çalışsın.
  }
  runApp(const GunlukApp());
}
