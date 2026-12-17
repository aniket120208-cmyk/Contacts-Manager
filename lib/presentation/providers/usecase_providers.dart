import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/usecases/delete_contact.dart';
import '../../domain/usecases/fetch_contacts_page.dart';
import '../../domain/usecases/get_contact.dart';
import '../../domain/usecases/get_contacts.dart';
import '../../domain/usecases/retry_all_mutations.dart';
import '../../domain/usecases/retry_mutation.dart';
import '../../domain/usecases/save_contact.dart';
import '../../domain/usecases/sync_now.dart';
import '../../domain/usecases/watch_contact.dart';
import '../../domain/usecases/watch_contacts.dart';
import '../../domain/usecases/watch_sync_queue.dart';
import 'app_providers.dart';

final watchContactsProvider = Provider<WatchContacts>(
  (ref) => WatchContacts(ref.watch(contactRepositoryProvider)),
);

final getContactsProvider = Provider<GetContacts>(
  (ref) => GetContacts(ref.watch(contactRepositoryProvider)),
);

final fetchContactsPageProvider = Provider<FetchContactsPage>(
  (ref) => FetchContactsPage(ref.watch(contactRepositoryProvider)),
);

final getContactProvider = Provider<GetContact>(
  (ref) => GetContact(ref.watch(contactRepositoryProvider)),
);

final watchContactProvider = Provider<WatchContact>(
  (ref) => WatchContact(ref.watch(contactRepositoryProvider)),
);

final saveContactProvider = Provider<SaveContact>(
  (ref) => SaveContact(ref.watch(contactRepositoryProvider)),
);

final deleteContactProvider = Provider<DeleteContact>(
  (ref) => DeleteContact(ref.watch(contactRepositoryProvider)),
);

final watchSyncQueueProvider = Provider<WatchSyncQueue>(
  (ref) => WatchSyncQueue(ref.watch(syncRepositoryProvider)),
);

final retryMutationProvider = Provider<RetryMutation>(
  (ref) => RetryMutation(ref.watch(syncRepositoryProvider)),
);

final retryAllMutationsProvider = Provider<RetryAllMutations>(
  (ref) => RetryAllMutations(ref.watch(syncRepositoryProvider)),
);

final syncNowProvider = Provider<SyncNow>(
  (ref) => SyncNow(ref.watch(syncRepositoryProvider)),
);
