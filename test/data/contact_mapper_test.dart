import 'package:contacts_manager/core/error/app_exception.dart';
import 'package:contacts_manager/data/mappers/contact_mapper.dart';
import 'package:contacts_manager/data/models/contact_dto.dart';
import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:contacts_manager/domain/entities/contact_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('maps a complete DTO into a domain contact', () {
    final now = DateTime(2026, 1, 1);
    final contact = ContactMapper.fromDto(
      const ContactDto(
        id: 7,
        firstName: ' Emily ',
        lastName: 'Johnson',
        email: 'emily@x.dummyjson.com',
        phone: '+81 965-431-3024',
        image: 'https://dummyjson.com/icon/emilys/128',
        age: 29,
        gender: 'female',
        birthDate: '1996-5-30',
        company: CompanyDto(
          name: 'Orbit Labs',
          department: 'Engineering',
          title: 'Sales Manager',
        ),
        address: AddressDto(
          address: '626 Main Street',
          city: 'Phoenix',
          state: 'Mississippi',
          postalCode: '29112',
          country: 'United States',
        ),
      ),
      now: now,
    );

    expect(contact.id, '7');
    expect(contact.remoteId, '7');
    expect(contact.firstName, 'Emily');
    expect(contact.fullName, 'Emily Johnson');
    expect(contact.initials, 'EJ');
    expect(contact.companyLine, 'Sales Manager · Orbit Labs');
    expect(contact.location, 'Phoenix, Mississippi, United States');
    expect(contact.addressLine, '626 Main Street');
    expect(contact.postalCode, '29112');
    expect(contact.age, 29);
    expect(contact.syncStatus.name, 'synced');
    expect(contact.createdAt, now);
  });

  test('handles missing and empty fields gracefully', () {
    final contact = ContactMapper.fromDto(
      const ContactDto(id: 9, firstName: '  ', lastName: null, email: null),
      now: DateTime(2026, 1, 1),
    );

    expect(contact.fullName, 'Unnamed contact');
    expect(contact.initials, '?');
    expect(contact.email, '');
    expect(contact.phone, '');
    expect(contact.imageUrl, isNull);
    expect(contact.company, isNull);
    expect(contact.location, '');
    expect(contact.companyLine, isNull);
  });

  test('falls back to email initial when name is missing', () {
    final contact = ContactMapper.fromDto(
      const ContactDto(id: 10, email: 'zoe@orbit.dev'),
    );

    expect(contact.initials, 'Z');
  });

  test('throws ParseException when the id is missing or invalid', () {
    expect(() => ContactMapper.fromDto(const ContactDto(id: null)), throwsA(isA<ParseException>()));
    expect(() => ContactMapper.fromDto(const ContactDto(id: 0)), throwsA(isA<ParseException>()));
    expect(() => ContactMapper.fromDto(const ContactDto(id: -4)), throwsA(isA<ParseException>()));
  });

  test('parses a users page and tolerates missing optional data', () {
    final page = UsersPageDto.fromJson({
      'users': [
        {
          'id': 1,
          'firstName': 'Emily',
          'lastName': 'Johnson',
          'email': 'emily@x.dummyjson.com',
          'phone': '+81 965-431-3024',
          'company': {'name': 'Orbit', 'title': 'Engineer'},
          'address': {'city': 'Phoenix', 'country': 'United States'},
        },
        {'id': 2},
      ],
      'total': 208,
      'skip': 0,
      'limit': 20,
    });

    expect(page.users, hasLength(2));
    expect(page.total, 208);
    final second = ContactMapper.fromDto(page.users[1]);
    expect(second.fullName, 'Unnamed contact');
  });

  test('ContactDraft JSON round-trips', () {
    const draft = ContactDraft(
      firstName: 'Ada',
      lastName: 'Lovelace',
      email: 'ada@orbit.dev',
      phone: '+44 20 7946 0958',
      city: 'London',
    );

    final restored = ContactDraft.fromJson(draft.toJson());

    expect(restored, draft);
  });
}
