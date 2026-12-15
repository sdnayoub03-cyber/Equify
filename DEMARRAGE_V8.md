# Equify V8 — Tutoriel vidéo
Le ZIP comprend tous les fichiers de la V7 et la vidéo MP4, le poster, le lecteur
et les tests Flutter. Aucune migration Supabase n'est nécessaire.

### Installation
Décompresser le ZIP. Suivre le README pour générer la plateforme Android,
conserver la configuration Supabase publiable et, si disponible, la configuration
Firebase Android. Lancer `flutter pub get` pour résoudre la dépendance vidéo et
actualiser le fichier de verrouillage. Exécuter `flutter analyze` et `flutter test`
puis compiler l'APK. Aucun APK V8 n'a été compilé dans cet environnement.

### Utilisation
- À la première connexion de chaque compte sur un appareil, la vidéo démarre.
- L'utilisateur peut choisir Pause, Lecture, déplacer la barre ou Passer.
- Commencer le fait entrer dans l'application. Le tutoriel reste accessible
  dans Réglages → Revoir le tutoriel vidéo.
- La vidéo embarquée ne nécessite ni abonnement vidéo ni connexion réseau.
- Si le lecteur ne démarre pas, le guide textuel permet de continuer librement.

### Vérifié
MP4 H.264, 720 × 1280, 62 secondes ; décodage intégral réussi, huit scènes inspectées.
L'intégration Flutter a été écrite, mais la compilation et les tests sur téléphone
restent à effectuer. Les captures vidéo illustrent l'interface et les libellés,
elles ne sont pas des enregistrements réels d'un téléphone.
