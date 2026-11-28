export class ApiError extends Error {
  constructor(
    public statusCode: number,
    message: string,
    public code: string = "ERROR",
    public details?: unknown
  ) {
    super(message);
    Object.setPrototypeOf(this, ApiError.prototype);
  }

  static badRequest(msg = "Requete invalide", code = "BAD_REQUEST", details?: unknown) {
    return new ApiError(400, msg, code, details);
  }
  static unauthorized(msg = "Non authentifie", code = "UNAUTHORIZED") {
    return new ApiError(401, msg, code);
  }
  static forbidden(msg = "Acces refuse", code = "FORBIDDEN") {
    return new ApiError(403, msg, code);
  }
  static notFound(msg = "Ressource introuvable", code = "NOT_FOUND") {
    return new ApiError(404, msg, code);
  }
  static conflict(msg = "Conflit", code = "CONFLICT") {
    return new ApiError(409, msg, code);
  }
}
