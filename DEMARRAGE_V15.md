# Equify V15 — Day & Night

V0.17.0+17. Les deux illustrations de salon fournies sont embarquées dans le frontend et sélectionnées automatiquement selon le thème réellement appliqué, qui reste contrôlé par le réglage Mode sombre déjà existant. Le fond reste fixe pendant le défilement ; une version pleine couleur est visible dans les bannières de connexion, accueil, Aujourd’hui et Foyer. Une teinte de contraste protège les textes et contrôles sur les écrans principaux, le planning, les réglages et les prêts.

L’animation décorative de V14 est remplacée à l’écran par les deux illustrations. Ses fichiers restent en source pour une réutilisation éventuelle. Le tutoriel vidéo et toutes les fonctionnalités métier sont conservés. Aucun changement de configuration Supabase ou Firebase ni de schéma SQL. Les deux images ont été redimensionnées proportionnellement pour éviter de charger des textures de plus de 5000 pixels.

Compiler selon DEMARRAGE_V14.md et V12.md dans l'environnement Flutter/Android compatible. Conserver le même identifiant d'application et la clé de signature d'origine. Un APK Android de test a été compilé lors du développement de V15 ; les 25 tests Flutter ont réussi. Les tests sur un téléphone physique restent nécessaires. Voir ASSETS_LICENSE.md pour les droits des ressources.
