/// Exception thrown for every failed API call.
///
/// [message] is safe to display to the user in Arabic/English mix used by the
/// app, and [errors] keeps Laravel's field-level validation messages.
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.errors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;

  bool get isUnauthorized => statusCode == 401;

  bool get isNetworkIssue => statusCode == null;

  /// First validation error for a field, or null.
  String? firstErrorFor(String field) {
    final list = errors[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}