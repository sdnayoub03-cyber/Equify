String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
      ? null : 'Saisis une adresse e-mail valide.';
}

String? validateDisplayName(String? value) {
  final name = (value ?? '').trim();
  return name.isEmpty || name.length > 60 ? 'Entre un prénom (1 à 60 caractères).' : null;
}

String? validatePassword(String? value, {required bool signup}) {
  if ((value ?? '').isEmpty) return 'Entre ton mot de passe.';
  if (signup && value!.length < 8) return 'Au moins 8 caractères.';
  return null;
}

String friendlyAuthError(String? code, String message) {
  final error = message.toLowerCase();
  if (code == 'over_email_send_rate_limit' || code == 'over_request_rate_limit' ||
      error.contains('rate limit') || error.contains('seconds')) {
    return 'Trop de tentatives. Patiente au moins une minute avant de réessayer.';
  }
  return switch (code) {
    'invalid_credentials' => 'Adresse ou mot de passe incorrect. Vérifie que ton compte a bien été créé.',
    'email_not_confirmed' => 'Ton adresse doit encore être confirmée. Vérifie tes e-mails.',
    'user_already_exists' || 'email_exists' => 'Un compte existe déjà. Connecte-toi.',
    'signup_disabled' => 'Les inscriptions sont désactivées sur le serveur.',
    'weak_password' => 'Mot de passe trop faible. Choisis un mot de passe plus robuste.',
    _ => 'Opération impossible : $message',
  };
}
