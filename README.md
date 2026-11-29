# CampusEats

CampusEats est le projet d'équipe du cours Advanced Mobile Development. Le monorepo rassemble une API Node.js et une application mobile Flutter.

## Fonctionnalités présentes

L'API fournit l'authentification, le catalogue des plats et menus, les créneaux de retrait, les commandes, les transitions de statut du personnel, l'administration des comptes et les notifications push FCM (si Firebase est configuré). Le squelette Flutter est initialisé; les parcours et écrans métier restent à construire.

## Technologies

- API : Node.js 24+, Express 5, TypeScript, MongoDB, Mongoose, JWT, Zod.
- Mobile : Flutter, Dart, flutter_bloc, equatable.
- Contrat API : OpenAPI 3.0.3 et Swagger UI.
- CI : GitHub Actions.

## Architecture du dépôt

- api/ : serveur, tests, seed et documentation API.
- app/ : projet Flutter Android/iOS, conventions feature-first et Clean Architecture.
- docs/design.pdf, docs/report.pdf, docs/slides.pdf et docs/screenshots/ : chemins officiels des livrables; aucun PDF artificiel n'est créé.
- .github/workflows : vérifications automatisées API et Flutter.

Le Project Book officiel n'était pas présent dans le dépôt au moment de l'initialisation. Le squelette mobile et le contrat provisoire s'appuient sur l'API existante et api/DECISIONS.md; les exigences détaillées du Project Book restent à confronter au document officiel.

## Prérequis

- Node.js 24 ou plus récent et npm.
- Flutter stable et Dart compatibles avec la contrainte de app/pubspec.yaml.
- MongoDB Atlas ou une instance MongoDB simple; les réservations utilisent des mises à jour atomiques et ne nécessitent pas de replica set.

## Installer et démarrer l'API

Depuis api/ :

1. Installer les dépendances : npm ci
2. Copier .env.example vers .env puis renseigner les variables requises.
3. Lancer le serveur en développement : npm run dev
4. Ouvrir Swagger UI sur http://localhost:3000/api/docs; le contrat JSON est disponible sur /api/docs.json.

Variables principales : MONGODB_URI, JWT_ACCESS_SECRET, JWT_REFRESH_SECRET, PORT, CORS_ORIGINS et CANCEL_DEADLINE_MINUTES. FIREBASE_SERVICE_ACCOUNT_PATH est nécessaire pour activer l'envoi FCM. Ne partagez jamais les valeurs réelles de .env ou le fichier Firebase Admin.

Pour initialiser des données de démonstration, définir temporairement SEED_ADMIN_EMAIL et SEED_ADMIN_PASSWORD (12 caractères minimum), puis exécuter npm run seed.

## Installer et démarrer Flutter

Depuis app/ :

1. Installer les dépendances : flutter pub get
2. Vérifier l'analyse statique : flutter analyze
3. Lancer les tests : flutter test
4. Démarrer sur un appareil ou émulateur : flutter run

Le squelette ne contient pas encore de logique métier ni d'écrans fonctionnels.

## Vérifications locales

Depuis api/ : npm run typecheck, npm test, npm run build.
Depuis app/ : dart format --output=none --set-exit-if-changed lib test, flutter analyze, flutter test.

## Contribution Git

1. Partir de develop et récupérer les dernières modifications.
2. Créer une branche feature descriptive, par exemple feature/nom-de-la-tache.
3. N'ajouter que les fichiers liés au changement; ne jamais ajouter les secrets ou artefacts de build.
4. Lancer les vérifications API et Flutter.
5. Ouvrir une Pull Request vers develop. Ne pas pousser directement sur main ou develop; faire examiner la PR par un autre membre.

Les noms des membres et la répartition des responsabilités seront ajoutés lorsque l'équipe les aura confirmés.
