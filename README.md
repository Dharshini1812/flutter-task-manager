# Task Manager & Reminder App

A production-quality Flutter application demonstrating Clean Architecture, State Management (GetX & BLoC), and Background Services.

## Features
- **Feature 1: Authentication (GetX)**: secure token storage, route guards, and silent refresh.
- **Feature 2: Task Management (BLoC)**: CRUD, filtering, sorting, debounced search, and offline support.
- **Feature 3: API Integration (Dio)**: Repository pattern, interceptors, and 401 refresh lock.
- **Feature 4: Background Sync**: 15-minute periodic sync with local notifications for overdue tasks.
- **Feature 5: Push Notifications**: FCM integration for deep links and remote commands.

## Architecture Diagram
```mermaid
graph TD
    UI[UI Layer - Widgets/Screens] --> BLoC[State Management - BLoC/GetX]
    BLoC --> Repo[Repository Layer]
    Repo --> Remote[Remote Data Source - Dio]
    Repo --> Local[Local Data Source - Hive]
    Service[Background Service] --> Local
    Notification[Push Notification Service] --> UI
```

## Setup Instructions
1.  **Clone the repository**.
2.  **Add Configuration**:
    - Place your `google-services.json` in `android/app/`.
    - Place your `GoogleService-Info.plist` in `ios/Runner/`.
3.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```
4.  **Run Code Generation**:
    ```bash
    flutter pub run build_runner build --delete-conflicting-outputs
    ```
5.  **Run the App**:
    ```bash
    flutter run
    ```

## Decisions & Implementation Notes

### FCM vs OneSignal
I chose **FCM (Firebase Cloud Messaging)** because:
1.  Native integration with the Firebase ecosystem, which is standard for most Flutter projects.
2.  Superior control over background message handling via `firebase_messaging`.
3.  Cost-effective (free for unlimited messages) and highly scalable.

### Architecture
The app follows a **Feature-first** structure combined with a **Layered Architecture** (Data -> Domain -> presentation). 
- **GetX** is used for global state (Auth) and navigation.
- **BLoC** is used for feature-specific complex state (Tasks) to ensure predictable state transitions.

## Logical Challenges - Answers

### Feature 1: Race Condition on Cold Start
The `AuthController` uses a reactive state for the user. If multiple screens or components request it during initialize, they wait on the same `SecureStorage` read. The `refreshAuthToken` logic is guarded to prevent multiple calls.

### Feature 2: Concurrent Deletes with Undo
If a second task is deleted while the first undo timer is active, the BLoC can handle this by using a `Map<String, Timer>` and `Map<String, TaskModel>` for pending deletions. However, for this MVP, a simpler approach of one `lastDeleted` is used; a new deletion will overwrite the previous one, and the previous one will be effectively committed (or lost if undo isn't pressed).

### Feature 3: Refresh Lock
Implemented in `AuthInterceptor` using a `static Completer`. All concurrent 401s will await the same `Completer` and retry with the single refreshed token.

### Feature 5: Deep Link to Deleted Task
The `TaskListScreen` checks if the `taskId` passed via arguments exists. If not, it displays a `SnackBar` and stays on the list, preventing a crash.
