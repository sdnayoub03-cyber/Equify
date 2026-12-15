# Equify V9 — Tutoriel vidéo avec voix française

La vidéo de 31,625 secondes est embarquée dans `assets/tutorial/equify_tutorial_fr.mp4`. Elle n'utilise ni YouTube, ni serveur vidéo, ni téléchargement après installation. La première connexion de chaque compte sur chaque appareil, y compris un compte déjà créé avant la V9, montre le nouveau tutoriel. Le bouton Passer/Commencer permet d'accéder directement au foyer. Depuis le foyer, Réglages → Revoir le tutoriel vidéo permet de le relancer.

## Compiler pour Android

1. Installer Flutter stable 3.50.3 (ou version compatible), le JDK 21 et Android SDK 36. Accepter les licences Android avec `flutter doctor --android-licenses`.
2. Décompresser le ZIP. Copier `equify.example.json` en `equify.local.json` et renseigner l'URL du projet Supabase ainsi que sa clé **publishable**, jamais une clé service-role. Le backend est identique à celui des V7/V8 ; aucune migration V9.
3. Pour les notifications Firebase, placer le fichier client `google-services.json` dans `android/app/`, comme sur la V6. Ne jamais joindre de clé d'administration Firebase.
4. À la racine du projet, lancer :

```bash
python tools/configure.py
flutter pub get
flutter test
flutter build apk --release --dart-define-from-file=equify.local.json
```

L'APK de test se trouve dans `build/app/outputs/flutter-apk/app-release.apk`. Le projet utilise la signature de développement Android, pas une signature de distribution officielle. Pour les mises à jour successives, conserver son propre keystore dans un emplacement privé. Si Android refuse de mettre à jour le précédent APK en raison de la signature, exporter auparavant les prêts personnels dans Réglages, Mes prêts et emprunts, avec le bouton de copie JSON ; désinstaller puis installer le nouvel APK. Les données Supabase restent liées au compte, contrairement aux prêts stockés localement.

## Vérification

- Le MP4 H.264/AAC a été entièrement décodé sans erreur.
- Les 14 tests Flutter ont réussi, dont les deux tests spécifiques à l'introduction par compte.
- Aucun test de lecture du codec sur un téléphone physique n'a été réalisé.
