import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_validation.dart';
import 'signature_theme.dart';
import 'room_background.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController(), password = TextEditingController(),
      name = TextEditingController(), confirmation = TextEditingController();
  final formKey = GlobalKey<FormState>();
  bool signup = false, busy = false, obscure = true;
  int cooldown = 0;
  Timer? timer;
  String message = '';
  bool success = false;
  final auth = Supabase.instance.client.auth;

  @override
  void dispose() {
    timer?.cancel();
    email.dispose(); password.dispose(); name.dispose(); confirmation.dispose();
    super.dispose();
  }

  void startCooldown() {
    timer?.cancel();
    setState(() => cooldown = 60);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {t.cancel(); return;}
      setState(() => cooldown--);
      if (cooldown <= 0) t.cancel();
    });
  }

  void changeMode(bool value) {
    setState(() { signup = value; message = ''; success = false; confirmation.clear(); });
    formKey.currentState?.reset();
  }

  Future<void> submit() async {
    if (busy || (signup && cooldown > 0) || !formKey.currentState!.validate()) return;
    final creating = signup;
    final address = email.text.trim().toLowerCase();
    FocusScope.of(context).unfocus();
    setState(() {busy = true; message = ''; success = false;});
    try {
      if (creating) {
        final result = await auth.signUp(email: address, password: password.text,
          data: {'display_name': name.text.trim()});
        if (!mounted) return;
        // Immediate signup returns a session; the root auth listener opens Equify.
        // If confirmation is re-enabled for production, preserve that supported flow.
        if (result.session == null) {
          startCooldown();
          setState(() {
            signup = false;
            success = true;
            message = 'Vérifie ton e-mail si une confirmation est demandée, puis connecte-toi. '
                'Si tu as déjà un compte, utilise tes identifiants.';
          });
        }
      } else {
        await auth.signInWithPassword(email: address, password: password.text);
      }
    } on AuthException catch (e) {
      if (!mounted) return;
      final isRate = e.code == 'over_email_send_rate_limit' ||
          e.code == 'over_request_rate_limit' ||
          e.message.toLowerCase().contains('rate limit') ||
          e.message.toLowerCase().contains('seconds');
      if (creating && isRate) startCooldown();
      setState(() => message = friendlyAuthError(e.code, e.message));
    } catch (_) {
      if (mounted) setState(() => message = 'Connexion impossible. Vérifie Internet et réessaie.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blocked = busy || (signup && cooldown > 0);
    return Scaffold(body: RoomBackdrop(child: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
        child: AutofillGroup(child: Form(key: formKey, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Align(alignment: Alignment.centerLeft, child: EquifyWordmark(large: true)),
          const SizedBox(height: 18),
          RoomHero(height: signup ? 156 : 224),
          const SizedBox(height: 22),
          Text(signup ? 'Créer mon compte' : 'Connexion', style: theme.textTheme.headlineSmall),
          if (signup) ...[
            const SizedBox(height: 8),
            const Text('Un compte pour rejoindre ton foyer.'),
          ],
          const SizedBox(height: 24),
          if (signup) ...[
            TextFormField(controller: name, enabled: !busy, maxLength: 60, buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
              textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.givenName],
              decoration: const InputDecoration(labelText: 'Prénom', prefixIcon: Icon(Icons.person_outline)),
              validator: validateDisplayName),
            const SizedBox(height: 8),
          ],
          TextFormField(controller: email, enabled: !busy, keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email], textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Adresse e-mail', prefixIcon: Icon(Icons.mail_outline)),
            validator: validateEmail),
          const SizedBox(height: 12),
          TextFormField(controller: password, enabled: !busy, obscureText: obscure,
            autofillHints: [signup ? AutofillHints.newPassword : AutofillHints.password],
            textInputAction: signup ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: signup ? null : (_) => submit(),
            decoration: InputDecoration(labelText: 'Mot de passe', prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(tooltip: obscure ? 'Afficher' : 'Masquer',
                icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => obscure = !obscure))),
            validator: (v) => validatePassword(v, signup: signup)),
          if (signup) ...[
            const SizedBox(height: 12),
            TextFormField(controller: confirmation, enabled: !busy, obscureText: obscure,
              autofillHints: const [AutofillHints.newPassword], textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Confirmer le mot de passe'),
              onFieldSubmitted: (_) => submit(),
              validator: (v) => v != password.text ? 'Les mots de passe ne correspondent pas.' : null),
          ],
          if (message.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(
              color: success ? theme.colorScheme.secondaryContainer : theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(12)), child: Text(message, textAlign: TextAlign.center,
              style: TextStyle(color: success ? theme.colorScheme.onSecondaryContainer : theme.colorScheme.onErrorContainer))),
          ],
          const SizedBox(height: 18),
          FilledButton(onPressed: blocked ? null : submit, child: Text(busy ? 'Patiente…' :
            signup ? (cooldown > 0 ? 'Réessayer dans ${cooldown}s' : 'Créer mon compte') : 'Se connecter')),
          TextButton(onPressed: busy ? null : () => changeMode(!signup),
            child: Text(signup ? 'J’ai déjà un compte' : 'Créer un compte')),
        ])))))))));
  }
}
