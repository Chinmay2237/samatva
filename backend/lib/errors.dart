/// Errors that map cleanly to HTTP responses.
class ApiError implements Exception {
  ApiError(this.status, this.message);

  final int status;
  final String message;

  factory ApiError.badRequest(String message) => ApiError(400, message);
  factory ApiError.unauthorized([String message = 'Please sign in again.']) =>
      ApiError(401, message);
  factory ApiError.forbidden([String message = 'You do not have access.']) =>
      ApiError(403, message);
  factory ApiError.notFound([String message = 'Not found.']) =>
      ApiError(404, message);
  factory ApiError.conflict(String message) => ApiError(409, message);

  @override
  String toString() => 'ApiError($status): $message';
}
