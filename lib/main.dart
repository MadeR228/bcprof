import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/api/api_repository.dart';
import 'src/api/session_store.dart';
import 'src/app.dart';
import 'src/localization/app_localizations.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  await _lockPhoneToPortrait(binding);
  // Controllers use S.current before MaterialApp loads the chosen language.
  await S.load(const Locale('ru'));

  const demoMode = bool.fromEnvironment('BC_DEMO');
  const apiUrl = String.fromEnvironment(
    'BC_API_URL',
    defaultValue: 'https://api.bcprof.space/api/',
    // defaultValue: 'http://localhost:8080/api/',
  );

  runApp(
    BcProfessionApp(
      repository: demoMode ? DemoRepository() : ApiRepository(baseUrl: apiUrl),
      demoMode: demoMode,
      sessionStore: SecureSessionStore(),
    ),
  );
}

/// A phone keeps the application upright: its pages are laid out for a
/// narrow screen. Tablets and browsers turn as they like.
Future<void> _lockPhoneToPortrait(WidgetsBinding binding) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  final view = binding.platformDispatcher.views.firstOrNull;
  final size = view == null
      ? Size.zero
      : view.physicalSize / view.devicePixelRatio;
  // A screen whose size is not known yet is taken for a phone.
  if (!size.isEmpty && size.shortestSide >= 600) return;
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
}
