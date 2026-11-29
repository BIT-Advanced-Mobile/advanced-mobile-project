# CampusEats API

API REST du projet CampusEats, construite avec Node.js 24+, Express 5, TypeScript, MongoDB et Mongoose.

## Installation et démarrage local

```powershell
npm ci
Copy-Item .env.example .env
npm run dev
```

Renseignez dans `.env` une URI MongoDB accessible et des secrets JWT d'au moins 32 caractères. MongoDB peut fonctionner sans replica set : les réservations utilisent une mise à jour atomique de capacité.

- Swagger UI : `http://localhost:3000/api/docs`
- Contrat OpenAPI JSON : `http://localhost:3000/api/docs.json`
- Santé : `http://localhost:3000/api/health`

## Commandes

```powershell
npm run typecheck
npm test
npm run build
npm start
```

`npm run seed` crée les données de démonstration. Il requiert temporairement `SEED_ADMIN_EMAIL` et `SEED_ADMIN_PASSWORD`.

## Firebase Cloud Messaging

Définissez `FIREBASE_SERVICE_ACCOUNT_JSON` avec le JSON minifié du compte de service sur une seule ligne. À défaut, `FIREBASE_SERVICE_ACCOUNT_PATH` peut pointer vers un fichier local privé. Ne commitez ni ces secrets, ni `.env`.

## Architecture et intégration

Les décisions de contrat sont dans [DECISIONS.md](DECISIONS.md), le suivi dans [PROGRESS.md](PROGRESS.md), et les écarts d'architecture connus dans [TECHNICAL_AUDIT.md](TECHNICAL_AUDIT.md). Le Project Book officiel reste nécessaire pour vérifier les exigences A1 à A14.

## Migration d'index

Avant de démarrer cette version sur une base existante, supprimez les anciens index uniques `date_1` de `menus` et `date_1_startTime_1_endTime_1` de `timeslots`. Les nouveaux index partiels autorisent la recréation après suppression logique. Les anciennes commandes doivent aussi convertir `studentId` et `timeSlotId` en chaînes. Les commandes sont détaillées dans [DEPLOYMENT.md](DEPLOYMENT.md).
