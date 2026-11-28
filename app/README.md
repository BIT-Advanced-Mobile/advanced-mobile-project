# CampusEats — application étudiante

Application Flutter en français pour précommander les repas de la cantine. Le dépôt ne contient que l’application étudiante ; aucun service d’administration ou backend n’est inclus.

## Démarrer

Depuis `app/` :

```shell
flutter pub get
flutter run
```

Le mode démonstration est actif par défaut (`USE_MOCK=true`). Il permet de créer un compte local, consulter le menu, gérer le panier, choisir un créneau, simuler une commande, consulter son historique et annuler une commande pendant les 30 minutes suivant sa création. Les libellés de commande signalent que les données simulées ne sont pas envoyées au serveur.

Les prix de démonstration sont en FCFA et regroupés par milliers. Les montants des cinq plats se modifient dans `lib/features/menu/domain/menu_prices.dart`. Les photos du menu sont intégrées localement dans `assets/images/` ; aucun accès réseau n’est requis pour les afficher. Pour le mode API, les montants retournés par le backend doivent également être en FCFA.

Pour connecter l’API Node.js :

```shell
flutter run --dart-define=USE_MOCK=false --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
```

Utilisez `localhost` pour un navigateur ou une URL accessible par l’appareil pour un téléphone physique. L’URL par défaut `10.0.2.2` cible le serveur local depuis un émulateur Android.

## Architecture

- `lib/core/` : configuration, Dio et renouvellement du jeton, stockage sécurisé, injection, thème et navigation.
- `lib/features/` : domaines auth, menu, panier et commandes, avec dépôts, Cubit/BLoC et interface étudiante.
- Le menu est affiché depuis le cache avant son actualisation réseau.
- L’annulation de commande est optimiste ; l’état précédent est restauré si l’API échoue.
- `droppable` empêche les doubles soumissions de commande.

## Contrat API à confirmer avec l’équipe backend

L’application prévoit les routes suivantes (préfixées par `API_BASE_URL`) :

| Méthode | Route | Usage |
|---|---|---|
| POST | `/auth/register` | Création de compte (`name`, `email`, `password`) |
| POST | `/auth/login` | Connexion (`email`, `password`) |
| POST | `/auth/refresh` | Renouvellement (`refreshToken`) |
| POST | `/auth/logout` | Déconnexion |
| GET | `/menus` | Menu courant et plats |
| GET | `/dishes` | Catalogue (à exposer si séparé du menu) |
| GET | `/time-slots` | Créneaux et places restantes |
| POST | `/orders` | Création (`items: [{dishId, quantity}]`, `timeSlotId`) |
| GET | `/orders/me` | Commandes de l’étudiant |
| DELETE | `/orders/:id` | Annulation avant la deadline |

Les réponses d’authentification doivent fournir `accessToken`, `refreshToken` et un utilisateur avec `name`/`email`. Le champ `price` des plats et des commandes doit être exprimé en FCFA. Le champ facultatif `imageUrl` (ou `image`/`photo`) permet au backend de fournir une photo ; en son absence ou en cas d’échec de chargement, l’application utilise la photo locale du plat. Les erreurs API devraient fournir `message` et, pour les erreurs 422, les champs en erreur. Les formats du menu, des créneaux, des statuts, de l’heure de retrait et de la deadline d’annulation restent à valider avec le membre backend.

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
