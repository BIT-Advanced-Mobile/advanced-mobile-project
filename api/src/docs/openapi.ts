const json = (schema: Record<string, unknown>) => ({
  "application/json": { schema },
});
const success = (description: string, data: Record<string, unknown> = {}) => ({
  description,
  content: json({
    type: "object",
    properties: {
      success: { type: "boolean", example: true },
      message: { type: "string" },
      data,
    },
  }),
});
const error = (description: string) => ({
  description,
  content: json({ $ref: "#/components/schemas/ApiError" }),
});
const standardErrors = {
  "400": error("Données invalides"),
  "401": error("Authentification requise ou jeton invalide"),
  "403": error("Rôle insuffisant"),
  "404": error("Ressource introuvable"),
  "409": error("Conflit métier"),
};
const bearer = [{ bearerAuth: [] }];
const pageParameters = [
  { in: "query", name: "page", schema: { type: "integer", minimum: 1, default: 1 } },
  { in: "query", name: "limit", schema: { type: "integer", minimum: 1, maximum: 100, default: 20 } },
];
const idParameter = {
  in: "path",
  name: "id",
  required: true,
  schema: { type: "string", pattern: "^[a-fA-F0-9]{24}$" },
};
const body = (schema: string, description = "Corps de la requête") => ({
  required: true,
  description,
  content: { "application/json": { schema: { $ref: "#/components/schemas/" + schema } } },
});
const pagedData = (itemSchema: string) => ({
  type: "object",
  properties: {
    items: { type: "array", items: { $ref: "#/components/schemas/" + itemSchema } },
    page: { type: "integer" },
    limit: { type: "integer" },
    total: { type: "integer" },
  },
});

export const openApiSpec = {
  openapi: "3.0.3",
  info: {
    title: "CampusEats API",
    version: "1.0.0",
    description: "Contrat HTTP du backend CampusEats. Les prix sont des entiers sans décimales. Les dates sont au format YYYY-MM-DD et les heures au format HH:mm. PUT sur /dishes/{id}, /menus/{id} et /time-slots/{id} est un alias de PATCH.",
  },
  servers: [{ url: "/api", description: "API locale" }],
  tags: [
    { name: "Health" },
    { name: "Auth" },
    { name: "Dishes" },
    { name: "Menus" },
    { name: "Time slots" },
    { name: "Orders" },
    { name: "Staff" },
    { name: "Admin" },
    { name: "Users" },
  ],
  paths: {
    "/health": {
      get: {
        tags: ["Health"], summary: "Vérifier la disponibilité de l'API",
        responses: { "200": success("API disponible", { type: "object", properties: { status: { type: "string" }, time: { type: "string", format: "date-time" } } }) },
      },
    },
    "/auth/register": {
      post: {
        tags: ["Auth"], summary: "Créer un compte étudiant",
        requestBody: body("RegisterRequest"),
        responses: { "201": success("Compte créé", { $ref: "#/components/schemas/AuthResult" }), ...standardErrors, "409": error("Adresse e-mail déjà utilisée"), "429": error("Trop de tentatives") },
      },
    },
    "/auth/login": {
      post: {
        tags: ["Auth"], summary: "Se connecter",
        requestBody: body("LoginRequest"),
        responses: { "200": success("Connexion réussie", { $ref: "#/components/schemas/AuthResult" }), ...standardErrors, "429": error("Trop de tentatives") },
      },
    },
    "/auth/refresh": {
      post: {
        tags: ["Auth"], summary: "Renouveler les jetons (rotation du refresh token)",
        requestBody: body("RefreshRequest"),
        responses: { "200": success("Session renouvelée", { $ref: "#/components/schemas/TokenPair" }), ...standardErrors },
      },
    },
    "/auth/logout": {
      post: {
        tags: ["Auth"], summary: "Révoquer le refresh token",
        security: bearer,
        requestBody: { required: false, content: { "application/json": { schema: { type: "object", properties: { refreshToken: { type: "string" } } } } } },
        responses: { "200": success("Déconnexion réussie"), ...standardErrors },
      },
    },
    "/auth/me": {
      get: {
        tags: ["Auth"], summary: "Afficher le profil connecté",
        security: bearer,
        responses: { "200": success("Profil chargé", { $ref: "#/components/schemas/User" }), ...standardErrors },
      },
    },
    "/dishes": {
      get: {
        tags: ["Dishes"], summary: "Lister les plats disponibles",
        parameters: [...pageParameters, { in: "query", name: "category", schema: { type: "string" } }, { in: "query", name: "search", schema: { type: "string" } }, { in: "query", name: "includeUnavailable", schema: { type: "boolean", default: false } }],
        responses: { "200": success("Plats chargés", pagedData("Dish")), "400": error("Paramètres invalides") },
      },
      post: {
        tags: ["Dishes"], summary: "Créer un plat (staff/admin)", security: bearer,
        requestBody: body("DishInput"),
        responses: { "201": success("Plat créé", { $ref: "#/components/schemas/Dish" }), ...standardErrors },
      },
    },
    "/dishes/{id}": {
      get: {
        tags: ["Dishes"], summary: "Afficher un plat",
        parameters: [idParameter, { in: "query", name: "includeUnavailable", schema: { type: "boolean", default: false } }],
        responses: { "200": success("Plat chargé", { $ref: "#/components/schemas/Dish" }), ...standardErrors },
      },
      patch: {
        tags: ["Dishes"], summary: "Modifier un plat (staff/admin)", security: bearer,
        parameters: [idParameter], requestBody: body("DishUpdate"),
        responses: { "200": success("Plat modifié", { $ref: "#/components/schemas/Dish" }), ...standardErrors },
      },
      delete: {
        tags: ["Dishes"], summary: "Désactiver un plat (staff/admin)", security: bearer,
        parameters: [idParameter],
        responses: { "200": success("Plat désactivé", { $ref: "#/components/schemas/Dish" }), ...standardErrors },
      },
    },
    "/menus": {
      get: {
        tags: ["Menus"], summary: "Lister les menus actifs",
        parameters: [...pageParameters, { in: "query", name: "date", schema: { type: "string", format: "date" } }, { in: "query", name: "includeUnpublished", schema: { type: "boolean", default: false } }],
        responses: { "200": success("Menus chargés", pagedData("Menu")), "400": error("Paramètres invalides") },
      },
      post: {
        tags: ["Menus"], summary: "Créer un menu (staff/admin)", security: bearer,
        requestBody: body("MenuInput"),
        responses: { "201": success("Menu créé", { $ref: "#/components/schemas/Menu" }), ...standardErrors },
      },
    },
    "/menus/{id}": {
      get: {
        tags: ["Menus"], summary: "Afficher un menu actif",
        parameters: [idParameter, { in: "query", name: "includeUnpublished", schema: { type: "boolean", default: false } }],
        responses: { "200": success("Menu chargé", { $ref: "#/components/schemas/Menu" }), ...standardErrors },
      },
      patch: {
        tags: ["Menus"], summary: "Modifier un menu (staff/admin)", security: bearer,
        parameters: [idParameter], requestBody: body("MenuUpdate"),
        responses: { "200": success("Menu modifié", { $ref: "#/components/schemas/Menu" }), ...standardErrors },
      },
      delete: {
        tags: ["Menus"], summary: "Désactiver un menu (staff/admin)", security: bearer,
        parameters: [idParameter],
        responses: { "200": success("Menu désactivé", { $ref: "#/components/schemas/Menu" }), ...standardErrors },
      },
    },
    "/time-slots": {
      get: {
        tags: ["Time slots"], summary: "Lister les créneaux actifs",
        parameters: [...pageParameters, { in: "query", name: "date", schema: { type: "string", format: "date" } }, { in: "query", name: "availableOnly", schema: { type: "boolean", default: false } }, { in: "query", name: "includeInactive", schema: { type: "boolean", default: false } }],
        responses: { "200": success("Créneaux chargés", pagedData("TimeSlot")), "400": error("Paramètres invalides") },
      },
      post: {
        tags: ["Time slots"], summary: "Créer un créneau (staff/admin)", security: bearer,
        requestBody: body("TimeSlotInput"),
        responses: { "201": success("Créneau créé", { $ref: "#/components/schemas/TimeSlot" }), ...standardErrors },
      },
    },
    "/time-slots/{id}": {
      get: {
        tags: ["Time slots"], summary: "Afficher un créneau",
        parameters: [idParameter, { in: "query", name: "includeInactive", schema: { type: "boolean", default: false } }],
        responses: { "200": success("Créneau chargé", { $ref: "#/components/schemas/TimeSlot" }), ...standardErrors },
      },
      patch: {
        tags: ["Time slots"], summary: "Modifier un créneau (staff/admin)", security: bearer,
        parameters: [idParameter], requestBody: body("TimeSlotUpdate"),
        responses: { "200": success("Créneau modifié", { $ref: "#/components/schemas/TimeSlot" }), ...standardErrors },
      },
      delete: {
        tags: ["Time slots"], summary: "Désactiver un créneau (staff/admin)", security: bearer,
        parameters: [idParameter],
        responses: { "200": success("Créneau désactivé", { $ref: "#/components/schemas/TimeSlot" }), ...standardErrors },
      },
    },
    "/orders": {
      get: {
        tags: ["Orders"], summary: "Lister ses commandes (étudiant)", security: bearer,
        parameters: [...pageParameters, { in: "query", name: "status", schema: { $ref: "#/components/schemas/OrderStatus" } }],
        responses: { "200": success("Commandes chargées", pagedData("Order")), ...standardErrors },
      },
      post: {
        tags: ["Orders"], summary: "Créer une commande (étudiant)", security: bearer,
        requestBody: body("OrderCreate"),
        responses: { "201": success("Commande créée", { $ref: "#/components/schemas/Order" }), ...standardErrors },
      },
    },
    "/orders/me": {
      get: {
        tags: ["Orders"], summary: "Lister ses commandes (étudiant)", security: bearer,
        parameters: [...pageParameters, { in: "query", name: "status", schema: { $ref: "#/components/schemas/OrderStatus" } }],
        responses: { "200": success("Commandes chargées", pagedData("Order")), ...standardErrors },
      },
    },
    "/orders/{id}": {
      get: {
        tags: ["Orders"], summary: "Afficher une de ses commandes", security: bearer,
        parameters: [idParameter],
        responses: { "200": success("Commande chargée", { $ref: "#/components/schemas/Order" }), ...standardErrors },
      },
    },
    "/orders/{id}/cancel": {
      patch: {
        tags: ["Orders"], summary: "Annuler une commande avant la deadline (étudiant)", security: bearer,
        parameters: [idParameter],
        responses: { "200": success("Commande annulée", { $ref: "#/components/schemas/Order" }), ...standardErrors },
      },
    },
    "/staff/orders": {
      get: {
        tags: ["Staff"], summary: "Lister les commandes (staff/admin)", security: bearer,
        parameters: [...pageParameters, { in: "query", name: "status", schema: { $ref: "#/components/schemas/OrderStatus" } }, { in: "query", name: "date", schema: { type: "string", format: "date" } }, { in: "query", name: "timeSlotId", schema: { type: "string", pattern: "^[a-fA-F0-9]{24}$" } }, { in: "query", name: "search", schema: { type: "string" } }, { in: "query", name: "sort", schema: { type: "string", enum: ["asc", "desc"], default: "desc" } }],
        responses: { "200": success("Commandes chargées", pagedData("Order")), ...standardErrors },
      },
    },
    "/staff/orders/{id}": {
      get: {
        tags: ["Staff"], summary: "Afficher une commande (staff/admin)", security: bearer,
        parameters: [idParameter],
        responses: { "200": success("Commande chargée", { $ref: "#/components/schemas/Order" }), ...standardErrors },
      },
    },
    "/staff/orders/{id}/status": {
      patch: {
        tags: ["Staff"], summary: "Faire avancer le statut d'une commande", security: bearer,
        parameters: [idParameter], requestBody: body("OrderStatusUpdate"),
        responses: { "200": success("Statut mis à jour", { $ref: "#/components/schemas/Order" }), ...standardErrors },
      },
    },
    "/admin/users": {
      get: {
        tags: ["Admin"], summary: "Lister et rechercher les utilisateurs", security: bearer,
        parameters: [...pageParameters, { in: "query", name: "role", schema: { type: "string", enum: ["student", "staff", "admin"] } }, { in: "query", name: "isActive", schema: { type: "boolean" } }, { in: "query", name: "search", schema: { type: "string" } }],
        responses: { "200": success("Utilisateurs chargés", pagedData("User")), ...standardErrors },
      },
    },
    "/admin/users/{id}/role": {
      patch: {
        tags: ["Admin"], summary: "Modifier le rôle d'un utilisateur", security: bearer,
        parameters: [idParameter], requestBody: body("UserRoleUpdate"),
        responses: { "200": success("Rôle mis à jour", { $ref: "#/components/schemas/User" }), ...standardErrors },
      },
    },
    "/admin/users/{id}/status": {
      patch: {
        tags: ["Admin"], summary: "Activer ou désactiver un compte", security: bearer,
        parameters: [idParameter], requestBody: body("UserStatusUpdate"),
        responses: { "200": success("Statut du compte mis à jour", { $ref: "#/components/schemas/User" }), ...standardErrors },
      },
    },
    "/users/me/fcm-token": {
      post: {
        tags: ["Users"], summary: "Enregistrer un token FCM pour cet appareil", security: bearer,
        requestBody: body("FcmTokenRequest"),
        responses: { "200": success("Token enregistré", { type: "object", properties: { registered: { type: "boolean" } } }), ...standardErrors },
      },
      delete: {
        tags: ["Users"], summary: "Supprimer le token FCM de cet appareil", security: bearer,
        requestBody: body("FcmTokenRequest"),
        responses: { "200": success("Token supprimé", { type: "object", properties: { removed: { type: "boolean" } } }), ...standardErrors },
      },
    },
  },
  components: {
    securitySchemes: {
      bearerAuth: { type: "http", scheme: "bearer", bearerFormat: "JWT" },
    },
    schemas: {
      ApiError: {
        type: "object",
        required: ["success", "message", "code"],
        properties: {
          success: { type: "boolean", example: false },
          message: { type: "string" },
          code: { type: "string" },
          errors: { type: "array", items: { type: "object", properties: { field: { type: "string" }, message: { type: "string" } } } },
        },
      },
      UserRole: { type: "string", enum: ["student", "staff", "admin"] },
      OrderStatus: { type: "string", enum: ["received", "preparing", "ready", "collected", "cancelled"] },
      User: {
        type: "object",
        properties: {
          id: { type: "string" }, name: { type: "string" }, email: { type: "string", format: "email" },
          role: { $ref: "#/components/schemas/UserRole" }, isActive: { type: "boolean" },
          phone: { type: "string" }, createdAt: { type: "string", format: "date-time" },
        },
      },
      RegisterRequest: {
        type: "object", required: ["name", "email", "password"],
        properties: { name: { type: "string", minLength: 2, maxLength: 120 }, email: { type: "string", format: "email" }, password: { type: "string", minLength: 8, maxLength: 128 }, phone: { type: "string", maxLength: 30 } },
      },
      LoginRequest: {
        type: "object", required: ["email", "password"],
        properties: { email: { type: "string", format: "email" }, password: { type: "string" } },
      },
      RefreshRequest: { type: "object", required: ["refreshToken"], properties: { refreshToken: { type: "string" } } },
      TokenPair: { type: "object", properties: { accessToken: { type: "string" }, refreshToken: { type: "string" } } },
      AuthResult: {
        allOf: [
          { $ref: "#/components/schemas/TokenPair" },
          { type: "object", properties: { user: { $ref: "#/components/schemas/User" } } },
        ],
      },
      Dish: {
        type: "object",
        properties: {
          id: { type: "string" }, name: { type: "string" }, description: { type: "string" },
          price: { type: "integer", minimum: 0 }, category: { type: "string" }, imageUrl: { type: "string" },
          isAvailable: { type: "boolean" }, createdAt: { type: "string", format: "date-time" }, updatedAt: { type: "string", format: "date-time" },
        },
      },
      DishInput: {
        type: "object", required: ["name", "price"],
        properties: { name: { type: "string" }, description: { type: "string" }, price: { type: "integer", minimum: 0 }, category: { type: "string" }, imageUrl: { type: "string", format: "uri" }, isAvailable: { type: "boolean" } },
      },
      DishUpdate: {
        type: "object", minProperties: 1,
        properties: { name: { type: "string" }, description: { type: "string" }, price: { type: "integer", minimum: 0 }, category: { type: "string" }, imageUrl: { type: "string", format: "uri" }, isAvailable: { type: "boolean" } },
        description: "Un ou plusieurs champs modifiables.",
      },
      Menu: {
        type: "object",
        properties: {
          id: { type: "string" }, date: { type: "string", format: "date" }, title: { type: "string" }, isPublished: { type: "boolean" },
          dishes: { type: "array", items: { $ref: "#/components/schemas/Dish" } },
          isActive: { type: "boolean" }, createdAt: { type: "string", format: "date-time" },
        },
      },
      MenuInput: { type: "object", required: ["date", "dishIds"], properties: { date: { type: "string", format: "date" }, dishIds: { type: "array", items: { type: "string", pattern: "^[a-fA-F0-9]{24}$" } }, title: { type: "string" }, isPublished: { type: "boolean", default: false } } },
      MenuUpdate: { type: "object", minProperties: 1, properties: { date: { type: "string", format: "date" }, dishIds: { type: "array", items: { type: "string" } }, title: { type: "string" }, isPublished: { type: "boolean" }, isActive: { type: "boolean" } } },
      TimeSlot: {
        type: "object",
        properties: {
          id: { type: "string" }, date: { type: "string", format: "date" }, startTime: { type: "string", pattern: "^([01][0-9]|2[0-3]):[0-5][0-9]$" },
          endTime: { type: "string" }, capacity: { type: "integer" }, bookedCount: { type: "integer" },
          isActive: { type: "boolean" }, remaining: { type: "integer", minimum: 0 }, isFull: { type: "boolean" },
        },
      },
      TimeSlotInput: { type: "object", required: ["date", "startTime", "endTime", "capacity"], properties: { date: { type: "string", format: "date" }, startTime: { type: "string" }, endTime: { type: "string" }, capacity: { type: "integer", minimum: 1, maximum: 10000 } } },
      TimeSlotUpdate: { type: "object", properties: { date: { type: "string", format: "date" }, startTime: { type: "string" }, endTime: { type: "string" }, capacity: { type: "integer" }, isActive: { type: "boolean" } } },
      OrderItemInput: { type: "object", required: ["dishId", "quantity"], properties: { dishId: { type: "string" }, quantity: { type: "integer", minimum: 1, maximum: 100 } } },
      OrderCreate: { type: "object", required: ["timeSlotId", "items"], properties: { timeSlotId: { type: "string" }, items: { type: "array", minItems: 1, maxItems: 50, items: { $ref: "#/components/schemas/OrderItemInput" } } } },
      OrderItem: { type: "object", properties: { dishId: { type: "string" }, name: { type: "string" }, unitPrice: { type: "integer" }, quantity: { type: "integer" } } },
      StatusHistory: { type: "object", properties: { status: { $ref: "#/components/schemas/OrderStatus" }, changedAt: { type: "string", format: "date-time" }, changedBy: { type: "string" } } },
      Order: {
        type: "object",
        properties: {
          id: { type: "string" }, orderId: { type: "string" }, studentId: { type: "string" }, student: { $ref: "#/components/schemas/User" },
          timeSlotId: { type: "string" }, timeSlot: { $ref: "#/components/schemas/TimeSlot" },
          items: { type: "array", items: { $ref: "#/components/schemas/OrderItem" } }, totalAmount: { type: "integer" },
          status: { $ref: "#/components/schemas/OrderStatus" }, cancelledAt: { type: "string", format: "date-time", nullable: true }, statusHistory: { type: "array", items: { $ref: "#/components/schemas/StatusHistory" } },
          createdAt: { type: "string", format: "date-time" }, updatedAt: { type: "string", format: "date-time" },
        },
      },
      OrderStatusUpdate: { type: "object", required: ["status"], properties: { status: { type: "string", enum: ["preparing", "ready", "collected"] } } },
      UserRoleUpdate: { type: "object", required: ["role"], properties: { role: { $ref: "#/components/schemas/UserRole" } } },
      UserStatusUpdate: { type: "object", required: ["isActive"], properties: { isActive: { type: "boolean" } } },
      FcmTokenRequest: { type: "object", required: ["token"], properties: { token: { type: "string", minLength: 20, maxLength: 4096 } } },
    },
  },
};
