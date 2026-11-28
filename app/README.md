# CampusEats Flutter app

Projet Flutter Android/iOS initialisé avec Flutter 3.44.8 / Dart 3.12.2. BLoC est fourni par flutter_bloc; equatable est disponible pour les états immuables.

Le dépôt contient uniquement le shell de démarrage, les conventions d'architecture, les répertoires de fonctionnalités prévus et un test de smoke. Aucun écran ni logique métier CampusEats n'est implémenté.

## Démarrage

Depuis app/ :

1. flutter pub get
2. flutter run

## Qualité

- dart format --output=none --set-exit-if-changed lib test
- flutter analyze
- flutter test

## Structure

- lib/core : infrastructure et composants transverses, sans dépendance vers une feature.
- lib/features : modules métier isolés; chaque feature sépare domain, data et presentation.
- test : tests Flutter.

Les features initiales (auth, catalogue, créneaux, commandes, staff, administration et profil) sont des frontières proposées à partir des routes API disponibles. Les exigences définitives doivent être comparées au Project Book officiel, qui n'est pas encore présent dans le dépôt.