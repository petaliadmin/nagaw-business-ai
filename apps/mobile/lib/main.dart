import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/auth/biometric_lock.dart';
import 'core/network/dio_client.dart';
import 'core/observability/observability.dart';
import 'core/offline/offline_action_queue.dart';
import 'core/offline/offline_cache.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr_FR', null);

  await Observability.bootstrap(() async {
    DioClient.instance.initialize();
    await OfflineCache.instance.init();
    await OfflineCache.instance.purgeExpired();
    await OfflineActionQueue.instance.start();
    await BiometricLock.instance.start();

    runApp(
      const ProviderScope(
        child: NagawApp(),
      ),
    );
  });
}
