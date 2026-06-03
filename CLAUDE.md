# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Legal Mobile is a Flutter mobile application (Dart 3.8+) for debt collection field operations. It supports offline-first workflows with background sync, multi-language UI (uz, ru, uk, en), and dual environment switching (production/test).

## Common Commands

```bash
flutter pub get                          # Install dependencies
flutter pub run build_runner build       # Run code generation (freezed, auto_route, json_serializable)
flutter run                              # Run the app
flutter build apk                        # Build Android release
flutter analyze                          # Static analysis
dart format .                            # Format code
flutter test                             # Run tests
```

## Architecture

### State Management: BLoC + Cubit
- **BLoC** for complex event-driven features (LoginBloc, SpecialEventBloc, TreeActionsBloc)
- **Cubit** for simpler state (InternetCubit, PromisedPaymentsCubit, SentChecksCubit)
- All BLoCs provided globally via `MultiBlocProvider` in `lib/main.dart`
- BLoC observer: `SentryBlocObserver` reports errors to Sentry

### Routing: auto_route
- Route config in `lib/helper/router/app_router.dart`
- Generated file: `app_router.gr.dart` (regenerate via build_runner)
- Pages use `@RoutePage()` annotation
- Bottom navigation uses `AutoTabsRouter` in HomePage

### Feature Structure
Each major feature follows this layout under `lib/screens/`:
```
feature_name/
├── bloc/           # BLoC/Cubit, events, states
├── model/          # Data models
├── page/           # UI pages (@RoutePage annotated)
├── repository/     # Data access layer
└── widget/         # Feature-specific widgets
```

### Offline-First Data Flow
- All user actions save to local SQLite first (via `DatabaseHelper` singletons in `lib/helper/db_helper.dart`)
- Three sync services monitor `InternetCubit` and upload when online:
  - `SyncServiceThree` — form/task submissions
  - `CheckSyncService` — check file uploads
  - `TreeActionsSyncService` — tree action visits
- Failed sync items marked with `isfailed=1` in the database

### Networking
- `ApiHelper` (`lib/helper/api_helper.dart`) wraps the `http` package
- Two base URLs toggled by `EnvironmentManager`: production (`api.trackcoll.uz`) and test (`apitest.trackcoll.uz`)
- Bearer token auth from `FlutterSecureStorage`

### Localization
- Uses `easy_localization` with JSON files in `assets/lang/`
- Fallback locale: Russian (`ru`)
- Use `.tr()` extension for translated strings

### Environment Switching
- `EnvironmentManager` (`lib/services/environment_manager.dart`) toggles test/production mode
- Activated by triple-tap on the login screen
- Test mode shows an orange "TEST MODE" banner at the top

## Key Conventions

- Database helpers use singleton pattern via `.instance`
- Secure storage (`FlutterSecureStorage`) for tokens and user preferences
- Error tracking: Sentry (sentry.variant-retail.uz) + Firebase Crashlytics
- Audio recording services in `lib/services/` with file-based storage
- Firebase Cloud Messaging for push notifications

## Release Notes

When the user asks to write/generate release notes for the mobile app, always follow the template in [release-note-template.md.md](release-note-template.md.md). Use its exact format, section order, emoji headings, Uzbek (Latin) language, and bullet style. Product name must always be "SGuard". Omit any section that has no items.
