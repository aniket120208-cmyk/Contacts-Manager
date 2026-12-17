import '../../domain/entities/contact_draft.dart';
import '../models/users_page_dto.dart';

abstract interface class ContactsRemoteDataSource {
  Future<UsersPageDto> fetchUsers({required int limit, required int skip});

  Future<UsersPageDto> searchUsers({
    required String query,
    required int limit,
    required int skip,
  });

  Future<void> createUser(ContactDraft draft);

  Future<void> updateUser({required String remoteId, required ContactDraft draft});

  Future<void> deleteUser(String remoteId);
}
