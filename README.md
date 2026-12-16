# Equify — Chacun sa part.

**V15 · 0.17.0 · Flutter · Supabase · MIT**

Equify est une application mobile open source conçue pour mieux organiser la vie à plusieurs. Son objectif est de partager les corvées de manière équitable entre les membres d'une famille, d'une colocation ou d'un foyer, sans devoir négocier chaque tâche à la main.

## Accéder directement au code source

| Contenu | Accès direct |
| --- | --- |
| **Code principal** | [Ouvrir](lib/main.dart) |
| **Interface et fonctionnalités** | [Ouvrir](lib/) |
| **Code SQL et base de données** | [Ouvrir](supabase/) |
| **Configuration Android** | [Ouvrir](android/) |
| **Images, vidéos et tutoriel** | [Ouvrir](assets/) |
| **Tests** | [Ouvrir](test/) |

Les six accès sont aussi disponibles à la racine sous forme de fichiers portant ces intitulés. Les dossiers techniques sont conservés afin que le projet reste compilable.

## Le principe

Chaque membre possède son propre compte. Le foyer dispose d'un planning commun et d'un catalogue de tâches. Equify répartit le travail en tenant compte de la difficulté des corvées, de la charge attribuée récemment et des absences. Les membres peuvent suivre leur progression, valider leurs tâches et proposer des échanges. Un classement hebdomadaire rend les contributions visibles, sans imposer un partage strictement identique du nombre de tâches.

## Comment utiliser Equify

1. **Créer un compte.** Renseigner son prénom, son adresse e-mail et un mot de passe personnel. Au premier accès, un tutoriel vidéo intégré en français explique l'application.
2. **Créer ou rejoindre un foyer.** Le créateur devient administrateur. Il peut générer trois codes d'invitation individuels pour constituer un foyer de quatre personnes (ou davantage en générant de nouveaux codes). Chaque invité crée son propre compte et utilise un code unique, valable sept jours.
3. **Ajouter les tâches.** L'administrateur ajoute les corvées ponctuelles ou récurrentes et leur niveau de difficulté. Il peut générer le planning de la semaine, en tenant compte des absences et de l'historique.
4. **Faire ses corvées.** Dans Aujourd'hui, le membre voit ses tâches, leur progression et peut les valider. Une photo facultative peut être jointe après réalisation.
5. **S'organiser ensemble.** Le Planning affiche les tâches personnelles ou celles du foyer. Les membres peuvent proposer des échanges, transferts ou reports selon les règles de l'application.
6. **Consulter le classement.** Dans Foyer, les membres voient les points hebdomadaires et les demandes en cours. Un carnet de prêts d'argent ou d'objets est également disponible.

### Les points

| Difficulté configurée | Points | Si terminée avant l'échéance |
| --- | ---: | ---: |
| Facile | 10 | 15 |
| Moyenne | 20 | 25 |
| Difficile | 30 | 35 |

Une tâche non terminée rapporte zéro point. Le bonus de cinq points s'applique uniquement à une tâche terminée strictement avant son échéance. Le classement de cette version est calculé pour la semaine, du lundi au dimanche, sur les dates de réalisation (fuseau Africa/Algiers). Les ex æquo ont le même rang.

Exemple : une personne termine une tâche de 10 points avant son échéance et une tâche de 20 points à l'heure ; elle obtient 15 + 20 = 35 points.

**Important :** le défi de 14 jours et la récompense de repos à 100 points constituent une évolution envisagée, non intégrée à cette V15.

### Comment le planning est réparti

Le moteur traite les corvées par difficulté décroissante. Pour chaque tâche à attribuer, il sélectionne un membre disponible parmi les personnes du foyer en privilégiant la charge en points de base la plus faible sur les quatre semaines précédentes et la semaine en cours. Il favorise aussi la rotation lorsque plusieurs membres ont une charge équivalente. Une contrainte évite de dupliquer une même occurrence de tâche.

L'administrateur peut activer la génération automatique du planning chaque dimanche à 20 h (heure d'Alger) pour la semaine suivante. Cette option est désactivée par défaut. Le but est de répartir la charge, pas de garantir que chaque personne aura exactement autant de tâches ou de points.

## Les trois écrans principaux

| Écran | Fonction |
| --- | --- |
| Aujourd'hui | Tâches personnelles, progression du jour, validation et actions |
| Planning | Semaine, filtre Mes tâches / Tout le foyer, catalogue et répartition pour l'administrateur |
| Foyer | Membres et invitations, classement, demandes, réglages, prêts |

Le mode clair utilise une illustration de salon de jour et le mode sombre celle du salon de nuit. Le tutoriel intégré (environ 32 secondes, narration française et effets sonores) peut être passé ou revu dans les réglages ; il présente le principe, avec certains visuels de versions antérieures. L'animation familiale antérieure est conservée parmi les ressources, mais les fonds fixes jour/nuit la remplacent à l'écran dans la V15.

## Fonctionnalités et limites

- Comptes personnels, foyers multiples, rôles et codes privés à usage unique.
- Tâches ponctuelles et récurrentes, calendrier, absences, rotation et répartition automatique facultative.
- Validation et points, classement hebdomadaire, échanges et demandes.
- Notifications privées dans l'application via Supabase Realtime ; push Android facultatif après configuration Firebase. La livraison réelle sur téléphone reste à tester.
- Preuves photo facultatives : galerie ou appareil photo, JPEG redimensionné et compressé (2 Mio maximum), sans métadonnées GPS, accès privé des membres du foyer. Le responsable peut remplacer ou retirer sa photo. Une photo n'est pas une garantie d'authenticité.
- Carnet de prêts d'argent et d'objets : stockage local uniquement. Ce stockage n'est pas chiffré et peut être commun aux comptes sur un même appareil.
- Interface française, mode clair/sombre et tutoriel local.

V15 est une version de développement. Un APK Android de test a été compilé et les 25 tests Flutter de cette version ont réussi lors du travail de développement. L'installation et les parcours complets sur des appareils physiques restent à vérifier. Le projet public ne contient pas cet APK, de clés de signature ni de configuration de production. Le support iOS nécessite la génération de la plateforme et des tests sur macOS/Xcode.

## Architecture

- `lib/` : application Flutter/Dart, écrans, thème, authentification et services.
- `supabase/` : migrations PostgreSQL, règles d'accès RLS, fonctions, tests SQL et fonction Edge pour le push.
- `assets/` : illustrations, tutoriel, animation antérieure et police.
- `android/` : plateforme Android et configuration Gradle.
- `test/` : tests Flutter.
- `tools/` : scripts de configuration et de génération des médias.

## Installation pour les développeurs

1. Installer Flutter (la CI est configurée pour Flutter 3.50.3), Android Studio/SDK, Java et Python 3.
2. Cloner le dépôt, puis ouvrir un terminal dans sa racine.
3. Créer son **propre** projet Supabase de développement. Suivre les migrations ci-dessous.
4. Copier `equify.example.json` sous le nom `equify.local.json` puis renseigner l'URL et la clé publiable de son projet. Ne jamais utiliser une clé service_role dans Flutter.

```bash
python tools/configure.py
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter run --dart-define-from-file=equify.local.json
```

Pour compiler un APK Android de test :

```bash
flutter build apk --debug --dart-define-from-file=equify.local.json
```

Le fichier généré est `build/app/outputs/flutter-apk/app-debug.apk`. Il utilise la configuration de développement du compilateur.

## Configuration Supabase

Sur un projet vierge de développement, exécuter dans l'éditeur SQL avec un rôle d'administration les scripts suivants, dans l'ordre :

1. `supabase/01_schema_v2.sql` — base métier et règles RLS.
2. `supabase/02_equify_v3.sql` — échanges et classement.
3. `supabase/03_equify_notifications_autoplan.sql` — alertes et planificateur.
4. `supabase/04_weekly_cron.sql` — activer pg_cron et programmer la génération hebdomadaire.
5. `supabase/05_realtime_notifications.sql` — alertes Realtime.
6. `supabase/06_push_notifications.sql` — appareils et file de push.
7. Si le push Android est souhaité, configurer Firebase, exécuter 08, déployer la fonction Edge et activer 09 selon [FIREBASE_SETUP.md](FIREBASE_SETUP.md). Le SQL 07 est l'ancienne procédure manuelle, non requise avec le planificateur signé.
8. `supabase/10_photo_proofs.sql` — stockage et autorisations des preuves.

Activer le fournisseur e-mail dans Supabase Auth. Pour un service public, conserver la confirmation par e-mail et configurer un SMTP transactionnel. Ne désactiver la confirmation que dans un environnement de test isolé.

Exécuter les scripts de `supabase/tests/` dans une base de test, jamais avec des données personnelles réelles. Ils utilisent des identités fictives et annulent leurs transactions. Tester les accès avec des comptes de foyers différents.

## Confidentialité et sécurité

Le dépôt contient uniquement du code, des définitions de schéma et des ressources de l'application. Il n'inclut pas de base de données de production, comptes, mots de passe, adresses de projet Supabase personnelles, clés privées, jetons d'administration ou configuration Firebase réelle.

Les clés serveur restent exclusivement dans les secrets côté serveur. Les variables du client Flutter sont intégrées à l'APK : elles doivent uniquement contenir une URL de développement et une clé publiable. La protection des données métier repose sur l'authentification et les politiques RLS, pas sur le secret de la clé publiable.

Le workflow GitHub Actions est destiné à l'analyse, aux tests et, à la demande, à la compilation d'un APK de développement. Ne pas y configurer le backend personnel ou de production. Voir [SECURITY.md](SECURITY.md).

## Contribuer

Les rapports de bugs, propositions d'amélioration et pull requests sont bienvenus. Utiliser un projet Supabase de test et expliquer les changements ; ne jamais joindre de données de production, de secrets ni de photos privées.

Voir [CONTRIBUTING.md](CONTRIBUTING.md), [ROADMAP.md](ROADMAP.md) et [CHANGELOG.md](CHANGELOG.md).

## Licence

Le code original et la documentation sont sous licence [MIT](LICENSE). Les médias et dépendances conservent leurs propres conditions de redistribution. Voir [ASSETS_LICENSE.md](ASSETS_LICENSE.md) pour les illustrations et la police Inter.

**Equify — Chacun sa part.**
