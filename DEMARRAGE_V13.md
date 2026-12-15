# Equify V13 — Family

Version 0.15.0+15. Décors illustrés turquoise et corail, lumière dorée, parents et enfants heureux. Scène en deux couches avec déplacement doux du décor, légère oscillation du groupe et points de lumière. Ce n’est pas une vidéo ni une animation indépendante des membres du corps. Les animations respectent le réglage système de réduction des mouvements. Les illustrations sont embarquées : aucune connexion n’est nécessaire pour les afficher.

## Écrans
- Connexion et inscription (hauteur compacte pour le formulaire)
- Bienvenue (création ou entrée dans un foyer)
- Aujourd’hui (illustration intégrée au panneau de progression)
- Foyer (illustration avant les actions)

Le planning reste dégagé. Aucun changement SQL, Supabase, Firebase, tutoriel ou authentification.

## Compiler
Suivre DEMARRAGE_V12.md et DEMARRAGE_V11.md. Flutter 3.50.3, JDK 21, Android SDK.
- flutter pub get
- flutter analyze --no-fatal-infos --no-fatal-warnings
- flutter test
- flutter build apk --release --dart-define-from-file=equify.local.json

Conserver le même identifiant d’application et la clé de signature d’origine pour mettre à jour une installation existante. Ne pas désinstaller l’ancienne application sans sauvegarder les données locales. Le carnet de prêts est local. Les variables publiques de connexion au projet Supabase ne changent pas.

V13 : tests unitaires/widget ajoutés et fournis dans le code ; compilation et essai réel Android non effectués dans cet environnement.
