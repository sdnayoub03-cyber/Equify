# Equify V11 — Simple (0.13.0+13)

## Utilisation
- Aujourd’hui : appuie sur le cercle à gauche d’une tâche pour la terminer. Les trois points ouvrent les autres actions.
- Planning : consulte ta semaine ou celle de tout le foyer. L’administrateur peut ajouter des tâches et répartir la semaine.
- Foyer : invite des membres, consulte le classement, retrouve les demandes et les prêts. Les paramètres du foyer contiennent la répartition automatique et les absences.
- Barre supérieure : cloche pour les alertes, icône de profil pour les réglages, le tutoriel et la déconnexion.

Les comptes et données Supabase existants restent inchangés. Les prêts restent stockés sur l’appareil. Le tutoriel vidéo V9 est conservé ; certains visuels de navigation correspondent à l’ancienne version.

## Compilation
Flutter 3.50.3, JDK 21, Android SDK/NDK selon DEMARRAGE_V10.md.
Copie equify.example.json en equify.local.json et configure uniquement les valeurs publiques client. Si nécessaire, configure le client Firebase et exécute tools/configure.py.
Lance flutter pub get, flutter test, puis flutter build apk --release --dart-define-from-file=equify.local.json.
Garde le keystore de signature privé. Le ZIP source ne contient ni clé de signature ni configuration locale.

Tests : 21 tests Flutter réussis (320 et 390 pixels, mode clair et sombre). L’installation réelle et la synchronisation de bout en bout sur téléphone restent à tester.
