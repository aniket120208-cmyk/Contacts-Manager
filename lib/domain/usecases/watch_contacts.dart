import '../entities/contact.dart';
import '../entities/contact_sort.dart';
import '../repositories/contact_repository.dart';

class WatchContacts {
  const WatchContacts(this._repository);

  final ContactRepository _repository;

  Stream<List<Contact>> call({
    String query = '',
    ContactSort sort = ContactSort.name,
    required int limit,
  }) {
    return _repository.watchContacts(query: query, sort: sort, limit: limit);
  }
}
