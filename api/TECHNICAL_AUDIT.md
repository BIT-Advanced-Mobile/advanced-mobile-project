# Audit technique API — 28 novembre 2026

## Limite de comparaison A1–A14

Le Project Book qui définit les exigences A1 à A14 n'est pas présent dans le dépôt, dans docs/ ni parmi les pièces locales retrouvées. Il n'est donc pas possible d'associer ces identifiants à des exigences sans inventer leur contenu.

L'état ci-dessous décrit les écarts observables sur les axes explicitement demandés (routes, controllers, services, models et organisation par ressource). Une revue conforme point par point devra être faite dès que le Project Book officiel sera disponible.

## Architecture actuelle

- Routes : modules séparés par domaines HTTP dans src/routes (auth, dishes, menus, créneaux, commandes, staff, admin et users).
- Controllers : aucun controller dédié n'est présent. Les handlers Express sont déclarés dans les fichiers de routes.
- Services : src/services ne contient que notifications.ts. Les opérations de catalogue, créneaux, commandes et administration ne passent pas par des services métier.
- Models : User, Dish, Menu, TimeSlot et Order sont regroupés dans src/models.
- Organisation : la séparation existe entre routes, modèles et middleware, mais les ressources ne sont pas regroupées en modules feature/resource complets. Par exemple, les opérations personnel sur les commandes sont dans staff.routes.ts; l'administration des utilisateurs est dans admin.routes.ts.

## Écarts à traiter ultérieurement

Si A1–A14 imposent une architecture controller/service/resource-first, le code devra être évalué et éventuellement réorganisé en couches dédiées par ressource. Cette intervention est différée : aucun code métier n'a été déplacé ou réécrit dans la préparation du monorepo.

## Résultat npm audit

Audit exécuté sur le lockfile de l'API le 28 novembre 2026 : 9 vulnérabilités (8 modérées, 1 élevée).

### Élevée

- zod 3.25.76, dépendance directe déclarée ^3.23.8.
- Avis GHSA-mrhx-c7xc-m3w5 : versions inférieures à 4.6.6.
- npm propose zod 4.6.7, changement majeur. Aucune mise à niveau automatique n'a été faite.

### Modérées

La chaîne Firebase Admin est concernée : firebase-admin 12.7.0 (dépendance directe), @google-cloud/firestore, @google-cloud/storage, google-gax, gaxios, retry-request, teeny-request et uuid transitif. Les avis transitifs incluent uuid inférieur à 11.1.1. npm propose firebase-admin 14.5.1 pour corriger la chaîne, changement majeur. Aucun changement de version n'a été fait.

Références :
- Zod : https://github.com/advisories/GHSA-mrhx-c7xc-m3w5
- uuid : https://github.com/advisories/GHSA-w5hq-g745-h8pq