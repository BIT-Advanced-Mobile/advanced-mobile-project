# Déploiement du backend CampusEats

## Prérequis

- Node.js 24 ou plus récent.
- Une base MongoDB accessible, y compris une instance simple sans replica set.
- Les dépendances installées depuis le dossier backend.

## Préparer les variables d'environnement

Copier .env.example vers .env en local. En production, renseigner les variables dans le gestionnaire de secrets de l'hébergeur :

- NODE_ENV=production
- PORT : fourni par l'hébergeur
- MONGODB_URI : URI Atlas avec le nom de la base et les options TLS requises.
- CORS_ORIGINS : origines exactes des applications clientes, séparées par des virgules.
- JWT_ACCESS_SECRET et JWT_REFRESH_SECRET : secrets distincts d'au moins 32 caractères.
- JWT_ACCESS_EXPIRES_IN=15m et JWT_REFRESH_EXPIRES_IN=7d
- CANCEL_DEADLINE_MINUTES=30
- FIREBASE_SERVICE_ACCOUNT_JSON : contenu JSON minifié sur une ligne du compte de service Firebase; prioritaire si renseigné.
- FIREBASE_SERVICE_ACCOUNT_PATH : chemin local au serveur vers le JSON de service Firebase si la variable JSON n'est pas utilisée.

Ne pas committer .env ni le fichier du compte de service Firebase. Le dépôt ignore ces fichiers.

### Mise à jour des index existants

Avant de redémarrer sur cette version, supprimer les anciens index uniques qui empêchent de recréer un menu ou un créneau après sa suppression logique :

```javascript
db.menus.dropIndex("date_1")
db.timeslots.dropIndex("date_1_startTime_1_endTime_1")
```

Les nouveaux index uniques partiels s'appliquent uniquement aux documents avec `isDeleted: false`. Si le nom d'un index diffère, vérifier `db.menus.getIndexes()` et `db.timeslots.getIndexes()` puis supprimer l'ancien index unique correspondant.

Cette version stocke `orders.studentId` et `orders.timeSlotId` comme chaînes. Pour convertir les commandes déjà stockées sous forme d'ObjectId, exécuter une fois :

```javascript
db.orders.updateMany({}, [{ $set: { studentId: { $toString: "$studentId" }, timeSlotId: { $toString: "$timeSlotId" } } }])
```

## Construire et démarrer

Depuis backend :

1. npm ci
2. npm run build
3. npm start

La commande start lance dist/server.js. L'application attend la connexion à MongoDB avant d'écouter sur le port fourni.

## Déployer sur Render, Railway ou un VPS

1. Créer un service Node.js et définir backend comme répertoire racine du projet.
2. Définir la commande de build npm ci && npm run build.
3. Définir la commande de démarrage npm start.
4. Configurer toutes les variables ci-dessus dans l'environnement du service.
5. Pour Firebase, définir FIREBASE_SERVICE_ACCOUNT_JSON avec le JSON minifié sur une ligne ou créer un secret fichier à l'emplacement de FIREBASE_SERVICE_ACCOUNT_PATH; ne pas placer le JSON dans le dépôt.
6. Vérifier GET /api/health et consulter /api/docs pour le contrat OpenAPI.
7. Restreindre les origines CORS et autoriser les connexions entrantes MongoDB uniquement depuis les adresses du service.

## Initialiser les données de démonstration

Définir temporairement SEED_ADMIN_EMAIL et SEED_ADMIN_PASSWORD (au moins 12 caractères), puis exécuter npm run seed une seule fois. SEED_ADMIN_NAME est facultatif. Le seed est idempotent pour les plats, le menu et les créneaux déjà présents et ne remplace pas le mot de passe d'un compte existant.

Retirer ensuite les variables SEED_ADMIN_* de l'environnement. Changer le mot de passe initial avant la démonstration.

## Tests

npm test lance les tests d'intégration avec un MongoMemoryServer autonome. Une première exécution peut devoir télécharger le binaire MongoDB correspondant à la plateforme.
