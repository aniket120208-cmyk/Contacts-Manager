import 'dart:io';

import 'package:dio/dio.dart';

import '../error/app_exception.dart';

AppException mapDioException(DioException error) {
  switch (error.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return const RequestTimeoutException();
    case DioExceptionType.connectionError:
      return const NetworkException();
    case DioExceptionType.badCertificate:
      return const NetworkException('A secure connection could not be established.');
    case DioExceptionType.cancel:
      return const UnknownException('The request was cancelled.');
    case DioExceptionType.badResponse:
      final status = error.response?.statusCode;
      final serverMessage = _extractMessage(error.response?.data);
      if (status != null && status >= 500) {
        return ServerException(status, serverMessage);
      }
      if (status != null) {
        return ApiException(status, serverMessage);
      }
      return const UnknownException();
    case DioExceptionType.unknown:
      if (error.error is SocketException ||
          error.error is HandshakeException ||
          error.error is HttpException) {
        return const NetworkException();
      }
      return const UnknownException();
  }
}

String? _extractMessage(Object? data) {
  if (data is Map) {
    final message = data['message'];
    if (message is String && message.trim().isNotEmpty) return message.trim();
  }
  return null;
}
