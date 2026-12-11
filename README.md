# Peramman Parcel Service — Flutter Application

Mobile & web logistics application for **Peramman Parcel Service** (*Track • Manage • Deliver*).

## Architecture
- `lib/core/theme/` — Brand color palette (`#0043AA`, `#00194F`, `#F9FBFF`, `#F0F6FF`), typography (`Red Hat Text`, `Instrument Sans`, `Spline Sans Mono`), and Material 3 theme tokens.
- `lib/core/constants/app_routes.dart` — Named route constants across Shared/Auth, Admin, Manager, and Collector flows.
- `lib/data/models/models.dart` — Domain models for Users, Branches, Shops, Hubs, Receivers, Pricing, Message Templates, Parcels, Status History, and Notifications.
- `lib/data/services/api_client.dart` — HTTP REST client configurable at build time via `--dart-define=API_BASE_URL=...`.
- `lib/data/repositories/parcel_repository.dart` — Typed API repository and endpoint definitions for FastAPI backend integration.
- `lib/data/seed/initial_seed_data.dart` — Offline initial dataset for standalone demo and fallback mode.
- `lib/state/app_state.dart` — `ChangeNotifier` state management with session persistence (`shared_preferences`), role-based access enforcement, and offline fallback.
- `lib/widgets/common_widgets.dart` — Shared UI components (headers, cards, status pills, KPI tiles, segmented switches, role bottom navigation, donut chart, QR camera viewfinder).
- `lib/screens/shared/`, `admin/`, `manager/`, `collector/` — Role-based application screens.

## Running on Android & iOS
1. Install Flutter SDK (3.22+ / Dart 3.4+) and add `flutter` to `PATH`.
2. Fetch packages:
   ```bash
   cd peramman_parcel_app
   flutter pub get
   ```
3. Run on Android Emulator / Device (or build APK):
   ```bash
   flutter run
   flutter build apk --release
   ```
4. Run on iOS Simulator / Device (requires macOS + Xcode + CocoaPods):
   ```bash
   flutter run
   ```

## Demo Login Credentials
- **Admin:** `admin@peramman.com` / `Peramman@123`
- **Manager:** `M01_karthik` / `Peramman@123`
- **Collector:** `COL-M01-04` / `Peramman@123`
