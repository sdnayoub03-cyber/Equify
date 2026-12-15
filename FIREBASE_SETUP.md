# Activation des notifications système — Equify V5

## État actuel
Equify V5 contient l'intégration Android et la base Supabase nécessaire. Le serveur
`equify-push` est déployé sur le projet du propriétaire. Aucun envoi n'est actif tant
que le projet Firebase, son secret Edge Function et le Cron ne sont pas configurés.
Une compilation sans Firebase continue de fonctionner comme V4.

## 1. Créer Firebase (sans Analytics obligatoire)
1. Ouvrir https://console.firebase.google.com/ et se connecter à Google.
2. Créer un projet nommé Equify (Google Analytics facultatif).
3. Dans l'accueil du projet, cliquer sur l'icône Android.
4. Enregistrer l'application avec le nom de package exact **com.equifyapp.equify**.
5. Télécharger `google-services.json` et le placer à `android/app/google-services.json`
   après avoir généré la plateforme Android. Ce fichier contient la configuration
   client, pas la clé privée du compte de service. Le script configure.py génère les
   ressources Android équivalentes à celles du plugin Google Services.
6. Dans Google Cloud Console, vérifier que Firebase Cloud Messaging API (HTTP v1)
   est activée pour le projet Firebase.

## 2. Configurer le serveur (les secrets ne vont jamais dans le code, GitHub ou APK)
- Dans Firebase > Paramètres du projet > Comptes de service, sélectionner un compte
  autorisé à envoyer les messages FCM (rôle Firebase Cloud Messaging API Admin).
  Générer une clé privée JSON si autorisé. Préférer un compte dédié à privilèges minimaux.
- Dans le tableau de bord Supabase d'Equify > Edge Functions > Secrets, ajouter
  `FCM_SERVICE_ACCOUNT_JSON` : le contenu COMPLET du fichier de clé privée JSON.
  Ne pas envoyer ce fichier dans un chat, ni dans le dépôt Git.
- Pour un nouveau projet Supabase, exécuter les migrations 01 à 06, puis
  `supabase/08_push_signed_scheduler.sql`, déployer le worker actualisé avec verify_jwt
  désactivé (son authentification est assurée par une signature HMAC courte durée),
  puis exécuter `supabase/09_activate_push.sql` après avoir remplacé YOUR_PROJECT_REF.
- Le SQL 07 est une ancienne procédure manuelle : ne pas l'exécuter si la
  procédure signée 08/09 est utilisée. La clé de signature est créée dans Vault
  par PostgreSQL sans être lue en clair ni placée dans le dépôt.
- Sur le projet Equify du propriétaire, la fonction signée et les deux tâches
  Cron sont déjà activées. Le test OAuth et FCM validate_only a retourné HTTP 200.
  Aucun message réel n'a été envoyé lors de cette validation.
- En développement, pour vérifier les identifiants sans envoyer de message :
  `select equify_private.dispatch_push('YOUR_PROJECT_REF',true);`
  puis contrôler le statut HTTP et le diagnostic dans net._http_response.

## 3. Recompiler
Suivre le README pour générer Android puis copier google-services.json comme indiqué.
Avant le build, lancer `python tools/configure.py`. Puis :
```powershell
flutter pub get
flutter build apk --release --dart-define-from-file=equify.local.json
```
L'APK de test est dans build/app/outputs/flutter-apk/app-release.apk.

## 4. Essai réel sur Android
Installer le nouvel APK, ouvrir Equify, se connecter, puis Réglages > Notifications
système. Accepter l'autorisation Android. Avec un second compte du même foyer,
créer une attribution ou une demande destinée au premier compte. Fermer normalement
Equify sur le premier téléphone, sans forcer l'arrêt via les paramètres Android.
Attendre jusqu'à quelques minutes et vérifier l'écran verrouillé. Toucher la notification
ouvre la boîte Alertes ; les détails ne sont visibles qu'après authentification.
Désactiver ensuite les notifications dans Réglages et vérifier qu'aucun nouvel envoi
n'est généré pour ce téléphone. Si nécessaire, vérifier les logs Edge Functions et
la file d'attente côté serveur sans afficher les tokens.
Le test Android réel reste nécessaire ; un téléphone compatible avec Google Play
Services, une connexion et une autorisation système sont nécessaires. Un arrêt
forcé peut empêcher les notifications jusqu'à la réouverture de l'application.

## Documentation officielle
- https://firebase.google.com/docs/android/setup
- https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages
- https://firebase.google.com/docs/cloud-messaging/auth-server
- https://supabase.com/docs/guides/functions/schedule-functions
