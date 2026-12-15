# Equify V12 — Shine

Version source 0.14.0+14. Nouvelle palette : blanc lumineux #F4F8FF, bleu électrique #0051E8, cyan #67EDFF, bleu nuit #071325. Aucun changement de backend ou de fonctions.

## Compilation
Utiliser Flutter 3.50.3, JDK 21 et Android SDK, comme indiqué dans DEMARRAGE_V11.md et DEMARRAGE_V10.md. Configurer equify.local.json avec les valeurs publiques du même backend Supabase et, si utilisée, la configuration client Firebase. Lancer flutter pub get, flutter analyze --no-fatal-infos --no-fatal-warnings, flutter test, puis flutter build apk --release --dart-define-from-file=equify.local.json.

## Mise à jour Android
La signature doit être identique à celle de l’APK V11 pour pouvoir installer V12 par-dessus. Ne pas désinstaller V11 sans avoir sauvegardé les données locales. Le carnet de prêts est local. La clé précédente n’est pas incluse dans les archives de code source.

La maquette illustre le rendu envisagé, et ne constitue pas une capture d’un APK. Les rapports de contraste ont été vérifiés mathématiquement ; l’exécution des tests Flutter et la compilation restent à faire.
