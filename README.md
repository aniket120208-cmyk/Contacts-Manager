# Orbit Contacts

**Your people, always in sync.**

An offline-first Contacts Manager built with Flutter for the Flutter Developer take-home assignment. Orbit keeps a local, reactive SQLite database as the single source of truth: the UI only ever reads local data, every edit lands on the device first, and a durable sync queue pushes changes to [DummyJSON](https://dummyjson.com/docs/users) when the network is available.

[![CI](https://github.com/aniket120208-cmyk/Contacts-Manager/actions/workflows/ci.yml/badge.svg)](https://github.com/aniket120208-cmyk/Contacts-Manager/actions/workflows/ci.yml)

---

## Table of contents

- [Demo](#demo)
- [Feature tour](#feature-tour)
- [Tech stack and exact versions](#tech-stack-and-exact-versions)
- [Setup and run](#setup-and-run)
- [Architecture](#architecture)
- [State management: why Riverpod](#state-management-why-riverpod)
- [Local database: why Drift](#local-database-why-drift)
- [Offline-first data flow and sync queue](#offline-first-data-flow-and-sync-queue)
- [Conflict, ordering and concurrency handling](#conflict-ordering-and-concurrency-handling)
- [Edge cases and how they are handled](#edge-cases-and-how-they-are-handled)
- [Testing](#testing)
- [CI](#ci)
- [Completed, skipped and known issues](#completed-skipped-and-known-issues)
- [Assumptions](#assumptions)
- [Design and branding](#design-and-branding)

---

## Demo

| Item | Where |
| --- | --- |
| Debug APK (Android) | [GitHub Release `v1.0.0`](https://github.com/aniket120208-cmyk/Contacts-Manager/releases/download/v1.0.0/app-debug.apk) |
| Screen recording (88 s walkthrough, 720×1600) | [`demo/orbit-contacts-demo.mp4`](demo/orbit-contacts-demo.mp4) · [release asset](https://github.com/aniket120208-cmyk/Contacts-Manager/releases/download/v1.0.0/orbit-contacts-demo.mp4) |
| Screenshots | [`docs/screenshots/`](docs/screenshots/) |

All screenshots and the recording were captured on the Android 16 (API 36) emulator running the debug APK.

The recording walks through: paginated list scrolling (20 → 40 contacts loaded), debounced search ("emily" → 2 matches), clearing search, switching sort to city and back to name, opening a profile and scrolling its sections, turning on airplane mode (offline banner), creating **Maya Patel** while offline (snackbar, "1 pending" badge), the Sync centre pending card, turning airplane mode off and watching the queue flush automatically into "All caught up", editing Maya to add a company, and deleting her with confirmation, optimistic removal and the "Maya Patel deleted" snackbar.

Screenshots:

| Home (light) | Home (dark) | Detail | Sync centre |
| --- | --- | --- | --- |
| ![Home light](docs/screenshots/home_light.png) | ![Home dark](docs/screenshots/home_dark.png) | ![Detail](docs/screenshots/detail.png) | ![Sync centre](docs/screenshots/sync_center.png) |

| Form validation | Search | Empty / offline state |
| --- | --- | --- |
| ![Form](docs/screenshots/form.png) | ![Search](docs/screenshots/search.png) | ![Offline](docs/screenshots/offline.png) |

---

## Feature tour

- **Paginated list** from `GET /users?limit=20&skip=…` with infinite scroll, a loading footer, explicit "Load more" fallback, and an end-of-list marker. Each row shows avatar, full name, email and phone, with graceful placeholders when fields are missing.
- **Pull to refresh** resyncs the first page and flushes the sync queue; local dirty rows are never clobbered.
- **Explicit screen states**: skeleton while the first page loads, loaded list, empty cache, empty search, offline search fallback, error with retry, and missing-contact not-found states.
- **Debounced search (350 ms)** by name or email. Online it queries `/users/search`; when offline (or on network failure) it falls back to the local Drift database and clearly labels the results as offline matches. A response generation guard drops stale responses from older queries.
- **Sort options**: by name or by city (both executed in SQL; city sort puts contacts without a city last). The choice is remembered while the home screen stays alive.
- **Contact detail**: hero card, sync status card with shortcut to the sync centre, reach-out rows (tap to copy email/phone), work, address and about sections; missing sections are hidden instead of showing blanks.
- **Create / edit form** with inline validation (name required, valid email, valid phone with 7–15 digits and allowed characters), responsive two-column ↔ single-column layout, prefill for edits, saving spinner and a double-tap guard.
- **Delete with confirmation dialog**, optimistic soft-delete (tombstone) and queued remote delete.
- **Offline-first mutations** with per-row sync status (`synced` / `pending` / `failed`), a sync centre listing every queued change with attempt counts, next retry time, last error and manual retry, plus "Retry all failed" and "Sync now".
- **Automatic sync**: the queue flushes on every local write, on app start, when connectivity returns (offline → online edge), and on an exponential-backoff timer. Permanent failures surface as an in-app snackbar with a shortcut to the sync centre and as a banner with a "Review" action on the home screen.
- **Themes**: full light and dark Material 3 themes with custom design tokens; the choice is persisted in `SharedPreferences`.
- **Accessibility and responsiveness**: semantic labels on icon buttons, large tap targets, layouts verified at 320 px width with 1.8× text scale and in landscape, ellipsis for very long names/emails and unusual characters/emoji.
- **Branding**: custom orbit + person logo rendered from code, launcher icons, adaptive Android icon, splash screens, and bundled Sora / Plus Jakarta Sans fonts (SIL OFL, licenses included in `assets/fonts/`).

---

## Tech stack and exact versions

**Toolchain used to build and verify this project**

| Tool | Version |
| --- | --- |
| Flutter | **3.47.5** (stable channel, framework revision `6a19cca564`) |
| Dart | **3.13.4** |
| Android SDK | 36.1.0 (platform android-37.0, build-tools 36.1.0), JDK 21 |
| Target platform for deliverables | Android (emulator `jarvis`), also compiles for Web/Windows/iOS/macOS/Linux project scaffolding |

**Runtime dependencies** (`pubspec.yaml`)

| Package | Version | Why |
| --- | --- | --- |
| `flutter_riverpod` | 3.5.0 | Dependency injection + state management without globals |
| `drift` + `drift_flutter` | 2.36.0 / 0.3.1 | Typed SQLite database with reactive streams |
| `dio` | 5.11.1 | HTTP client with timeouts and typed error mapping |
| `connectivity_plus` | 7.3.2 | Connectivity stream to trigger queue flushes |
| `freezed_annotation` + `json_annotation` | 3.1.0 / 4.12.0 | Immutable entities, unions and JSON |
| `go_router` | 18.2.1 | Declarative routing and deep-linkable routes |
| `shared_preferences` | 2.5.6 | Persisting only the theme preference |
| `cupertino_icons` | 1.0.8 | Standard icon font |

**Dev dependencies**: `build_runner` 2.17.2, `drift_dev` 2.36.0, `freezed` 4.0.3, `json_serializable` 6.15.2, `mocktail` 1.0.5, `flutter_lints` 6.0.0, `flutter_test`, `flutter_launcher_icons` 0.14.4, `flutter_native_splash` 2.4.8.

---

## Setup and run

Requirements: Flutter **3.47.5** with Dart 3.13.4 on the `stable` channel. No API keys or `.env` files are needed — the app talks to the public DummyJSON API.

```bash
flutter --version          # Flutter 3.47.5, Dart 3.13.4
flutter pub get
flutter run                # pick an Android emulator/device, or Chrome/Windows
```

Build a debug APK:

```bash
flutter build apk --debug
# output: build/app/outputs/flutter-apk/app-debug.apk
```

Regenerate generated code (Drift / Freezed / JSON) if you change annotated models:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Regenerate brand raster assets (logo is drawn in code):

```bash
flutter test tool/render_branding_test.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

Android manifest includes `INTERNET` and `ACCESS_NETWORK_STATE`. Application ID / namespace: `com.orbitcontacts.app`. App label: **Orbit Contacts**.

**Run tests** (single documented command):

```bash
flutter test --coverage
```

`flutter test` alone is equivalent without coverage. Static analysis: `flutter analyze`.

---

## Architecture

Clean layered architecture with a strict dependency rule: **presentation → domain ← data**. The domain layer has no Flutter, Drift, Dio or Riverpod imports; the UI never touches a remote data source or even the repository implementations.

```mermaid
flowchart TD
  subgraph Presentation
    Screens[Screens and widgets] --> Providers[Riverpod providers / Notifiers]
  end

  subgraph Domain
    Providers --> UseCases[Use cases]
    UseCases --> Contracts[ContactRepository / SyncRepository contracts]
    UseCases --> Entities[Entities and validators]
  end

  subgraph Data
    Impls[ContactRepositoryImpl / SyncRepositoryImpl] -. implements .-> Contracts
    Impls --> DAO[ContactDao]
    Impls --> Remote[ContactsRemoteDataSource]
    Engine[SyncEngine] --> DAO
    Engine --> Remote
    Engine --> Conn[ConnectivityService]
    Impls -. onMutationQueued .-> Engine
  end

  DAO --> DB[(Drift / SQLite)]
  Remote --> API[[dummyjson.com/users]]
  Conn --> OS[connectivity_plus]
  DB -- reactive streams --> Providers
  Engine -- SyncEvent stream --> Providers
```

**Reading data** (single direction):

```mermaid
sequenceDiagram
  participant UI as ContactsListScreen
  participant C as ContactsListController
  participant DB as Drift (SQLite)
  participant R as ContactRepositoryImpl
  participant API as DummyJSON

  UI->>C: watches contactsListControllerProvider
  C->>DB: watchVisibleRows(query, sort, limit)
  C->>R: fetchPage(limit, skip)
  R->>API: GET /users?limit&skip
  API-->>R: users + total
  R->>DB: upsertRemoteContacts (skips dirty/tombstoned rows)
  DB-->>C: stream emits rows
  C-->>UI: new state (contacts)
```

**Writing data offline-first**:

```mermaid
sequenceDiagram
  participant F as ContactFormScreen
  participant R as ContactRepositoryImpl
  participant DB as Drift (SQLite)
  participant E as SyncEngine
  participant API as DummyJSON

  F->>R: saveContact(id, draft)
  R->>DB: transaction: update contact + upsert pending mutation
  R-->>F: return immediately (optimistic)
  R->>E: onMutationQueued() -> flush()
  alt online
    E->>API: POST /users/add or PUT /users/{id}
    API-->>E: 2xx
    E->>DB: completeMutation (revision check) -> synced
  else offline or network error
    E->>DB: keep mutation pending, schedule backoff retry
  end
  DB-->>F: reactive sync status pill updates
```

**Layer map**

| Layer | Location | Contents |
| --- | --- | --- |
| Presentation | `lib/presentation/`, `lib/app/`, `lib/core/theme/`, `lib/core/widgets/` | Screens (`contacts_list`, `contact_detail`, `contact_form`, `sync_center`), Riverpod Notifiers/providers, widgets, router (`go_router`), design tokens, shared brand widgets |
| Domain | `lib/domain/` | Freezed entities (`Contact`, `ContactDraft`, `PendingMutation`, `SyncQueueItem`, `ContactsPage`), enums, validators, repository interfaces (`ContactRepository`, `SyncRepository`), 11 single-purpose use cases |
| Data | `lib/data/` | Drift database (`AppDatabase`, `ContactDao`), Freezed DTOs, mappers, Dio remote data source, `ContactRepositoryImpl`, `SyncRepositoryImpl`, `SyncEngine` |
| Core | `lib/core/` | Config (`AppConfig`, `SyncConfig`), `AppException` hierarchy, `DioClient` + error mapper, `ConnectivityService`, theme, widgets |

**Dependency injection** is entirely Riverpod `Provider`s (`lib/presentation/providers/app_providers.dart`, `usecase_providers.dart`). Widgets never reference singletons, databases or Dio directly; tests override `sharedPreferencesProvider`, `appDatabaseProvider`, `remoteDataSourceProvider`, `connectivityServiceProvider`, repositories and the sync bootstrap. `sharedPreferencesProvider` throws unless overridden in `main()` (or tests), which guarantees no hidden global state.

**Error handling**: Dio errors, timeouts and connectivity failures are mapped in `DioErrorMapper` to typed `AppException`s (`NetworkException`, `RequestTimeoutException`, `ServerException`, `NotFoundException`, `ValidationException`, `ParseException`, `UnknownException`). UI states switch on those types.

**Routing** (`go_router`): `/` (list), `/contacts/new`, `/contacts/:id`, `/contacts/:id/edit`, `/sync`. `/contacts/new` is registered before `/contacts/:id` so it is not captured as an id. Custom fade/slide `CustomTransitionPage` transitions; the sync snackbar "Review" action avoids duplicate pushes when already on `/sync`.

---

## State management: why Riverpod

- **Compile-safe DI without `BuildContext` lookup or globals.** Every dependency (database, Dio, connectivity, clock, use cases, repositories) is a provider that can be overridden wholesale in tests. No `getIt` reset rituals or service locators in widgets.
- **Reactive local-first data fits `StreamProvider` / `Notifier` naturally.** The Drift stream is the source of the list; the controller is a small `Notifier<ContactsListState>` handling orchestration (debounce timer, pagination cursor, generation guard, connectivity listener) rather than a large event/state matrix.
- **Fine-grained rebuilds.** The sync badge, queue, theme button and list each watch only what they need; changing the theme does not rebuild list items.
- **Less ceremony for this size.** Bloc is excellent for large teams with explicit event logs, but here it would add ~2 event classes per interaction for little gain. Riverpod 3's `Notifier` keeps side effects explicit while staying concise. (The domain and data layers are framework-agnostic, so swapping the state layer would not touch them.)
- **Auto-dispose where appropriate**: the sync queue stream and detail contact stream dispose when their screens leave the tree.

---

## Local database: why Drift

- **Real SQL database with typed queries.** Search, case-insensitive sorting (including "cities last"), pagination limits and queue due-time queries run in SQLite, not in Dart list filters. The search and sort semantics are visible in `ContactDao`.
- **Reactive `watch()` streams.** Drift turns every local write — including background sync updates — into fresh rows, so the UI updates automatically without manual invalidation.
- **Transactions for consistency.** Saving a contact and its pending mutation, or coalescing a delete over a pending update, happen atomically.
- **Compile-time checked schema and migrations** with generated companions; `drift_flutter` opens the file in the app documents directory via `NativeDatabase` / `path_provider` with a single `AppDatabase.file()` call.
- Alternatives considered: raw `sqflite` (no streams, manual mapping), Hive/Isar (weaker relational queries and ordering semantics for search/sort/queue joins).

**Schema**

| Table | Key columns |
| --- | --- |
| `contacts` | `id` (primary key; remote ids are strings of the numeric DummyJSON id, local contacts get `local_<timestamp>_<random>`), `remoteId` nullable, name/email/phone/imageUrl, company/jobTitle/department, address fields, age/gender/birthDate, `syncStatus` (int enum), `isDeleted` tombstone, `createdAt`, `updatedAt` |
| `pending_mutations` | `id` autoincrement, `contactId` **unique** (one coalesced mutation per contact), `type` (create/update/delete), `payload` JSON draft, `attempts`, `status` (pending/failed), `nextAttemptAt`, `lastError`, `revision`, timestamps |

Search tokenises the query on whitespace and requires every token to match first name, last name or email (case-insensitive substring). The same local query serves online results, offline search fallback and initial cached display.

---

## Offline-first data flow and sync queue

**The local database is the only source of truth for the UI.**

1. On start, the list controller subscribes to `watchVisibleRows` and fetches page 1 from the remote (which upserts clean remote rows into Drift). The stream flow then renders whatever is in the database.
2. A mutation (`saveContact`, `deleteContact`) writes the contact row **and** the queue row in one Drift transaction, returns immediately, and calls `onMutationQueued` → `SyncEngine.flush()` in the background.
3. `SyncEngine` processes due queue entries in `id` order (FIFO), calls the remote data source, and finalises through revision-checked DAO methods. The contact's `syncStatus` and the queue stream update reactively.
4. Connectivity listener: only an **offline → online edge** triggers an immediate flush (and resets the consecutive network-failure counter). Startup always runs a normal `flush()`.

**Coalescing rules** (enforced inside `ContactDao` transactions while the queue row is unique per contact):

| Existing queued op | User action | Resulting queue row | Contact row |
| --- | --- | --- | --- |
| none, remote contact | edit | `update` (payload = latest draft, attempts reset, revision +1) | synced → pending |
| none, remote contact | delete | `delete` | soft-deleted tombstone, pending |
| none, **local-only** contact (`remoteId == null`) | edit | `create` (payload = latest draft, attempts reset) | pending |
| `create` (local-only) | edit | stays `create`, payload replaced, revision +1 | pending |
| `create` (local-only) | delete | queue row **removed** (never left the device, nothing to sync) | physically deleted |
| `update` | edit | stays `update`, payload replaced, attempts reset, revision +1 | pending |
| `update` / `create` | delete | converts to `delete`, payload cleared, attempts reset, revision +1 | soft-deleted tombstone |
| `delete` | delete again/tombstoned refresh | stays `delete` | already hidden |

**Execution semantics**

- `create` → `POST /users/add`; on success the local row becomes `synced` and keeps its local id (it remains a device-only contact in the mock API, see assumptions).
- `update` → `PUT /users/{remoteId}`. For local-only contacts the update is resolved locally without a network call once connectivity is available (the row is already pending), then marked synced.
- `delete` → `DELETE /users/{remoteId}`; the tombstone stays in the database (so a refresh cannot resurrect it) and is hidden from every read.
- `completeMutation` deletes the queue row and marks the contact `synced` **only if the queue revision still matches** the revision that was sent.

**Retry policy**

| Error class | Examples | Attempts | Contact status | Queue behaviour |
| --- | --- | --- | --- | --- |
| Network / timeout | `NetworkException`, `RequestTimeoutException` | **Not incremented** | stays `pending` | `nextAttemptAt = now + backoff(consecutiveNetworkFailures)`, batch stops (no point hammering while offline) |
| Server / validation / parse / not found | 4xx, 5xx, bad payload | incremented | `pending` until `failureThreshold` (**2**), then `failed` | retried with backoff until `maxAttempts` (**4**); exhausted rows are not auto-retried |
| Success / manual retry | — | reset to 0 | `synced` / back to `pending` | queue row removed / reset with revision +1 |

- **Backoff**: `min(maxBackoff, baseBackoff × 2^(attempt−1))` with `base = 2 s`, `max = 60 s`. Non-network failures therefore retry at 2 s → 4 s → 8 s, with the 4th attempt exhausting the row. Consecutive network failures use the same formula from the in-memory network-failure counter (first retry in 2 s) and reset on any success. A single injectable timer (`SyncTimerFactory`) schedules the earliest `nextAttemptAt`; tests drive it deterministically with fake clocks/timers.
- **Surfacing failures**: when a mutation transitions to `failed` or becomes exhausted, `SyncEngine` emits `SyncItemFailed(mutation, contactName, error, exhausted)`. `SyncEventScope` shows a snackbar once per failed mutation id with a "Review" action that opens `/sync`. The home header shows a `N failed` badge, a red "N changes couldn't sync" banner with Review, and each list row shows its `Pending` / `Failed` pill.
- **Manual controls** in Sync centre: "Retry now" per row (`resetMutationForRetry` → attempts 0, pending, error cleared, revision +1, immediate flush ignoring schedule), "Retry all failed" (resets every failed row), "Sync now" (flush now). Buttons are guarded against double taps.
- **Timer after failure**: `_scheduleNextRetry` picks the earliest `nextAttemptAt` among rows under `maxAttempts`; exhausted rows are excluded, so manual retry is required.

---

## Conflict, ordering and concurrency handling

| Situation | Behaviour |
| --- | --- |
| **Edit/create while offline, then edit again before reconnect** | One queue row per contact: the latest draft replaces the payload, attempts reset, revision increments. No duplicate creates. |
| **Create offline, then delete before reconnect** | Local-only contact: row and queue entry are deleted in one transaction — nothing is ever sent. |
| **Create offline, then edit while still pending** | Queue type stays `create` with the latest payload; a single POST sends the final values. |
| **Remote contact edited offline, then deleted before sync** | The pending `update` is converted into `delete`; only the DELETE is sent. |
| **Edit/delete arrives while a request is in flight** | Queue row gets a new revision (or is deleted/converted). When the in-flight response returns, `completeMutation`/`recordMutationFailure` compare revisions, refuse to apply stale results, and the engine re-flushes (`_flushRequested`) with the newest queue state. The list never regresses to older data. |
| **Pull-to-refresh returns a stale server copy of a dirty row** | `upsertRemoteContacts` skips rows that are not `synced` or are tombstoned. Local-first wins until the queue drains; clean rows take server truth. |
| **Server no longer has a contact** (edit/delete returns 404) | Mapped to `NotFoundException` (non-network). Row goes through the normal pending → failed path with the error displayed in Sync centre and a manual Retry option. |
| **Refresh while a delete is pending** | Tombstone is preserved (refresh never un-deletes). |
| **Connection drops mid-pagination** | `loadMore` catches the error, keeps the loaded rows, and shows an inline footer error with "Try again"; scrolling again or reconnecting retries. Second page generation does not wipe the list. |
| **Connection drops mid-sync** | Network errors don't consume attempts, the in-flight batch stops, remaining rows stay pending, and an auto-retry timer is scheduled. On reconnect the queue flushes immediately and the list refreshes page 1. |
| **App killed with queued mutations** | Queue, attempts, `nextAttemptAt`, errors and tombstones are persisted in SQLite; on next start `SyncEngine.start()` flushes due rows (pending rows are retried immediately, exhausted failed rows wait for the user). |
| **Multiple flushes requested concurrently** | `SyncEngine.flush` is reentrancy-safe: a running flush records `_flushRequested` and loops; callers never execute two batches in parallel. |
| **Remote API cannot really persist created users** | DummyJSON `/users/add` returns a simulated user (id 209) and does not store it; `PUT`/`DELETE` are simulated. Orbit therefore keeps created contacts local-only, still exercises the POST, and marks them synced. If the POST fails with a non-network error the contact is surfaced as failed in the queue. This is a property of the mock backend, not a bug in the queue. |

**Ordering**: queue rows are processed in ascending `id` (insertion) order. Because each contact has at most one coalesced row, per-contact operations are inherently ordered (create → update → delete never overtake each other). Manual "Sync now"/retry ignores the schedule but preserves FIFO order.

---

## Edge cases and how they are handled

| Edge case | Handling |
| --- | --- |
| **First launch while offline (empty cache)** | First page fetch fails with `NetworkException`; the list shows the "You're off the grid" illustration with explanation and Try again (no misleading "no contacts" state). The offline banner is not stacked on top of it. The FAB still lets the user create a local contact; when connectivity returns, the controller retries automatically and the engine flushes queued creates. |
| **Connection drops mid-pagination / mid-sync** | See the conflict table above. Inline retry footer; queue survives and resumes. |
| **Rapid typing / stale search responses** | 350 ms debounce; each remote search increments `_remoteGeneration`; any response whose generation is no longer current is discarded before touching state. Clearing search restores the full local list, and the previous visible count is preserved. |
| **Offline search** | When the remote search fails with a network error (or the device is offline), the controller falls back to the local database for the same query and sets `searchOffline`, switching the subtitle and empty state ("No saved contacts match…"), so offline results are never confused with the remote result set. |
| **Search with zero results vs. empty cache** | Distinct states and keys: `searchEmptyState`, `searchOfflineEmptyState`, `searchErrorState` (with Retry and Clear search), `contactsEmptyState` (with Add contact), `contactsErrorState`. |
| **Create offline → edit → delete before syncing** | Coalesced as described above; deleting a local-only contact removes it entirely, editing a remote pending update converts to delete. |
| **Duplicate save / double tap** | `_isSaving` is set synchronously before the first `await`; the save button disables and shows a spinner; `_save` returns immediately on re-entry. Verified by a widget test tapping twice and asserting a single row and a single queue entry. |
| **Delete double tap / back during delete** | `_isDeleting` guards the dialog and action; the button is disabled while deleting and a spinner is shown if the stream emits `null` during the transition. |
| **Very long names, emoji, unusual characters** | Tiles clip with ellipsis on one line, hero card allows 3 lines with ellipsis, meta lines ellipsize; no fixed-width rows. Tested with `Maximiliana-Éloïse von Österreich-Zürich 🌟 & Sons International Holdings` at 320 px and 1.8× text scale. |
| **Missing fields (unnamed contact, no email/phone, null image)** | Mapper fills empty strings/null; rows show "Unnamed contact" and "No contact details yet"; detail hides empty sections; avatar falls back to initials (and a person icon when no name) with deterministic gradient; an invalid/missing `imageUrl` falls back on error. |
| **Rotation / small screens / large text** | Header wordmark collapses via `FittedBox`, sync badge can shrink and ellipsize, form pairs switch to a column below 520 px, dialogs scroll, all state views are inside scroll views, and the list/detail/form/sync screens were tested in landscape and at 320×640 with 1.8× text scaling. |
| **Unusual input in form** | Phone field restricts characters with an input formatter (`0-9 + - ( ) space .`) and validates 7–15 digits; email uses a pragmatic regex; all fields are trimmed and empty optional fields become `null` in `ContactDraft.normalized()`. Domain-level validation in `SaveContact` throws typed `ValidationException` with per-field errors as a second line of defence. |
| **Missing contact on detail/edit route** | Friendly "Contact not found" state with "Back to contacts". |
| **Connectivity flaps** | Only offline → online transitions flush; initial connectivity status arriving does not cause a redundant flush (covered by sync engine tests). |
| **Fast repeated retry taps** | Per-row busy set and `_retryingAll` / `_syncingNow` guards disable buttons and show progress. |
| **Theme persistence** | `ThemeModeController` reads/writes `orbit_theme_mode`; system mode is the default, toggling picks the opposite of the currently rendered brightness. Tested across an app restart. |

---

## Testing

**Single documented command**

```bash
flutter test --coverage
```

**Result on the delivery commit: 60 tests, all passing** (≈ 8 s locally), `flutter analyze`: *No issues found*.

| Suite | File | Count | What it proves |
| --- | --- | --- | --- |
| Repository unit tests | `test/data/contact_repository_impl_test.dart` | 14 | Page fetch/upsert + skip/dirty protection, local create/update/delete queueing, coalescing create→edit→delete, validation failures, remote failure paths; remote mocked with **mocktail** |
| Sync engine unit tests | `test/data/sync_engine_test.dart` | 9 | Online flush of create/update/delete, offline/network failure backoff without burning attempts, non-network failure threshold & exhaustion & events, manual retry, timer-driven retries, connectivity offline→online edge, revision mismatch, local-only contacts |
| Mapper / DTO tests | `test/data/contact_mapper_test.dart` | 6 | Null-safe mapping of missing fields, normalisation, JSON round trips |
| Validator tests | `test/domain/contact_validators_test.dart` | 7 | Name/email/phone rules, edge inputs |
| Controller tests | `test/presentation/contacts_list_controller_test.dart` | 8 | Initial loading → loaded, pagination & stop at end, debounce, stale-response guard with two completers, offline search fallback, refresh resync + failure notice, reconnect auto-retry, SQL sort switching without network |
| List screen widget tests | `test/widget/contacts_list_screen_test.dart` | 6 | Skeleton → loaded tiles → pagination → end footer, error + retry, first-launch offline + auto-reload on reconnect, offline banner toggling, debounced remote search + clear, missing fields and long names |
| Flow widget tests | `test/widget/contact_flow_test.dart` | 5 | Detail rendering and back navigation, delete cancel/confirm + optimistic removal + queue entry, edit prefill/validation/save, create inline validation + double-tap guard + offline save message, offline create |
| Sync centre / theme / responsive widget tests | `test/widget/sync_center_and_theme_test.dart` | 5 | Queue rendering, per-row retry, sync now, retry all → empty state, offline queue banner, theme persistence across restart, no overflow at 320×640 @ 1.8× text scale across list/detail/form/sync + landscape |

Widget tests use the real `OrbitApp`, real `go_router`, real Drift in-memory database and real repositories, with only the network remote data source, connectivity and sync bootstrap swapped for deterministic fakes (`test/helpers/orbit_harness.dart`, `test/helpers/test_fakes.dart`). They never touch the real network or disk.

**Coverage** (from `coverage/lcov.info`, excluding generated `*.g.dart`, `*.freezed.dart` and `tool/`):

| Scope | Line coverage |
| --- | --- |
| **`lib/data` + `lib/domain` combined** | **87.1 %** (627 / 720 lines) |
| `lib/data/repositories`, `lib/data/local/contact_dao.dart`, `lib/data/mappers/contact_row_mapper.dart`, DTOs | 99–100 % each |
| `lib/data/mappers/contact_mapper.dart` (null-safe DTO → entity mapping) | 65.0 % (26 / 40) |
| `lib/data/sync/sync_engine.dart` | 92.6 % (126 / 136) |
| `lib/domain` entities / validators / use cases | 100 % (except trivial generated `copyWith`/equality branches) |
| Whole `lib/` including presentation | 87.4 % (2790 / 3194 lines) |

The uncovered remainder in data is mostly the live Dio implementation (`dummy_json_contacts_remote_data_source.dart`) and database factory glue, which are integration-level code exercised on-device.

---

## CI

`.github/workflows/ci.yml` runs on every push and pull request to `main`:

1. Checkout
2. `subosito/flutter-action@v2` pinned to Flutter **3.47.5** (stable, cached)
3. `flutter pub get`
4. `flutter analyze` (fails on any warning/info — currently zero issues)
5. `flutter test --coverage`
6. Uploads `coverage/lcov.info` as an artifact

---

## Completed, skipped and known issues

**Completed (assignment core)**

- Paginated DummyJSON list with loading footer, pull-to-refresh and distinct initial-loading / loaded / empty / error states.
- Debounced search by name/email with offline local search fallback and stale-response protection.
- Detail screen, validated create/edit form with inline errors, delete with confirmation and optimistic removal reconciled through the queue.
- Offline-first local Drift database as sole UI source, queued mutations with per-row status (`synced`/`pending`/`failed`), auto-flush on reconnect, exponential backoff, manual retry, failure surfacing (snackbar, banner, badge, sync centre).
- Layered architecture (presentation → domain → data) with repository interfaces, Riverpod DI (no globals in widgets), typed Dio errors, connectivity, freezed/JSON immutable models, go_router, meaningful commit history.
- README, tests (repository + sync unit tests with mocked remote via mocktail, offline and failure paths, controller tests, widget tests), CI, debug APK, demo recording.

**Completed (bonus items)**

- Persisted light/dark theme.
- GitHub Actions CI running analyze + tests.
- Sort options by name and city.
- Additional widget tests (controller + 16 widget tests) and responsive/overflow tests. (No golden image tests — see skipped.)
- Custom code-drawn logo, illustrations, launcher icons, splash screens, skeleton loaders, staggered entrance, animated sync pill/theme icon, micro-interactions and branded empty/error states.

**Skipped / deliberate choices**

- **Golden (`matchesGoldenFile`) tests**: skipped deliberately so the suite does not depend on host font rasterisation; visual and overflow guarantees are covered by layout widget tests instead.
- **Real-time bidirectional sync / WebSockets**: DummyJSON is a static mock with simulated writes; refresh-on-pull, reconnect and startup flush are the reconciliation points.
- **Auth, multi-user profiles, server-side conflict resolution**: out of scope for the assignment and unsupported by the API.
- **iOS build verification / store signing**: project files, icons and splash were generated, but only Android and the test host were built and verified here.

**Known issues / limitations**

- DummyJSON does not persist `POST /users/add`, `PUT` or `DELETE`. A created contact is sent to the server, marked synced on 2xx, and remains stored on-device with a local id; deletes of remote contacts are local tombstones plus a DELETE call, so pulling to refresh only reflects server state for contacts the mock API still returns.
- On a 2xx response for an in-flight `create` that the user deletes before the response arrives, the POST has already happened; the local queue and row are gone, and the engine discards the stale completion. Nothing is left dangling locally, but the mock API cannot be rolled back.
- The Dart-side `_formatBirthDate` helper is only used for display and falls back to the raw string for unparseable dates.
- Web/Windows/iOS/macOS builds are configured (icons generated) but were not manually exercised beyond static analysis and tests.

---

## Assumptions

- The assignment's "single source of truth" means the UI reads only from Drift; remote rows are cached into Drift before being shown.
- The remote `id` (number) is used as the local row primary key string for server contacts; locally created contacts use a collision-resistant `local_*` id. `remoteId` separates the two.
- The API's `limit`/`skip`/`total` pagination is trustworthy; "more pages" is `received == limit && nextSkip < total`.
- Default page size 20, search debounce 350 ms, connect/receive/send timeouts 10/12/12 s, base backoff 2 s, max backoff 60 s, failure threshold 2, max attempts 4 — all in `lib/core/config/app_config.dart`.
- Phone validation accepts an optional leading `+`, digits, spaces, hyphens, parentheses and dots, with 7–15 digits total (E.164 range); email validation is intentionally pragmatic (`local@domain.tld`).
- Only the theme preference belongs in `SharedPreferences`; contacts, queue state, tombstones and retry metadata live in SQLite.
- The grader runs Flutter 3.47.5 / Dart 3.13.4 (the versions this repo was built with); `sdk: ^3.13.4` is declared in `pubspec.yaml`.

---

## Design and branding

- **Brand**: Orbit Contacts — "Your people, always in sync." The logo mark (two orbit rings, teal and amber satellites, a person badge) is drawn with a `CustomPainter` (`lib/core/widgets/orbit_logo.dart`) and rendered to PNGs by `tool/render_branding_test.dart` for launcher icons and splash screens.
- **Palette**: indigo-violet brand gradient (`#7869FF → #5046E5 → #4338CA`) with teal (`#14B8A6` / `#5EEAD4`) and amber accents, rose for errors, on soft aurora backdrops in both light and dark modes. Tokens live in `AppColors`, `AppPalette` (`ThemeExtension`) and `AppTheme` (Material 3).
- **Type**: Sora (display / headings) and Plus Jakarta Sans (body / UI), bundled locally under the SIL Open Font License (`assets/fonts/OFL-*.txt`).
- **Motion**: staggered list/form entrances, pulsing skeletons, `AnimatedSwitcher` / `AnimatedSize` for banners, badges and route transitions; all implicit or bounded animations, no third-party animation package.
- **Code style**: hand-written Dart/YAML intentionally carries no comments (Flutter's default scaffold comments in generated platform files remain, per project requirement); generated `*.g.dart` / `*.freezed.dart` files are marked `ignore_for_file: type=lint`.
