# Equify V10 — Signature

Version Android `0.12.0+12`, même identifiant `com.equifyapp.equify` que la V9.

La V10 modifie la présentation uniquement. Les comptes Supabase, foyers, invitations, planning, points, photo-proofs, notifications, prêts locaux et tutoriel V9 sont conservés. Le mode clair utilise la palette choisie ; le mode sombre est noir, avec un bleu plus clair pour la lisibilité. Inter est embarquée (SIL OFL 1.1). Les écrans de tutoriel sont recolorés par le thème, le contenu de la vidéo V9 reste inchangé.

## Compilation Android

- Flutter 3.50.3, JDK 21 **complet**, Android SDK 34, 35, 36, build-tools 36.0.0, NDK 28.2.13676358, CMake 3.22.1 et 3.10.2.4988404.
- Copier `equify.example.json` en `equify.local.json`, renseigner l'URL et la clé client publishable du projet Supabase. Ne jamais fournir de clé serveur.
- Configurer le fichier client `android/app/google-services.json` si Firebase est utilisé, puis exécuter `python tools/configure.py`.
- `flutter pub get`, `flutter test`, puis `flutter build apk --release --dart-define-from-file=equify.local.json`.
- Conserver son keystore privément pour la continuité des mises à jour. Aucune clé de signature ni configuration locale n'est distribuée dans le ZIP.

Le test de rendu « Signature » utilise des données fictives, ne contacte pas Supabase et vérifie les composants réels sur une taille de téléphone compacte, ainsi que les actions sur une corvée. Aucun test sur téléphone physique n'est effectué ici.

Résultats : les 17 tests Flutter ont réussi (14 tests existants + 3 contrôles Signature). Le rendu est vérifié en mode clair et sombre, avec contrastes des couleurs et action de validation de tâche.
