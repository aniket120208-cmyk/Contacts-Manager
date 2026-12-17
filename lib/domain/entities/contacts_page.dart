import 'package:freezed_annotation/freezed_annotation.dart';

part 'contacts_page.freezed.dart';

@freezed
abstract class ContactsPage with _$ContactsPage {
  const factory ContactsPage({
    required int received,
    required int total,
    required int nextSkip,
    required bool hasMore,
  }) = _ContactsPage;
}
