import 'package:freezed_annotation/freezed_annotation.dart';

import 'sync_status.dart';

part 'contact.freezed.dart';

@freezed
abstract class Contact with _$Contact {
  const Contact._();

  const factory Contact({
    required String id,
    String? remoteId,
    @Default('') String firstName,
    @Default('') String lastName,
    @Default('') String email,
    @Default('') String phone,
    String? imageUrl,
    String? company,
    String? jobTitle,
    String? department,
    String? addressLine,
    String? city,
    String? state,
    String? postalCode,
    String? country,
    int? age,
    String? gender,
    String? birthDate,
    @Default(ContactSyncStatus.synced) ContactSyncStatus syncStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Contact;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? 'Unnamed contact' : name;
  }

  String get initials {
    final first = firstName.trim();
    final last = lastName.trim();
    final buffer = StringBuffer();
    if (first.isNotEmpty) buffer.write(first[0]);
    if (last.isNotEmpty) buffer.write(last[0]);
    final result = buffer.toString().toUpperCase();
    if (result.isNotEmpty) return result;
    final cleaned = email.trim();
    if (cleaned.isNotEmpty) return cleaned[0].toUpperCase();
    return '?';
  }

  String get location {
    final parts = [city, state, country]
        .where((part) => part != null && part.trim().isNotEmpty)
        .map((part) => part!.trim());
    return parts.join(', ');
  }

  String? get companyLine {
    final name = company?.trim();
    final title = jobTitle?.trim();
    final hasName = name != null && name.isNotEmpty;
    final hasTitle = title != null && title.isNotEmpty;
    if (hasTitle && hasName) return '$title · $name';
    if (hasTitle) return title;
    if (hasName) return name;
    return null;
  }

  bool get isLocalOnly => remoteId == null;
}
