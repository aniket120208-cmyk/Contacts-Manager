import '../../core/error/app_exception.dart';
import '../entities/contact.dart';
import '../entities/contact_draft.dart';
import '../repositories/contact_repository.dart';
import '../validation/contact_validators.dart';

class SaveContact {
  const SaveContact(this._repository);

  final ContactRepository _repository;

  Future<Contact> call({String? id, required ContactDraft draft}) {
    final normalized = draft.normalized();
    final errors = <String, String>{};
    final firstNameError = ContactValidators.firstName(normalized.firstName);
    if (firstNameError != null) errors['firstName'] = firstNameError;
    final emailError = ContactValidators.email(normalized.email);
    if (emailError != null) errors['email'] = emailError;
    final phoneError = ContactValidators.phone(normalized.phone);
    if (phoneError != null) errors['phone'] = phoneError;
    if (errors.isNotEmpty) {
      throw ValidationException(errors);
    }
    return _repository.saveContact(id: id, draft: normalized);
  }
}
