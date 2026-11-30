# CampusEats — application Flutter

Application Flutter en français pour CampusEats. Elle comprend les parcours étudiant et les espaces staff/admin connectés au backend du monorepo (`../api`).

## Démarrer

Depuis `app/` :

```shell
flutter pub get
flutter run
```

Le mode API est actif par défaut (`USE_MOCK=false`) et utilise `http://192.168.100.51:3000/api`. Pour lancer une démonstration locale sans backend, utilisez `--dart-define=USE_MOCK=true`. Les parcours staff/admin nécessitent une session réelle avec le rôle correspondant ; les autorisations sont contrôlées par l’API.

Les prix de démonstration sont en FCFA et regroupés par milliers. Les montants des cinq plats se modifient dans `lib/features/menu/domain/menu_prices.dart`. Les photos du menu sont intégrées localement dans `assets/images/` ; aucun accès réseau n’est requis pour les afficher. Pour le mode API, les montants retournés par le backend doivent également être en FCFA.

Pour connecter l’API Node.js :

```shell
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://192.168.100.51:3000/api
```

Le serveur API doit être lancé depuis `api/` et écouter sur `0.0.0.0:3000`. L’adresse `192.168.100.51` doit être celle de l’ordinateur joignable depuis le téléphone ou l’émulateur ; adaptez `API_BASE_URL` si cette adresse change. Un émulateur Android peut utiliser `http://10.0.2.2:3000/api` lorsque le backend tourne sur le même ordinateur.

## Architecture

- `lib/core/` : configuration, Dio et renouvellement du jeton, stockage sécurisé, injection, thème et navigation.
- `lib/features/` : domaines auth, catalogue, menu, panier, commandes, staff, créneaux et administration, avec dépôts, Cubit/BLoC et interfaces par rôle.
- Le menu est affiché depuis le cache avant son actualisation réseau.
- L’annulation de commande est optimiste ; l’état précédent est restauré si l’API échoue.
- `droppable` empêche les doubles soumissions de commande.

## Contrat API vérifié

Les routes ci-dessous sont raccordées aux routes Express du dossier `api/`. Les réponses utilisent l’enveloppe `{ success, message, data }`; les listes paginées se trouvent dans `data.items`.

| Méthode | Route | Usage |
|---|---|---|
| POST | `/auth/register` | Création de compte (`name`, `email`, `password`) |
| POST | `/auth/login` | Connexion (`email`, `password`) |
| POST | `/auth/refresh` | Renouvellement (`refreshToken`) |
| POST | `/auth/logout` | Déconnexion |
| GET | `/menus` | Menu courant et plats |
| GET | `/dishes` | Catalogue étudiant ; gestion staff/admin avec `includeUnavailable=true` |
| GET | `/time-slots` | Créneaux (`date`, `availableOnly`) et places restantes |
| POST | `/orders` | Création (`items: [{dishId, quantity}]`, `timeSlotId`) |
| GET | `/orders/me` | Commandes de l’étudiant |
| PATCH | `/orders/:id/cancel` | Annulation étudiant ; la deadline est contrôlée par le serveur |
| GET/PATCH | `/staff/orders`, `/staff/orders/:id/status` | Liste staff et progression du statut |
| POST/PATCH/DELETE | `/dishes`, `/menus`, `/time-slots` | Gestion staff/admin du catalogue, des menus et des créneaux |
| GET/PATCH | `/admin/users` et `/admin/users/:id/{role,status}` | Gestion admin des rôles et des comptes |

L’authentification fournit les jetons et le profil avec l’identifiant et le rôle (`student`, `staff` ou `admin`). Les prix sont des entiers en FCFA. Le statut de commande est l’un de `received`, `preparing`, `ready`, `collected` ou `cancelled`. Le serveur reste l’autorité pour les transitions de statut et la date limite d’annulation.

## Crédits des photos

Photos téléchargées depuis [Wikimedia Commons](https://commons.wikimedia.org/) (versions 960 px), toutes sous licence [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). Les fichiers sont inclus localement pour assurer leur affichage hors ligne et sur Android/Chrome.

| Fichier local | Photo (Wikimedia Commons) | Auteur |
|---|---|---|
| `assets/images/riz_gras.jpg` | [Riz gras made Boussouma](https://commons.wikimedia.org/wiki/File:Riz_gras_made_Boussouma.jpg) | Vineke |
| `assets/images/riz_soumbala.jpg` | [Riz gras au soumbala](https://commons.wikimedia.org/wiki/File:Riz_gras_au_soumbala.jpg) | Vineke |
| `assets/images/riz_tomate.jpg` | [Jollof rice and tomato stew](https://commons.wikimedia.org/wiki/File:Jollof_rice_and_tomato_stew.jpg) | Maame1Yaa |
| `assets/images/attieke.jpg` | [Attieke and chicken](https://commons.wikimedia.org/wiki/File:Attieke_and_chicken.jpg) | Prillytee |
| `assets/images/poulet_braise.jpg` | [Poulet braisé au Burkina Faso](https://commons.wikimedia.org/wiki/File:Poulet_brais%C3%A9_au_Burkina_Faso.jpg) | Lionoor20 |

## Vérification

```shell
dart format .
flutter analyze
flutter test
```
