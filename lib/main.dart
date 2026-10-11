import 'package:flutter/material.dart';

import 'src/api/api_repository.dart';
import 'src/api/session_store.dart';
import 'src/app.dart';
import 'src/localization/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Controllers use S.current before MaterialApp loads the chosen language.
  await S.load(const Locale('ru'));

  const demoMode = bool.fromEnvironment('BC_DEMO');
  const apiUrl = String.fromEnvironment(
    'BC_API_URL',
    // defaultValue: 'https://api.bcprof.space/api/',
    defaultValue: 'http://localhost:8080/api/',
  );

  runApp(
    BcProfessionApp(
      repository: demoMode ? DemoRepository() : ApiRepository(baseUrl: apiUrl),
      demoMode: demoMode,
      sessionStore: SecureSessionStore(),
    ),
  );
}
