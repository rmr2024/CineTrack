class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic originalError;

  ApiException({
    required this.message,
    this.statusCode,
    this.originalError,
  });

  @override
  String toString() => 'ApiException($statusCode): $message';

  factory ApiException.fromStatusCode(int statusCode, [String? message]) {
    switch (statusCode) {
      case 401:
        return ApiException(message: message ?? 'Unauthorized — check API key', statusCode: statusCode);
      case 404:
        return ApiException(message: message ?? 'Resource not found', statusCode: statusCode);
      case 429:
        return ApiException(message: message ?? 'Rate limit exceeded', statusCode: statusCode);
      case 500:
        return ApiException(message: message ?? 'Server error', statusCode: statusCode);
      default:
        return ApiException(message: message ?? 'HTTP Error $statusCode', statusCode: statusCode);
    }
  }

  factory ApiException.network() => ApiException(message: 'No internet connection');
  factory ApiException.timeout() => ApiException(message: 'Request timed out');
  factory ApiException.unknown([String? msg]) => ApiException(message: msg ?? 'An unexpected error occurred');
}
