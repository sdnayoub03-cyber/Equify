# Equify V7 — Comptes et foyers
## Réglage immédiat du serveur (mode test)
Ouvre https://supabase.com/dashboard → ton projet → Authentication → Sign In / Providers
puis active les inscriptions, ouvre le fournisseur Email et désactive Confirm email.
Enregistre. Pour tester avec la V6 installée, tu n'as pas besoin de recompiler.
Le réglage n'a pas été modifié automatiquement : connexion au dashboard nécessaire.
Les adresses ne sont alors pas vérifiées. Réactiver cette protection et configurer
un SMTP avant la version publique.

## V7
Décompresser ce projet et suivre le README pour générer Android avec Flutter.
Utiliser exclusivement l'URL et la clé publiable de ton projet Supabase, jamais
une clé service_role. Conserver google-services.json si tu l'as déjà configuré.
Ne pas réexécuter les migrations existantes. Les fonctions de foyer actuelles
sont suffisantes.

Dans l'app, choisir Créer un compte, saisir prénom et identifiants. Puis Créer
un foyer → Inviter 3 personnes. Chaque invité choisit son compte puis Rejoindre
avec un code. Pour d'autres invités, rouvrir Inviter 3 personnes après usage
des codes. En cas de perte, les codes valides réapparaissent chez le créateur.

## Vérification
Le script supabase/tests/v7_four_members.sql a réussi sur Supabase, sans conserver
de données de test. Les tests Flutter et la compilation APK restent à exécuter.
