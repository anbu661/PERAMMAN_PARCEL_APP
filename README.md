# Peramman Parcel Service — Flutter Mobile Application

Native Flutter conversion of the complete 61-screen Google Stitch UI design for **Peramman Parcel Service** (*Track • Manage • Deliver*).

## Architecture
- `lib/core/theme/` — Exact Stitch color palette (`#0043AA`, `#00194F`, `#F9FBFF`, `#F0F6FF`), typography (`Red Hat Text`, `Instrument Sans`, `Spline Sans Mono`), and Material 3 theme tokens.
- `lib/core/constants/app_routes.dart` — All named routes across Shared/Auth, Admin, Manager, and Collector roles.
- `lib/data/models/models.dart` — Domain models for Users, Branches, Shops, Hubs, Receivers, Pricing, Message Templates, Parcels, Status History, and Notifications.
- `lib/data/services/api_client.dart` — Optional HTTP REST client configurable at build time via `--dart-define=API_BASE_URL=...`.
- `lib/state/app_state.dart` — `ChangeNotifier` state management with session persistence (`shared_preferences`), role-based access enforcement, and synchronized offline fallback.
- `lib/widgets/common_widgets.dart` — Reusable Stitch UI components (headers, cards, status pills, KPI tiles, segmented switches, 5-tab role bottom nav, branch donut chart, QR camera viewfinder).
- `lib/screens/shared/`, `admin/`, `manager/`, `collector/` — Native Flutter implementations of all 61 Stitch screens for Android and iOS.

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
