# Suivi backend (Membre 2) - fichier de reprise entre sessions

Au debut d'une nouvelle session : donner ce fichier + DECISIONS.md et dire "continue avec le fragment suivant".

- [x] F1 Socle (config, erreurs, reponses, app/server, decisions)
- [x] F2 Modeles Mongoose
- [x] F3 Auth + middlewares + rate limit
- [x] F4 Plats et menus
- [x] F5 Creneaux
- [x] F6 Commandes etudiant (creation atomique, annulation)
- [x] F7 Commandes personnel (statuts, transitions)
- [x] F8 Admin + FCM + notifications
- [x] F9 Swagger/OpenAPI
- [x] F10 Tests, seed, deploiement

## Etat actuel
La partie backend du Membre 2 est terminee.

## F2 realise
- Modeles User, Dish, Menu, TimeSlot et Order dans src/models.
- timestamps Mongoose, champs id JSON (masque _id et __v), index de recherche.
- User: role, activation, tokens FCM et hash du refresh token.
- Dish/Menu/TimeSlot: desactivation logique.
- TimeSlot.bookedCount et Order.statusHistory, updatedAt via timestamps.
- Order conserve dishId, unitPrice, quantity et les totaux sans decimales.

## F3 realise
- POST /api/auth/register : inscription etudiante uniquement, hachage Argon2id.
- POST /api/auth/login : verification des identifiants et emission de jetons JWT.
- POST /api/auth/refresh : verification et rotation du refresh token stocke sous forme de hash.
- POST /api/auth/logout et GET /api/auth/me.
- Middlewares requireAuth et requireRole, verification en base du statut actif et du role courant.
- Limitation des tentatives de connexion (5 / 15 min) et d'inscription (10 / heure).

## F4 realise
- GET /api/dishes et GET /api/menus publiques, paginees et filtrees.
- Routes detail par id.
- Gestion staff/admin via POST, PATCH et desactivation logique DELETE.
- Validation des prix, dates, identifiants, pagination et references.

## F5 realise
- GET /api/time-slots pagine avec filtre date/availableOnly; GET par id.
- POST/PATCH staff/admin, validation des dates, heures, capacite et chevauchements.
- Protection contre une capacite sous le nombre de reservations; DELETE logique.

## F6 realise
- Creation de commande avec reservation atomique, calcul serveur du total et prix figes.
- Consultation paginee des propres commandes de l'etudiant.
- Annulation limitee a received et a la deadline, avec liberation atomique de capacite.
- Les transactions requierent un replica set.

## F7 realise
- Consultation paginee et detail des commandes staff/admin.
- Transitions received -> preparing -> ready -> collected, historisees avec auteur.

## F8 realise
- Liste, recherche, changement de role et activation/desactivation admin.
- Protection contre l'auto-retrogradation, l'auto-desactivation et la suppression du dernier admin actif.
- Routes POST/DELETE /api/users/me/fcm-token.
- Notifications Firebase Admin aux changements de statut; nettoyage des tokens invalides.

## F9 realise
- Contrat OpenAPI 3.0.3 dans src/docs/openapi.ts.
- Swagger UI sur /api/docs et contrat JSON sur /api/docs.json.

## F10 realise
- Huit tests d'integration avec MongoMemoryReplSet : health/docs, authentification, catalogue, capacite/annulation, deadline, transitions staff, admin et tokens FCM.
- npm run seed : creation idempotente d'un compte admin, plats, menu et creneaux; identifiants via SEED_ADMIN_EMAIL / SEED_ADMIN_PASSWORD.
- DEPLOYMENT.md : configuration, compilation, demarrage, deploiement et seed.
- Scripts npm test, npm run seed, npm run build et npm start disponibles.

## Verification executee
- npm run typecheck : passe.
- npm test -- --verbose : 8 tests passes.
- npm run build : passe.

## Configuration et limites a connaitre
- FIREBASE_SERVICE_ACCOUNT_PATH doit pointer vers un fichier de compte de service local non commite pour activer FCM.
- En production, utiliser MongoDB Atlas ou un MongoDB en replica set, et renseigner les secrets dans l'environnement de l'hebergeur.
- Les heures des creneaux sont interpretees en UTC pour la deadline d'annulation.
