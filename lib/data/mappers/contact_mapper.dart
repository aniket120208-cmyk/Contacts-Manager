import '../../core/error/app_exception.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/contact_draft.dart';
import '../models/contact_dto.dart';

abstract final class ContactMapper {
  static Contact fromDto(ContactDto dto, {DateTime? now}) {
    final id = dto.id;
    if (id == null || id <= 0) {
      throw const ParseException('A contact arrived without a valid id.');
    }
    final timestamp = now ?? DateTime.now();
    String? clean(String? value) {
      final trimmed = value?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }

    return Contact(
      id: id.toString(),
      remoteId: id.toString(),
      firstName: dto.firstName?.trim() ?? '',
      lastName: dto.lastName?.trim() ?? '',
      email: dto.email?.trim() ?? '',
      phone: dto.phone?.trim() ?? '',
      imageUrl: clean(dto.image),
      company: clean(dto.company?.name),
      jobTitle: clean(dto.company?.title),
      department: clean(dto.company?.department),
      addressLine: clean(dto.address?.address),
      city: clean(dto.address?.city),
      state: clean(dto.address?.state),
      postalCode: clean(dto.address?.postalCode),
      country: clean(dto.address?.country),
      age: dto.age,
      gender: clean(dto.gender),
      birthDate: clean(dto.birthDate),
      createdAt: timestamp,
      updatedAt: timestamp,
    );
  }

  static ContactDraft draftFromContact(Contact contact) {
    return ContactDraft(
      firstName: contact.firstName,
      lastName: contact.lastName,
      email: contact.email,
      phone: contact.phone,
      company: contact.company,
      jobTitle: contact.jobTitle,
      department: contact.department,
      addressLine: contact.addressLine,
      city: contact.city,
      state: contact.state,
      postalCode: contact.postalCode,
      country: contact.country,
    );
  }
}
