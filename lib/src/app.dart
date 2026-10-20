import 'dart:async';

import 'package:bcprof/src/pages/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'api/api_repository.dart';
import 'api/avatar_cache.dart';
import 'api/session_store.dart';
import 'app_controller.dart';
import 'dashboard/dashboard_shell.dart';
import 'localization/app_localizations.dart';
import 'widgets/theme/theme.dart';
import 'notifications/local_notification_device.dart';

class BcProfessionApp extends StatefulWidget {
  const BcProfessionApp({
    super.key,
    required this.repository,
    this.demoMode = false,
    this.sessionStore,
  });

  final BcRepository repository;
  final bool demoMode;
  final SessionStore? sessionStore;

  @override
  State<BcProfessionApp> createState() => _BcProfessionAppState();
}

class _BcProfessionAppState extends State<BcProfessionApp>
    with WidgetsBindingObserver {
  late final AppController controller;
  Timer? _liveSyncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    controller = AppController(
      widget.repository,
      sessionStore: widget.sessionStore ?? MemorySessionStore(),
      notificationDevice: widget.demoMode ? null : LocalNotificationDevice(),
      avatarCache: widget.demoMode ? null : AvatarCache.onDevice(),
    );
    controller.initialize();
    _liveSyncTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => controller.ensureLiveUpdates(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    controller.setForeground(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.resumed) {
      controller.ensureLiveUpdates();
      controller.refreshLiveData();
      controller.notifications.refresh();
    }
  }

  @override
  void dispose() {
    _liveSyncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => MaterialApp(
        title: 'BC',
        debugShowCheckedModeBanner: false,
        theme: BcTheme.light,
        darkTheme: BcTheme.dark,
        themeMode: controller.themeMode,
        locale: Locale(controller.language),
        supportedLocales: S.delegate.supportedLocales,
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: !controller.initialized
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : controller.currentUser == null
            ? LoginScreen(
                key: const ValueKey('login'),
                controller: controller,
                demoMode: widget.demoMode,
              )
            : DashboardShell(
                key: ValueKey(controller.currentUser!.id),
                controller: controller,
              ),
      ),
    );
  }
}
