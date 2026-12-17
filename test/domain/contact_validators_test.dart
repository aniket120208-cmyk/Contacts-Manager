import 'package:contacts_manager/domain/entities/contact_draft.dart';
import 'package:contacts_manager/domain/validation/contact_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ContactValidators.firstName', () {
    test('rejects empty and whitespace-only names', () {
      expect(ContactValidators.firstName(null), isNotNull);
      expect(ContactValidators.firstName(''), isNotNull);
      expect(ContactValidators.firstName('   '), isNotNull);
    });

    test('accepts regular and unicode names', () {
      expect(ContactValidators.firstName('Ada'), isNull);
      expect(ContactValidators.firstName('  José  '), isNull);
      expect(ContactValidators.firstName('محمد'), isNull);
    });
  });

  group('ContactValidators.email', () {
    test('rejects empty and malformed emails', () {
      expect(ContactValidators.email(null), isNotNull);
      expect(ContactValidators.email(''), isNotNull);
      expect(ContactValidators.email('plainaddress'), isNotNull);
      expect(ContactValidators.email('missing@domain'), isNotNull);
      expect(ContactValidators.email('two@@at.com'), isNotNull);
      expect(ContactValidators.email('spaces in@mail.com'), isNotNull);
    });

    test('accepts common email formats', () {
      expect(ContactValidators.email('emily.johnson@x.dummyjson.com'), isNull);
      expect(ContactValidators.email('  user+tag@orbit.dev  '), isNull);
    });
  });

  group('ContactValidators.phone', () {
    test('rejects empty, letters and impossible digit counts', () {
      expect(ContactValidators.phone(null), isNotNull);
      expect(ContactValidators.phone(''), isNotNull);
      expect(ContactValidators.phone('call me maybe'), isNotNull);
      expect(ContactValidators.phone('12345'), isNotNull);
      expect(ContactValidators.phone('1234567890123456'), isNotNull);
      expect(ContactValidators.phone('++1 555 123 4567'), isNotNull);
    });

    test('accepts international formats', () {
      expect(ContactValidators.phone('+81 965-431-3024'), isNull);
      expect(ContactValidators.phone('(555) 123-4567'), isNull);
      expect(ContactValidators.phone('5551234567'), isNull);
      expect(ContactValidators.phone('+44 (0)20 7946 0958'), isNull);
    });
  });

  group('ContactDraft.normalized', () {
    test('trims values and converts blank optionals to null', () {
      const draft = ContactDraft(
        firstName: '  Ada ',
        lastName: ' Lovelace ',
        email: ' ada@orbit.dev ',
        phone: ' +44 20 7946 0958 ',
        company: '   ',
        city: ' London ',
        country: '',
      );

      final normalized = draft.normalized();

      expect(normalized.firstName, 'Ada');
      expect(normalized.lastName, 'Lovelace');
      expect(normalized.email, 'ada@orbit.dev');
      expect(normalized.phone, '+44 20 7946 0958');
      expect(normalized.company, isNull);
      expect(normalized.city, 'London');
      expect(normalized.country, isNull);
    });
  });
}
