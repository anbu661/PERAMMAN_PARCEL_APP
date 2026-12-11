# Peramman Parcel Service — FastAPI + PostgreSQL Backend (QR Tracking)

Standalone Python **FastAPI + PostgreSQL** backend built specifically for the Flutter frontend in `https://github.com/anbu661/PERAMMAN_PARCEL_APP` with **zero changes required in the Flutter frontend**.

## What Is Included
- **Unique Tracking URL QR Generation (`POST /api/v1/parcels`)**: Generates a unique cryptographic `qr_token` and tracking URL (`<APP_BASE_URL>/track/<qr_token>`), persists both in PostgreSQL (`parcels.qr_token`, `parcels.tracking_url`), and returns it in `qr_payload` so Flutter's `QrImageView` automatically encodes the scannable tracking URL.
- **QR Verification (`POST /api/v1/parcels/verify-qr`)**: Detects scanned tracking URLs (`/track/<token>`), legacy `PPS|...` codes, Tracking IDs (`#SVK_SPT_...`), and Parcel Codes (`PRC-...`); verifies collector/manager ownership; and blocks duplicate scans on already-delivered parcels.
- **QR Scan Status Update (`POST /api/v1/parcels/{id}/scan`)**: Updates `parcels.status`, writes an audit row into `parcel_events` with `scanned_url` and `scan_method`, creates Admin & Manager notifications, and broadcasts real-time updates over WebSocket (`/ws/tracking`).
- **Live Public Tracking**: `GET /track/{token}` (HTML tracking page) and `GET /api/v1/public/track/{token}` (JSON).
- **Full Flutter REST Contract**: Auth, Profile, Branches, Users, Shops, Hubs, Receivers, Pricing, Message Templates, Parcels, and Notifications on `/api/v1/*`.

## Commit ONLY `backend/` to `anbu661/PERAMMAN_PARCEL_APP`
Copy this `backend/` folder into the root of your local clone of `PERAMMAN_PARCEL_APP` without touching any Flutter files:

```bash
git clone https://github.com/anbu661/PERAMMAN_PARCEL_APP.git
cd PERAMMAN_PARCEL_APP
# Copy the backend/ folder into this repo root
git add backend/
git status   # Confirm ONLY backend/ files are staged (zero lib/ or Flutter files modified)
git commit -m "Add FastAPI + PostgreSQL backend with QR scanning and tracking URLs"
git push origin main
```

## Run the Backend Locally (Port 8080 — matches Flutter's default `ApiClient`)
```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
# Edit .env and set DATABASE_URL, SESSION_SECRET, and optional SEED_INITIAL_PASSWORD
uvicorn main:app --host 0.0.0.0 --port 8080 --reload
```

Then run your Flutter app with no code edits:
- **Android Emulator** (uses default `http://10.0.2.2:8080` automatically):
  ```bash
  flutter run
  ```
- **Physical Device / Flutter Web / Hosted URL**:
  ```bash
  flutter run --dart-define=API_BASE_URL=http://<YOUR_SERVER_IP>:8080
  ```
