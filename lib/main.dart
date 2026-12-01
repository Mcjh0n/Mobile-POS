import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/auth/auto_lock_guard.dart';
import 'core/theme/app_theme.dart';
import 'features/backup/data/backup_repository.dart';
import 'features/printer/data/printer_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(PosStyle.overlay);
  runApp(const _PosRoot());
}

class _PosRoot extends StatefulWidget {
  const _PosRoot();

  @override
  State<_PosRoot> createState() => _PosRootState();
}

class _PosRootState extends State<_PosRoot> {
  int _generation = 0;

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: ValueKey(_generation),
    overrides: [
      restartPosProvider.overrideWithValue(() => setState(() => _generation++)),
    ],
    child: const PosApp(),
  );
}

class PosApp extends ConsumerWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(printerStartupProvider);
    return MaterialApp.router(
      title: 'JRT Sales',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) =>
          AutoLockGuard(child: clampPosTextScaling(context, child)),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
