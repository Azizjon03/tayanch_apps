# Gemini Context: legal_mobile

This document provides a high-level overview of the `legal_mobile` project, its architecture, key technologies, and development conventions.

## Project Overview

`legal_mobile` is a Flutter-based mobile application designed for data collection, field work, and synchronization. It features offline support with local databases, background synchronization services, and multi-language support.

### Main Technologies
- **Framework:** Flutter (SDK ^3.8.0)
- **State Management:** [flutter_bloc](https://pub.dev/packages/flutter_bloc) (BLoCs and Cubits)
- **Routing:** [auto_route](https://pub.dev/packages/auto_route) (Declarative routing)
- **Backend/Infrastructure:** 
  - Firebase (Core, Auth, Messaging, Analytics, Crashlytics)
  - Sentry (Error reporting)
- **Data Persistence:**
  - [sqflite](https://pub.dev/packages/sqflite) (SQLite for structured data)
  - [hive](https://pub.dev/packages/hive) (Key-value storage)
  - [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) (Sensitive data)
  - [shared_preferences](https://pub.dev/packages/shared_preferences) (Simple settings)
- **Networking:** `http` (with a custom `ApiHelper` wrapper) and `dio`.
- **Localization:** [easy_localization](https://pub.dev/packages/easy_localization) (Supported: `uz`, `ru`, `uk`, `en`)
- **Code Generation:** `freezed`, `json_serializable`, `auto_route_generator`.

## Project Structure

- `lib/main.dart`: Entry point, initializes Firebase, Sentry, Localization, and the App Router.
- `lib/screens/`: Contains UI screens. Features are often grouped into subdirectories (e.g., `home_page/`, `auth/`), each potentially containing its own `bloc/` and `model/` folders.
- `lib/services/`: Business logic layer. Includes API services, background synchronization (`SyncService`, `CheckSyncService`), and platform-specific services (audio recording, location).
- `lib/block/`: Global BLoCs (Note: the directory is named `block` but contains BLoC logic).
- `lib/helper/`: Utilities and core helpers:
  - `api_helper.dart`: Standardized API request handling.
  - `db_helper.dart`: SQLite database management.
  - `router/`: AutoRoute configuration.
- `lib/modal/`: Data models (Note: the directory is named `modal` but contains models).
- `assets/`:
  - `lang/`: Localization JSON files.
  - `svgs/`: Vector icons.
  - `images/`: Raster assets.
  - `notes/`: Release notes and updates.

## Development Workflows

### Building & Running
- **Debug:** `flutter run`
- **Build Release (Android):** `flutter build apk` or `flutter build appbundle`
- **Build Release (iOS):** `flutter build ios`
- **Code Generation:** This project uses `build_runner`. Run this command when modifying `freezed` models or routes:
  ```bash
  flutter pub run build_runner build --delete-conflicting-outputs
  ```

### Development Conventions
- **State Management:** Use BLoC/Cubit for most stateful logic. Prefer creating specific BLoCs for features under `lib/screens/<feature>/bloc/`.
- **Routing:** Define new routes in `lib/helper/router/app_router.dart` and run `build_runner`.
- **Localization:** Add new strings to JSON files in `assets/lang/` and use `.tr()` extension on strings.
- **Models:** Prefer using `freezed` for immutable models and `json_serializable` for JSON mapping, especially for complex objects.
- **Environment:** The app supports a "Test Mode" toggled via `EnvironmentManager`, which switches API base URLs and shows a "TEST MODE" banner.

## Key Files
- `lib/main.dart`: Global initialization and `MultiBlocProvider`.
- `lib/helper/api_helper.dart`: Centralized API configuration and token management.
- `lib/helper/db_helper.dart`: Database schema and CRUD operations.
- `pubspec.yaml`: Project dependencies and asset definitions.
- `analysis_options.yaml`: Linting rules.
