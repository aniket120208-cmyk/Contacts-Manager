import '../entities/contact.dart';
import '../entities/contact_sort.dart';
import '../repositories/contact_repository.dart';

class GetContacts {
  const GetContacts(this._repository);

  final ContactRepository _repository;

  Future<List<Contact>> call({
    String query = '',
    ContactSort sort = ContactSort.name,
    required int limit,
  }) {
    return _repository.getContacts(query: query, sort: sort, limit: limit);
  }
}
