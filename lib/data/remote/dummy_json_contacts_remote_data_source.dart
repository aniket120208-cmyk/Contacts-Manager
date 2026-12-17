import 'package:dio/dio.dart';

import '../../core/error/app_exception.dart';
import '../../core/network/dio_error_mapper.dart';
import '../../domain/entities/contact_draft.dart';
import '../models/users_page_dto.dart';
import 'contacts_remote_data_source.dart';

class DummyJsonContactsRemoteDataSource implements ContactsRemoteDataSource {
  DummyJsonContactsRemoteDataSource(this._dio);

  final Dio _dio;

  @override
  Future<UsersPageDto> fetchUsers({required int limit, required int skip}) async {
    final json = await _get('/users', {'limit': limit, 'skip': skip});
    return _parsePage(json);
  }

  @override
  Future<UsersPageDto> searchUsers({
    required String query,
    required int limit,
    required int skip,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return fetchUsers(limit: limit, skip: skip);
    final json = await _get('/users/search', {
      'q': trimmed,
      'limit': limit,
      'skip': skip,
    });
    return _parsePage(json);
  }

  @override
  Future<void> createUser(ContactDraft draft) async {
    await _send(() => _dio.post<dynamic>('/users/add', data: draft.toJson()));
  }

  @override
  Future<void> updateUser({
    required String remoteId,
    required ContactDraft draft,
  }) async {
    await _send(() => _dio.put<dynamic>('/users/$remoteId', data: draft.toJson()));
  }

  @override
  Future<void> deleteUser(String remoteId) async {
    await _send(() => _dio.delete<dynamic>('/users/$remoteId'));
  }

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, dynamic> query,
  ) async {
    final data = await _send(
      () => _dio.get<dynamic>(path, queryParameters: query),
    );
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ParseException();
  }

  Future<Object?> _send(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data;
    } on DioException catch (error) {
      throw mapDioException(error);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const UnknownException();
    }
  }

  UsersPageDto _parsePage(Map<String, dynamic> json) {
    try {
      return UsersPageDto.fromJson(json);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const ParseException();
    }
  }
}
