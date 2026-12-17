import '../entities/contact.dart';
import '../repositories/contact_repository.dart';

class WatchContact {
  const WatchContact(this._repository);

  final ContactRepository _repository;

  Stream<Contact?> call(String id) => _repository.watchContact(id);
}
