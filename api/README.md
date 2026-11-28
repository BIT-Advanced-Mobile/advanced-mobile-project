# CampusEats API

API REST Node.js 24+, Express 5, TypeScript et MongoDB/Mongoose. Le contrat OpenAPI est dans src/docs/openapi.ts.

## Installation

Prérequis : Node.js 24+ et MongoDB compatible replica set (MongoDB Atlas convient).

Depuis ce dossier :

1. npm ci
2. Copier .env.example vers .env.
3. Renseigner MONGODB_URI, JWT_ACCESS_SECRET et JWT_REFRESH_SECRET. Les secrets JWT doivent faire au moins 32 caractères.
4. npm run dev

Swagger UI : /api/docs. OpenAPI JSON : /api/docs.json. Health check : /api/health.

## Scripts

- npm run dev : serveur de développement.
- npm run typecheck : vérification TypeScript sans émission.
- npm test : tests d'intégration avec MongoMemoryReplSet.
- npm run build : compilation dans dist/.
- npm start : lancement de dist/server.js après compilation.
- npm run seed : données de démonstration idempotentes.

Le seed nécessite SEED_ADMIN_EMAIL et SEED_ADMIN_PASSWORD (12 caractères minimum); SEED_ADMIN_NAME est facultatif.

## Variables

Voir .env.example. En production, fournir les variables via le gestionnaire de secrets de l'hébergeur. FIREBASE_SERVICE_ACCOUNT_PATH peut désigner un fichier local de compte de service; le JSON ne doit jamais être versionné. Les heures des créneaux sont interprétées en UTC pour la deadline d'annulation.

## Intégration

Les contrats retenus sont dans DECISIONS.md et dans OpenAPI. La documentation de déploiement est dans DEPLOYMENT.md. Le Project Book officiel doit encore être fourni ou ajouté à docs/ pour valider les exigences point par point.
## Audit connu

Les limites d'architecture vérifiables et les résultats npm audit sont documentés dans TECHNICAL_AUDIT.md. La comparaison A1-A14 reste en attente du Project Book officiel.
