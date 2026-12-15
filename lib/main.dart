import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config.dart';
import 'household_page.dart';
import 'login.dart';
import 'push.dart';
import 'tutorial_video.dart';
import 'signature_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter'], await rootBundle.loadString('assets/fonts/OFL-Inter.txt'));
  });
  if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
    runApp(const _StartupMessage('Configuration Supabase manquante. Lance Equify avec le fichier de configuration indiqué dans le README.'));
    return;
  }
  try {
    await Supabase.initialize(url: supabaseUrl, publishableKey: supabasePublishableKey);
    final prefs = await SharedPreferences.getInstance();
    await EquifyPush.instance.initialize();
    runApp(EquifyApp(prefs: prefs));
  } catch (_) {
    runApp(const _StartupMessage('Démarrage impossible. Vérifie la configuration Supabase et relance Equify.'));
  }
}

class _StartupMessage extends StatelessWidget {
  const _StartupMessage(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => MaterialApp(debugShowCheckedModeBanner: false,
      home: Scaffold(body: SafeArea(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(message))))));
}

class EquifyApp extends StatefulWidget {
  const EquifyApp({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override
  State<EquifyApp> createState() => _EquifyAppState();
}

class _EquifyAppState extends State<EquifyApp> {
  late bool dark = widget.prefs.getBool('dark') ?? false;
  @override
  Widget build(BuildContext context) => MaterialApp(title: 'Equify', debugShowCheckedModeBanner: false,
    theme: EquifySignature.theme(Brightness.light), darkTheme: EquifySignature.theme(Brightness.dark), themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    locale: const Locale('fr'), supportedLocales: const [Locale('fr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: StreamBuilder<AuthState>(stream: Supabase.instance.client.auth.onAuthStateChange, builder: (context, _) {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return const LoginPage();
      return TutorialGate(key: ValueKey(user.id), userId: user.id, prefs: widget.prefs,
        child: HouseholdPage(key: ValueKey(user.id), userId: user.id, prefs: widget.prefs, dark: dark,
          onTheme: (v) { setState(() => dark = v); widget.prefs.setBool('dark', v); }));
    }),
  );
}
