# Task Manager & Reminder App

A production-quality Flutter application demonstrating clean architecture, BLoC state management, GetX navigation, remote API integration, background sync, and push notifications.

---

## Getting Started

### Prerequisites
- Flutter 3.x (stable channel)
- Android device or emulator (API 21+)

### Setup & Run

```bash
git clone <repository-url>
cd task_manager_app
flutter pub get
flutter run
```

### Login Credentials
```
Email:    test@example.com
Password: password123
```

---

## Architecture

The app follows **Clean Architecture** with a feature-first folder structure:

```
lib/
├── core/
│   ├── network/         # Dio client, Auth interceptor, Failure types
│   └── services/        # Background sync, Notifications, Secure storage, DI
├── features/
│   ├── auth/            # GetX controller, repository, login screen, UserModel
│   └── tasks/           # BLoC, repository, screens, widgets, models
├── firebase_options.dart
└── main.dart
```

### State Management Strategy
- **GetX** — Authentication flow, navigation, route guards
- **BLoC** — Task management (CRUD, filtering, sorting, search)

These are intentionally separated: GetX handles global app state and navigation; BLoC handles complex business logic with explicit event/state contracts.

---

## Features

### 1. Authentication (GetX)
- Login with email + password validation
- Token stored securely in `flutter_secure_storage` (never SharedPreferences)
- `AuthMiddleware` route guard redirects unauthenticated users to Login
- On cold start: reads token, checks expiry via `UserModel.isTokenExpired`
- Expired token triggers silent refresh; logout if refresh fails
- Race condition handled: refresh lock via `Completer` in `AuthInterceptor`

### 2. Task Management (BLoC)
- Full CRUD with Add/Edit screen (title, description, due date, priority, status)
- Soft delete with 5-second undo window via SnackBar
- Filter by status, priority, due date (today / this week / overdue)
- Sort by due date, priority, creation date
- Debounced search (300ms) using RxDart `switchMap`
- All filtering computed inside BLoC — never in the widget layer
- Offline support: Hive cache shown when API is unavailable

**Undo Delete Logic:**
When `DeleteTask` fires, the task is stored in `lastDeleted` inside `TaskLoaded` state and a 5-second timer starts. If `UndoDeleteTask` fires within the window, the timer is cancelled and the task is restored. If a second delete fires while the first timer is running, the first task is immediately committed to the DELETE API before the new soft-delete begins.

### 3. Remote API Integration
- API: `https://jsonplaceholder.typicode.com/todos`
- Repository pattern: `TaskRepository` (abstract) → `TaskRepositoryImpl` (concrete)
- Dio with `AuthInterceptor` attaching Bearer token from secure storage on every request
- 401 handling: refresh token once, retry original request; logout on refresh failure
- **Concurrent 401 lock:** If multiple requests receive 401 simultaneously, only one refresh call is made. Others wait on a `Completer` and retry with the new token
- Returns `Either<Failure, T>` using `dartz`
- Failure types: `NetworkFailure`, `ServerFailure`, `UnauthorizedFailure`, `ParseFailure`
- Retry: up to 2 times with exponential backoff on `NetworkFailure`

### 4. Background Sync (flutter_background_service)
- Runs as an Android Foreground Service with a persistent notification
- Syncs tasks every 15 minutes from the API to local Hive cache
- Marks tasks as `Overdue` if due date has passed and status is still `Pending`
- Sends a local notification if overdue count increases
- Communicates with UI via `service.invoke()` / `service.on()` message passing
- Background isolate initializes its own Hive connection and notification plugin independently — does not share memory with the main isolate

**iOS Note:** iOS does not support persistent background services. On iOS, `background_fetch` is used with a 15-minute interval, but the OS controls actual execution (typically throttled based on usage patterns). There is no guaranteed execution time on iOS.

### 5. Push Notifications (FCM)

**Why FCM over OneSignal:**
FCM (Firebase Cloud Messaging) was chosen for the following reasons:
- **Direct integration** with the Firebase ecosystem already used in the project
- **No third-party dependency** for a core feature — OneSignal is an intermediary layer on top of FCM/APNs
- **Lower latency** — messages go directly from Firebase to the device without an extra hop through OneSignal servers
- **Better payload control** — TTL, priority, collapse keys are configurable natively
- **Free at scale** — FCM has no message volume limits; OneSignal's free tier is capped
- **flutter_firebase_messaging** is officially maintained with strong community support

**Handled App States:**

| State | Behaviour |
|---|---|
| Foreground | Shows local notification banner via `flutter_local_notifications` |
| Background | Notification tap handled by `onMessageOpenedApp` → navigate |
| Terminated | Initial message queued by `NotificationNavigationService`, processed after auth |

**Notification Types:**

| type | Action |
|---|---|
| `task_reminder` | Navigate to specific task detail (uses `taskId`) |
| `task_overdue` | Navigate to task list with Overdue filter active |
| `sync_complete` | Show SnackBar — "Tasks synced" |
| `force_logout` | Clear token → navigate to Login (works even when terminated) |

**Deep Link — Cold Start:**
App opens → `AuthMiddleware` runs → `NotificationNavigationService.processPending()` fires navigation intent after auth completes. If the task no longer exists, a SnackBar error is shown and the user lands on the task list instead of crashing.

---

## Technical Decisions

| Decision | Choice | Reason |
|---|---|---|
| Local DB | Hive | Faster than sqflite for simple key-value task storage; type-safe adapters |
| HTTP client | Dio | Interceptor support for token injection and retry logic |
| Functional errors | dartz Either | Explicit error handling without exceptions leaking across layers |
| Search debounce | RxDart switchMap | Cancels previous search stream on new input; cleaner than manual Timer |
| Token storage | flutter_secure_storage | Encrypted on-device storage; not accessible to other apps |

---

## Dependencies

| Package | Version | Purpose |
|---|---|---|
| get | ^4.6.6 | Auth state, navigation, route guards |
| flutter_bloc | ^8.1.6 | Task state management |
| equatable | ^2.0.5 | Value equality for BLoC states/events |
| dio | ^5.7.0 | HTTP client with interceptor support |
| hive / hive_flutter | ^2.2.3 | Local task cache |
| flutter_secure_storage | ^9.2.2 | Encrypted token storage |
| firebase_core | ^3.5.0 | Firebase initialization |
| firebase_messaging | ^15.1.2 | FCM push notifications |
| flutter_local_notifications | ^17.2.3 | Foreground notification display |
| flutter_background_service | ^5.0.10 | Background sync isolate |
| rxdart | ^0.28.0 | Search debounce with switchMap |
| dartz | ^0.10.1 | Functional Either for error handling |
| intl | ^0.19.0 | Date formatting |
