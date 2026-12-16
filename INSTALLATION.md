# Equify — Défi 14 jours / pass repos (patch sur V15)

Le défi démarre sur un calendrier commun : cycles continus de 14 jours à partir du lundi 5 janvier 2026, en heure d'Alger. Les points gagnés pendant le cycle sont comptés à partir de la date de validation réelle des corvées. À 100 points, le membre peut activer un repos jusqu'au prochain cycle : il n'a pas à faire les corvées en retard ou dues avant la fin de ce cycle. Les scores ne sont jamais effacés de la base ; ils sont recalculés à chaque cycle. Le classement hebdomadaire existant reste consultable comme historique.

**Cas limite :** si quelqu'un veut prendre son repos mais qu'aucun autre membre disponible ne peut reprendre toutes ses corvées restantes, le serveur refuse la demande sans supprimer de corvée ni consommer le pass. Il pourra réessayer. Le repos est volontaire, non annulable durant le cycle. Des tâches dont l'échéance est après le cycle peuvent déjà être planifiées. Si tout le foyer est en repos, le planificateur ne crée pas de nouvelle attribution pour les échéances protégées. Un administrateur peut relancer le planning en dehors du repos. Les absences personnelles restent une fonction distincte.

## A. Essayer seulement le C

Fichier : android/app/src/main/cpp/equify_challenge.c.
Dans ce dossier, avec GCC sous Windows :

    gcc -std=c11 -Wall -Wextra -DEQUIFY_DEMO equify_challenge.c -o defi.exe
    .\defi.exe

Les fonctions C calculent le statut du membre, les points manquants et le jour du cycle. Le programme de démonstration simule 4 membres, l'activation du repos et la remise à zéro. Les calculs C ne sont pas une preuve d'autorisation : seul Supabase vérifie les vraies tâches terminées.

## B. Ajouter l'option dans Equify

1. Décompresse le code source V15 (la racine est le dossier qui contient pubspec.yaml).
2. Fais une copie de sauvegarde. Décompresse ce patch dans cette racine. Conserve les sous-dossiers et remplace les fichiers indiqués, ou fusionne les modifications si tu as déjà modifié les fichiers.
   - android/app/src/main/cpp/equify_challenge.c et CMakeLists.txt : compilation C.
   - android/app/build.gradle.kts : raccordement CMake.
   - lib/native_challenge.dart : appel C depuis Dart.
   - lib/challenge_card.dart : défi et bouton « Activer mon repos ».
   - lib/household_data.dart : scores du serveur.
   - lib/household_page.dart : intégration dans Classement et activation du pass.
   - lib/simple_ui.dart : affiche les points du cycle sur Aujourd'hui.
   - supabase/11_defi_14_jours.sql : migration backend indispensable.
   - pubspec.yaml, native_planner.dart, planner_simulation.dart et equify_planner.c : module Planning C précédent inclus pour compatibilité.
   - test/challenge_card_test.dart : test d'interface du défi.

3. Sur un **projet Supabase de test** doté du schéma V15 et des migrations applicables 01 à 10, ouvre SQL Editor, colle le contenu complet de supabase/11_defi_14_jours.sql et exécute-le. Vérifie l'effet sur plusieurs comptes de ce foyer de test avant d'appliquer à la base réelle. La migration crée une table de repos, expose deux RPC authentifiés et adapte le planificateur et les protections. Aucun accès anonyme n'est donné, aucune donnée passée n'est supprimée, aucune permission d'écriture directe sur les attributions n'est ajoutée. Une application V15 ancienne continue de fonctionner avec le nouveau planificateur; l'interface de défi nécessite ce patch.
4. Installe **CMake 3.22.1**, le NDK Flutter et le JDK complet depuis Android Studio. Recompile Android, depuis la racine du projet qui contient ton fichier equify.local.json (uniquement URL et clé Supabase publiable).

    flutter pub get
    python tools/configure.py
    flutter build apk --release --target-platform android-arm64 --dart-define-from-file=equify.local.json

5. Ouvre Equify > Foyer > Classement. Le défi est visible au-dessus de l'historique. L'écran Aujourd'hui affiche aussi le nombre de points du cycle. Après 100 points, le bouton « Activer mon repos » apparaît. L'application rafraîchit ses données pour afficher le statut enregistré côté serveur.

**Compatibilité :** ce patch cible Android et contient le précédent simulateur de planning C. Pas de build iOS/Web ni d'APK dans ce ZIP. Conserve la signature de ton APK existant et augmente la version après tes tests si tu souhaites le distribuer. La migration Supabase réelle n'a pas été appliquée par l'assistant.

## C. Vérifications

- 9 tests de fonctions C, compilation C ARM64 et essai du pont C–Dart sous Linux.
- 12 scénarios de migration SQL sur une base PostgreSQL locale de test avec le schéma 01/02/03 et de faux comptes : autorisations, seuil, pas d'insertion directe, redistribution, statut, activation unique, transfert interdit, nouveau cycle, planification, historique, impossibilité de redistribuer.
- Analyse statique Dart : aucune nouvelle erreur de compilation détectée.
- 25 tests Flutter V15 existants et un nouveau test de l’interface du défi réussis (26 tests).
- Le déploiement Supabase réel et la recompilation de l'APK complet restent à faire.
