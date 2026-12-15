# Equify V14 — Family Motion

0.16.0+16. Animation 3D originale réalisée avec Blender et intégrée sous forme d’un MP4 local. Les bras, les jambes et les têtes des quatre personnages ont des mouvements indépendants. Les enfants font des pas vers l’autre puis se tapent dans la main, le père applaudit et la mère salue. Style dessin animé 3D / figurines, pas une vidéo photoréaliste.

## Intégration
La séquence dure 6 secondes (640 × 360, 16 images/seconde) et revient vers la pose de départ par une boucle aller-retour. Elle est silencieuse et se lit en boucle dans la connexion, l’accueil, Aujourd’hui et Foyer. Le poster est utilisé pendant le chargement, lorsque le mouvement est réduit ou en cas d’échec de lecture. La lecture est mise en pause lorsque l’application n’est plus active. Les listes, comptes, foyer, notifications, tutoriel et toutes les fonctions restent identiques à V13.

## Compilation
Voir DEMARRAGE_V13.md et DEMARRAGE_V12.md. Flutter 3.50.3, JDK 21 et Android SDK. Appliquer la même configuration Supabase/Firebase que V11–V13 et conserver la clé de signature de l’installation. Ne pas désinstaller la version existante sans sauvegarder les éléments locaux. Exécuter flutter pub get, flutter analyze, flutter test puis flutter build apk --release --dart-define-from-file=equify.local.json.

L’animation 3D a été rendue séparément et les assets seront vérifiés. L’APK et les tests Flutter restent à exécuter dans un environnement Android configuré.
