## V15 — Day & Night (0.17.0+17)
- Fonds jour/nuit fournis par l’utilisateur, associés au thème.
- Illustration en pleine couleur dans les bannières et papier peint fixe avec protection du contraste sous le contenu.
- Le clip Family Motion de V14 est conservé dans les sources mais ne s’affiche plus dans les bannières.
- Fonctionnalités, thème, préférence sombre et vidéo de tutoriel inchangés.

## V14 — Family Motion (0.16.0+16)
- Remplacement des déplacements d’images V13 par un court métrage 3D avec personnages articulés et mouvements indépendants.
- Lecture vidéo locale silencieuse en boucle ; affiche statique si le système réduit les mouvements ou si la lecture échoue.
- Aucun changement de logique métier, backend ou tutoriel.
- Tests adaptés ; compilation Android et tests Flutter à exécuter.

## V13 — Family (0.15.0+15)
- New original sunlit living-room and cheerful family artwork in login, welcome, day dashboard and household.
- Two local animated layers, gentle motion and light motes; respects reduced-motion and inactive routes.
- The three-tab navigation, tutorial, authentication, Supabase schema and app features are unchanged.
- New animation widget tests included; Flutter execution and Android compilation pending.

## 0.14.0 — V12 Shine
- Palette plus vive, carte de progression brillante, reflet cyan et surfaces lumineuses.
- Même navigation et données que V11.
- Contrastes vérifiés mathématiquement ; compilation et nouveaux tests Flutter à effectuer.

## 0.13.0 — V11 Simple
- Navigation à trois onglets, validation directe des tâches, progression compacte.
- Fonctions avancées regroupées dans des écrans secondaires ; compte et alertes dans la barre supérieure.
- Création et adhésion au foyer en une seule saisie si le prénom est déjà renseigné.
- Backend et données inchangés ; tutoriel vidéo conservé.
- 21 tests Flutter réussis.

# Changelog
## 0.12.0
- Introduced Equify Signature, an original high-contrast monochrome UI with blue action accents, Inter, a true-black dark mode, flatter navigation and updated score card.
- Added a typographic launcher icon and contrast / widget rendering checks.
- No data, database or tutorial-video changes.
## 0.11.0
- Replaced the first-sign-in tutorial with a narrated, 31.6-second French guide with synchronized interface sound effects.
- Added mute/unmute and migrated the per-account tutorial marker so V8 users see the new video.
## 0.10.0
- Integrated offline 62-second French onboarding video, autoplay on first sign-in per account per device.
- Playback controls, skip and replay in Settings; text fallback if player fails.
- Added onboarding gate tests and bundled original MP4/poster assets.
## 0.9.0
- Registration with a personal display name, confirmed password and localized error feedback.
- Persistent group of at least three available individual invite codes; household member roster.
- Transactional five-member and one-use invite authorization test passed on Supabase.
- No database migration. Immediate signup requires the Auth confirmation setting.
## 0.8.0
- Optional photo evidence for completed assignments (camera/gallery, preview, replace/delete).
- Private Supabase Storage bucket, household-only access, author-only mutation.
- JPEG compression without EXIF metadata, 1600 px and 2 MiB cap.
- SQL authorization tests and Flutter image preparation tests.
## 0.7.0
- Android system push notification integration using Firebase Cloud Messaging.
- User opt-in, registered device tokens, private dispatch queue, retries and token revocation.
- Secure server worker deployed; setup and scheduled delivery pending Firebase credentials.
## 0.6.0
- Opt-in weekly automatic planning, Sunday at 20:00 Algeria.
- Private notification inbox with unread count, read actions and Realtime refresh.
- SQL security tests, Flutter test suite, public-ready example config and CI.
## 0.5.0
- Server-side weekly scores and reciprocal exchanges.
- Modular Flutter code, weekly calendar and paginated data.
## 0.4.0
- Supabase backend, household members, assignments, invitations, and points.
