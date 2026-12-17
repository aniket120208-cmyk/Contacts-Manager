import 'package:freezed_annotation/freezed_annotation.dart';

part 'contact_draft.freezed.dart';
part 'contact_draft.g.dart';

@freezed
abstract class ContactDraft with _$ContactDraft {
  const ContactDraft._();

  const factory ContactDraft({
    @Default('') String firstName,
    @Default('') String lastName,
    @Default('') String email,
    @Default('') String phone,
    String? company,
    String? jobTitle,
    String? department,
    String? addressLine,
    String? city,
    String? state,
    String? postalCode,
    String? country,
  }) = _ContactDraft;

  factory ContactDraft.fromJson(Map<String, dynamic> json) =>
      _$ContactDraftFromJson(json);

  ContactDraft normalized() {
    String? clean(String? value) {
      final trimmed = value?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    }

    return copyWith(
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      company: clean(company),
      jobTitle: clean(jobTitle),
      department: clean(department),
      addressLine: clean(addressLine),
      city: clean(city),
      state: clean(state),
      postalCode: clean(postalCode),
      country: clean(country),
    );
  }
}
