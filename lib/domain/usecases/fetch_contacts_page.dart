import '../entities/contacts_page.dart';
import '../repositories/contact_repository.dart';

class FetchContactsPage {
  const FetchContactsPage(this._repository);

  final ContactRepository _repository;

  Future<ContactsPage> call({
    required int limit,
    required int skip,
    String query = '',
  }) {
    return _repository.fetchPage(limit: limit, skip: skip, query: query);
  }
}
