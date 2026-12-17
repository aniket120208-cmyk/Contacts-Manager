import '../entities/contact.dart';
import '../entities/contact_draft.dart';
import '../entities/contact_sort.dart';
import '../entities/contacts_page.dart';

abstract interface class ContactRepository {
  Stream<List<Contact>> watchContacts({
    String query = '',
    ContactSort sort = ContactSort.name,
    required int limit,
  });

  Future<List<Contact>> getContacts({
    String query = '',
    ContactSort sort = ContactSort.name,
    required int limit,
  });

  Stream<Contact?> watchContact(String id);

  Future<Contact?> getContact(String id);

  Future<ContactsPage> fetchPage({
    required int limit,
    required int skip,
    String query = '',
  });

  Future<Contact> saveContact({String? id, required ContactDraft draft});

  Future<void> deleteContact(String id);
}
