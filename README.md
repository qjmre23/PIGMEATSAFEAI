# PigmeatSafeAI (Mobile + Backend)

PigmeatSafeAI is a **pork meat safety screening system** consisting of:
- **Flutter mobile app** (this repo root): capture/select an image, submit a scan, view results, store scan history locally (SQLite), export reports as PDF, and browse supplier profiles.
- **FastAPI backend** (`BACKEND/`): runs the existing trained YOLOv8 model, computes weather + transport + supplier risk profiling, estimates shelf life, produces a SELL/HOLD/REJECT decision, and optionally generates an LLaMA explanation via LM Studio (with safe fallback).

This upgrade renames display-facing text from “MeatSafeAI/Meatalyzer” to **PigmeatSafeAI**, while keeping internal names where needed to avoid breaking imports and model files.

---

## System architecture (high level)

### Data flow (single scan)
1. **Mobile user selects/takes a photo** on the Scan screen.
2. App requests **location permission** (best-effort):
   - If granted: app captures latitude/longitude and includes them in the scan request.
   - If denied/unavailable: scan continues with no location.
3. User optionally provides:
   - **Transport details** (duration, cooling, type, notes)
   - **Supplier details** (supplier name, supplier ID / stall number)
4. App sends **multipart/form-data** to backend `POST /predict`:
   - `image` (file)
   - optional `lat`, `lon`, `transport_*`, `supplier_*`
5. Backend runs **YOLOv8 inference** (existing model file) and extracts:
   - classification label (`fresh_meat` or `adulterated`)
   - confidence score
   - bounding box (`bbox`)
6. Backend enriches the result:
   - **OpenWeather** lookup (if lat/lon present) → weather + `climate_risk`
   - **Transport risk** + explanatory note
   - **Supplier risk profiling** (MongoDB) + scan logging
   - **Shelf life estimate** (formula-based)
   - **Final decision** (SELL/HOLD/REJECT rules)
   - **AI explanation via LM Studio** (best-effort). If LM Studio is unreachable, it returns `llm_explanation=null` and the app displays the rule-based findings instead.
7. Mobile displays the result and stores it locally in SQLite, and can export it to PDF.

---

## Backend (FastAPI) — `BACKEND/`

### Key endpoints
- **POST `/predict`**
  - Purpose: Run PigmeatSafeAI scan pipeline (YOLO + risks + shelf-life + decision + optional LLM text).
  - Body: `multipart/form-data`
    - **Required**
      - `image`: file upload
    - **Optional location**
      - `lat`: float
      - `lon`: float
    - **Optional transport fields**
      - `transport_hours`: float
      - `transport_cooling`: bool (`true`/`false`)
      - `transport_type`: string
      - `transport_notes`: string
    - **Optional supplier fields**
      - `supplier_name`: string
      - `supplier_id`: string
  - Response: always returns the full JSON schema described below (unknown values are `null` or `"UNKNOWN"` where applicable).

- **GET `/suppliers`**
  - Purpose: List all supplier profiles from MongoDB for the Supplier Profiles screen.
  - Response: `{ "suppliers": [ ... ] }`

- **GET `/suppliers/{supplier_name}/scans`**
  - Purpose: List scans logged for a supplier.
  - Response: `{ "scans": [ ... ] }`

### `/predict` response schema (contract)
The backend returns:
- `label`: `"fresh_meat" | "adulterated"`
- `confidence`: float 0..1
- `bbox`: `[x1, y1, x2, y2]` or `null`
- `findings`: array of:
  - `rule`: string
  - `severity`: `"INFO" | "WARNING" | "CRITICAL"`
  - `implication`: string
- `weather`: object or `null`
  - `temp_celsius`: float or null
  - `humidity_percent`: float or null
  - `description`: string or null
  - `wind_speed`: float or null
- `climate_risk`: `"LOW" | "MODERATE" | "HIGH" | "UNKNOWN"`
- `transport_risk`: `"LOW" | "MODERATE" | "HIGH" | "UNKNOWN"`
- `transport_risk_note`: string
- `supplier_risk`: `"LOW" | "MODERATE" | "HIGH" | "UNKNOWN"`
- `shelf_life_hours`: float
- `shelf_life_label`: string
- `decision`: `"SELL" | "HOLD" | "REJECT"`
- `llm_explanation`: string or null

### External services (best-effort, never crash)
- **OpenWeather API**
  - Used only when both `lat` and `lon` are provided.
  - If the call fails: `weather=null`, `climate_risk="UNKNOWN"`.

- **LM Studio (local LLaMA)**
  - Backend calls LM Studio’s OpenAI-compatible endpoint:
    - `POST {LM_STUDIO_BASE_URL}/chat/completions`
  - If unreachable/timeouts: `llm_explanation=null` and the client displays the expert system findings instead.

- **MongoDB Atlas**
  - Used for supplier profiling and for saving scan sessions.
  - If Mongo is unreachable/unset: API still returns responses; supplier/session persistence simply degrades.

### MongoDB database design
Database: `pigmeatsafe_db`
Collections:
- `suppliers`
  - Supplier profiles: counts, risk, last scan date
- `supplier_scans`
  - Individual scan records linked to a supplier
- `scan_sessions`
  - Full scan sessions (stored in a background async task so responses stay fast)

### Backend configuration (environment variables)
Set these in **Hugging Face Space → Settings → Variables/Secrets** (recommended), or in `BACKEND/.env` for local development:

- `OPENWEATHER_API_KEY`
- `MONGODB_URI`
  - Example Atlas URI format:
    - `mongodb+srv://meatsafe_admin:<password>@meatsafecluster.s96idq2.mongodb.net/?appName=MeatSafeCluster`
- `LM_STUDIO_BASE_URL`
  - `http://<PC_LOCAL_IP>:1234/v1`
  - Note: this is intended for a LAN-connected PC. If you host the backend on Hugging Face, LM Studio is usually **not reachable** from that container; fallback will be used automatically.

Optional (legacy endpoints still present in the original codebase):
- `API_KEY` (defaults to `jannalyncruz`) for legacy key-protected endpoint(s)
- `OPENAI_KEY` if you still use legacy OpenAI-based analysis endpoints

### Running backend locally
From the repo root:
- Install deps:
  - `pip install -r BACKEND/requirements.txt`
- Start server:
  - `cd BACKEND`
  - `uvicorn main:app --reload`
- Open:
  - `http://127.0.0.1:8000/docs`

---

## Flutter mobile app (this repo root)

### One-time configuration
Edit:
- `lib/constants.dart`
  - `kBackendUrl`: set to your backend base URL (Hugging Face Space URL or local tunnel)
  - `kLmStudioBaseUrl`: placeholder only (backend uses LM Studio; mobile does not call it)

### Android permissions (location)
This app requests location permissions at runtime (geolocator). Ensure your Android manifest includes the appropriate permissions for location. If location is denied/unavailable, scans still work.

### Local storage (SQLite)
The app stores scan history in a SQLite database. A migration is included to add new PigmeatSafeAI fields without dropping tables.

### PDF report export
The PDF export includes:
- Scan summary (supplier + supplier risk)
- Classification result (label, confidence, decision)
- Environmental conditions (weather + climate risk)
- Transport details (risk + note)
- Shelf-life estimate
- AI Analysis (LLaMA explanation if available, otherwise findings)

### Run the app
- Install packages:
  - `flutter pub get`
- Run:
  - `flutter run`

### Build APK (example)
- `flutter build apk --release`

---

## Hosting on Hugging Face (backend)

If your team leader is hosting the backend:
1. Push the updated `BACKEND/` folder to the Space repository.
2. Set Space variables/secrets:
   - `OPENWEATHER_API_KEY`
   - `MONGODB_URI`
   - `LM_STUDIO_BASE_URL` (optional; safe fallback if unreachable)
3. Ensure the Space start command runs `BACKEND/main.py` (FastAPI) and includes the model file `meatalyzer_best_v1.pt`.

If you host it yourself:
- Do the same steps above in your own Space, then set `kBackendUrl` in `lib/constants.dart` accordingly.

---

## Troubleshooting

- **Supplier screen shows nothing**
  - Backend must have MongoDB configured and reachable; otherwise `/suppliers` returns an empty list.

- **Weather shows “Unavailable”**
  - Location permission may be denied, or OpenWeather request failed.
  - Backend will still return a valid response with `climate_risk="UNKNOWN"`.

- **AI Analysis shows “Expert System Analysis”**
  - LM Studio likely unreachable from the backend host. This is expected on hosted environments like Hugging Face.

- **App can’t reach backend**
  - Confirm `kBackendUrl` matches the deployed Space URL and the Space is running.

---

## Repository layout
- `BACKEND/` — FastAPI backend and services
- `lib/` — Flutter application code
- `android/`, `ios/`, `windows/`, `macos/`, `linux/`, `web/` — platform scaffolding
