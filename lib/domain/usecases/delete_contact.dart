import '../repositories/contact_repository.dart';

class DeleteContact {
  const DeleteContact(this._repository);

  final ContactRepository _repository;

  Future<void> call(String id) => _repository.deleteContact(id);
}
