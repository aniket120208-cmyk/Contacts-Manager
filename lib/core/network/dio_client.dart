import 'package:dio/dio.dart';

import '../config/app_config.dart';

abstract final class DioClient {
  static Dio create({String baseUrl = AppConfig.apiBaseUrl}) {
    return Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: const {'Accept': 'application/json'},
        responseType: ResponseType.json,
      ),
    );
  }
}
