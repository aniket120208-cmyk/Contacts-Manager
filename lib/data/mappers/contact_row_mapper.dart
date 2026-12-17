import '../../domain/entities/contact.dart';
import '../local/app_database.dart';

extension ContactRowMapper on ContactRow {
  Contact toDomain() {
    return Contact(
      id: id,
      remoteId: remoteId,
      firstName: firstName,
      lastName: lastName,
      email: email,
      phone: phone,
      imageUrl: imageUrl,
      company: company,
      jobTitle: jobTitle,
      department: department,
      addressLine: addressLine,
      city: city,
      state: state,
      postalCode: postalCode,
      country: country,
      age: age,
      gender: gender,
      birthDate: birthDate,
      syncStatus: syncStatus,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

ContactRow contactRowFromDomain(Contact contact) {
  final now = DateTime.now();
  return ContactRow(
    id: contact.id,
    remoteId: contact.remoteId,
    firstName: contact.firstName,
    lastName: contact.lastName,
    email: contact.email,
    phone: contact.phone,
    imageUrl: contact.imageUrl,
    company: contact.company,
    jobTitle: contact.jobTitle,
    department: contact.department,
    addressLine: contact.addressLine,
    city: contact.city,
    state: contact.state,
    postalCode: contact.postalCode,
    country: contact.country,
    age: contact.age,
    gender: contact.gender,
    birthDate: contact.birthDate,
    syncStatus: contact.syncStatus,
    isDeleted: false,
    createdAt: contact.createdAt ?? now,
    updatedAt: contact.updatedAt ?? now,
  );
}
