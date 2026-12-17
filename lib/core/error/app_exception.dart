sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

final class NetworkException extends AppException {
  const NetworkException([
    super.message = 'No internet connection. Check your network and try again.',
  ]);
}

final class RequestTimeoutException extends AppException {
  const RequestTimeoutException([
    super.message = 'The request timed out. Please try again.',
  ]);
}

final class ServerException extends AppException {
  const ServerException(this.statusCode, [String? message])
    : super(message ?? 'The server ran into a problem. Please try again.');

  final int? statusCode;
}

final class ApiException extends AppException {
  const ApiException(this.statusCode, [String? message])
    : super(message ?? 'The request could not be completed.');

  final int statusCode;
}

final class ParseException extends AppException {
  const ParseException([
    super.message = 'We received an unexpected response from the server.',
  ]);
}

final class NotFoundException extends AppException {
  const NotFoundException([super.message = 'That contact could not be found.']);
}

final class ValidationException extends AppException {
  const ValidationException(this.fieldErrors)
    : super('Please fix the highlighted fields.');

  final Map<String, String> fieldErrors;
}

final class UnknownException extends AppException {
  const UnknownException([
    super.message = 'Something went wrong. Please try again.',
  ]);
}
