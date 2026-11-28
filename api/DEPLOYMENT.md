# Déploiement de l'API CampusEats

## Prérequis

- Node.js 24 ou plus récent.
- MongoDB Atlas ou un serveur configuré en replica set, requis pour les transactions de réservation.
- Les dépendances installées depuis le dossier api.

## Variables d'environnement

Copier .env.example vers .env en local. En production, définir les variables dans le gestionnaire de secrets de l'hébergeur :

- NODE_ENV=production
- PORT : fourni par l'hébergeur
- MONGODB_URI : URI MongoDB avec TLS en production.
- CORS_ORIGINS : origines exactes des applications clientes, séparées par des virgules.
- JWT_ACCESS_SECRET et JWT_REFRESH_SECRET : secrets distincts d'au moins 32 caractères.
- JWT_ACCESS_EXPIRES_IN=15m et JWT_REFRESH_EXPIRES_IN=7d
- CANCEL_DEADLINE_MINUTES=30
- FIREBASE_SERVICE_ACCOUNT_PATH : chemin du JSON Firebase sur le serveur; facultatif si FCM n'est pas utilisé.

Ne pas committer .env ni le JSON du compte de service Firebase.

## Construire et démarrer

Depuis api/ :

1. npm ci
2. npm run build
3. npm start

Le serveur attend la connexion MongoDB avant d'écouter sur le port configuré.

## Déploiement Render, Railway ou VPS

1. Créer un service Node.js avec api comme répertoire racine.
2. Commande de build : npm ci && npm run build.
3. Commande de démarrage : npm start.
4. Configurer les variables ci-dessus dans l'environnement du service.
5. Pour Firebase, monter un secret fichier au chemin renseigné dans FIREBASE_SERVICE_ACCOUNT_PATH.
6. Vérifier GET /api/health et /api/docs.
7. Restreindre les origines CORS et les accès réseau MongoDB.

## Seed de démonstration

Définir temporairement SEED_ADMIN_EMAIL et SEED_ADMIN_PASSWORD (12 caractères minimum), puis lancer npm run seed. SEED_ADMIN_NAME est facultatif. Le script n'écrase pas le mot de passe d'un compte existant. Retirer les variables de seed après usage.

## Tests

npm test lance les tests d'intégration avec un MongoMemoryReplSet temporaire. Une première exécution peut télécharger un binaire MongoDB adapté à la plateforme.