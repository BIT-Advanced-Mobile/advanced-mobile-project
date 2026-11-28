# CampusEats Backend - Decisions techniques (a partager aux membres 1 et 3)

## Format des reponses
Succes : `{ "success": true, "message": "...", "data": {...} }`
Erreur : `{ "success": false, "message": "...", "code": "CODE_MACHINE", "errors": [{ "field", "message" }] }`

Codes HTTP : 200, 201, 400 (validation), 401 (non connecte), 403 (role), 404, 409 (conflit : creneau complet, doublon, transition interdite).

## Convention de nommage (JSON)
`id` (et non `_id`) dans toutes les reponses. Champs d'entree : `dishId`, `timeSlotId`, `orderId`.
Statuts : `received | preparing | ready | collected | cancelled`
Roles : `student | staff | admin`
Dates : ISO 8601. `date` des menus/creneaux : `YYYY-MM-DD`. Heures : `HH:mm`.
Montants : entiers (monnaie sans decimales).

## Regles tranchees
- Inscription publique : role `student` force. Seul un admin change un role.
- Deadline d'annulation : `CANCEL_DEADLINE_MINUTES` (defaut 30) avant `startTime` du creneau, controlee par le backend.
- Annulation autorisee en `received` uniquement ; `preparing` => refus (409).
- Une annulation libere la place dans le creneau (decrement atomique de `bookedCount`).
- Plats/menus/creneaux : desactivation logique (pas de suppression physique qui casse l'historique).
- Paiement : sur place, hors perimetre.
- Temps reel : polling cote Flutter (ex. toutes les 10 s).
- Mots de passe : Argon2id. Access token 15 min, refresh token 7 j avec rotation.
- Pagination des listes : `?page=1&limit=20` -> `data: { items, page, limit, total }`.

## Champs ajoutes au document initial
- TimeSlot.bookedCount, User.fcmTokens[], Order.updatedAt, Order.statusHistory[]
- Routes ajoutees : GET /api/staff/orders/:id, PATCH /api/admin/users/:id/status, POST/DELETE /api/users/me/fcm-token
