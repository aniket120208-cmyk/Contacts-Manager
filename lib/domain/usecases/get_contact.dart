import '../entities/contact.dart';
import '../repositories/contact_repository.dart';

class GetContact {
  const GetContact(this._repository);

  final ContactRepository _repository;

  Future<Contact?> call(String id) => _repository.getContact(id);
}
