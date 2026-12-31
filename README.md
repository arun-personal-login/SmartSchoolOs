# SmartSchool OS

Flutter frontend + Java (Spring Boot) backend implementation of the `SmartSchool OS prototype.html` concept.

## What this includes
- **Flutter app** (`flutter_app/`): role-based dashboards for Admin, Teacher, Parent, Student, Principal, HOD, Accountant, Transport, Super Admin.
- **Java backend** (`backend/`): REST API that owns the sample school state (attendance, fees, leave, notices, remedial, exams, homework, bus, admissions, pricing, AI drafts).
- **Free AI** (no paid key required): the backend calls **Ollama** locally by default (`llama3.2`). If no model/server is available, it falls back to a deterministic offline draft generator so the app still works.
- **Auto-deploy (free)**: GitHub Actions builds the backend + Flutter web; Render hosts the Java API (Docker, free); GitHub Pages hosts the Flutter web (free).

## Auto-deploy to free servers (recommended)

### 1) Put the code on GitHub
```powershell
cd E:\SmartSchoolOS
git init
git add .
git commit -m "SmartSchool OS: Flutter + Java + free AI"
git branch -M main
git remote add origin https://github.com/<you>/<repo>.git
git push -u origin main
```

### 2) Deploy the Java backend to Render (free)
1. Sign in to https://render.com with GitHub.
2. **New +** → **Blueprint** → select this repo (Render reads `render.yaml`).
   - Or **New +** → **Web Service** → connect repo, root `backend`, Runtime **Docker**, Plan **Free**.
3. After it deploys, note the URL, e.g. `https://smartschool-api.onrender.com`.
4. Check health: `https://smartschool-api.onrender.com/api/health`.

> Render free web services sleep when idle; the first request may take ~30-60s to wake.

### 3) Auto-deploy the Flutter web to GitHub Pages (free)
1. In GitHub repo: **Settings → Pages → Source = GitHub Actions**.
2. In **Settings → Secrets and variables → Actions**, add:
   - `RENDER_API_URL` = `https://smartschool-api.onrender.com` (your Render URL, no trailing slash)
   - `RENDER_DEPLOY_HOOK_URL` = (Render service → Settings → Deploy Hook) — optional. Render already auto-deploys on push when the repo is connected; the hook is only needed if you want the GitHub workflow to trigger it explicitly.
3. Push to `main` (or run the workflow manually). The workflow builds Flutter web with `--dart-define=API_BASE_URL=$RENDER_API_URL/api` and publishes to Pages.
4. Your app URL: `https://<you>.github.io/<repo>/`.

### 4) (Optional) Netlify instead of GitHub Pages
`netlify.toml` is included. In Netlify, import the repo and set env var `API_BASE_URL=https://<your-render-service>.onrender.com/api`.

## Run locally

### Java backend
Requires Java 17+ and Maven.
```powershell
cd E:\SmartSchoolOS\backend
mvn spring-boot:run
```
Backend: `http://localhost:8080/api` (`/api/health`, `/api/bootstrap`).

### Flutter app
Requires Flutter SDK.
```powershell
cd E:\SmartSchoolOS\flutter_app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8080/api
```
Default (no define) is `http://10.0.2.2:8080/api` for Android emulator.

## Free AI options
**Option A (recommended, fully free/local, private):** install Ollama and run:
```powershell
ollama pull llama3.2
ollama serve
```
The backend defaults to `http://localhost:11434` and model `llama3.2`.

**Option B (free-tier cloud, OpenAI-compatible):** set env vars (Render dashboard / local shell):
```powershell
$env:AI_PROVIDER="openai"
$env:AI_BASE_URL="https://api.groq.com/openai"   # or another OpenAI-compatible free tier
$env:AI_MODEL="llama-3.3-70b-versatile"
$env:AI_API_KEY="your_free_key"
```

**Option C (no model at all):** default. AI draft buttons use the built-in offline fallback (works on Render free with no extra services).

## Key API endpoints
- `GET /api/bootstrap` — full sample state
- `POST /api/login` — demo OTP login (code `123456`)
- `POST /api/attendance`, `/api/fees/pay`, `/api/leave`, `/api/notices/holiday`
- `POST /api/scan`, `/api/remedial/create`, `/api/remedial/send`
- `POST /api/homework`, `/api/exams/publish`, `/api/bus/next`
- `POST /api/ask` — grounded "Ask school" answer (uses free AI + circular context)
- `POST /api/ai/draft` — free AI draft (`kind`: notice|remark|remedial|brief|answer_sheet)
- `POST /api/reset` — restore sample data

## Notes
- All data is in-memory sample data (resets on backend restart/sleep). Production would add real auth, a DB, role permissions, file storage, and tests.
- The prototype HTML reference: `C:\Users\dell\Downloads\SmartSchool OS prototype.html`.
- CORS is open for `/api/**` so the GitHub Pages/Netlify frontend can call the Render API.
