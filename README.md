# SmartSchool OS

Flutter frontend + Java (Spring Boot) backend implementing the latest `SmartSchool OS prototype (1).html` design, backed by **Supabase** and **free AI**.

## Architecture
- **Flutter app** (`flutter_app/`): sign-in / sign-up, profile & password change, Admin user management (CRUD), role-based dashboards for Admin, Teacher, Parent, Student, Principal, HOD, Accountant, Transport, Super Admin. Polls the backend every 10s for near-real-time updates.
- **Java backend** (`backend/`): Spring Boot REST API with BCrypt password hashing + JWT (`Authorization: Bearer <token>`), role checks, and business logic for attendance, fees, leave, notices, remedial, exams, homework, bus, admissions, pricing, AI drafts.
- **Supabase Postgres (500MB free)**: stores `users` (login accounts/roles) and `app_state` (small JSON snapshot). Tables are created automatically by Hibernate (`ddl-auto=update`).
- **Supabase Storage (1GB free file storage)**: stores `smartschool.xlsx` (full Excel snapshot of the school data) in bucket `smartschool`. On startup the backend restores from this Excel file if the DB row is empty; every change updates both Postgres and the Excel file in Supabase Storage.
- **Free AI**: Ollama locally by default; OpenAI-compatible free tier (e.g. Groq) via env vars; deterministic offline fallback if no model is reachable.
- **Free hosting**: Render (Docker web service) for the Java API + GitHub Pages for Flutter web via GitHub Actions.

---

## 1) Set up Supabase (free)
1. Create a project at https://supabase.com and wait for it to be ready.
2. **Database → Connect → Session pooler / Direct connection**: copy the JDBC URL, e.g.
   `jdbc:postgresql://db.<project-ref>.supabase.co:5432/postgres?sslmode=require`
   and your DB password (Settings → Database → Database password).
3. **Storage → Buckets → New bucket**: name `smartschool` (public or private; private works with the service-role key).
4. **Settings → API**: copy **Project URL** (`https://<project-ref>.supabase.co`) and **service_role** key. Keep the service-role key **secret, backend only** — never put it in Flutter.
5. After the first backend start, if Supabase created `public.users`/`public.app_state` with RLS enabled, disable RLS on those two tables (the backend connects as `postgres` and uses its own auth):
   ```sql
   alter table public.users disable row level security;
   alter table public.app_state disable row level security;
   ```

## 2) Configure Render (free)
Connect the repo and create the Web Service (`render.yaml` blueprint, root `backend`, Docker, Free). In **Render → Environment**, set:

| Key | Value |
|---|---|
| `SPRING_DATASOURCE_URL` | `jdbc:postgresql://db.<ref>.supabase.co:5432/postgres?sslmode=require` |
| `SPRING_DATASOURCE_USERNAME` | `postgres` |
| `SPRING_DATASOURCE_PASSWORD` | your Supabase DB password |
| `SUPABASE_URL` | `https://<ref>.supabase.co` |
| `SUPABASE_SERVICE_KEY` | your Supabase `service_role` key |
| `SUPABASE_STORAGE_BUCKET` | `smartschool` |
| `APP_JWT_SECRET` | a long random string (32+ chars) |
| `APP_ADMIN_EMAIL` | `admin@your-school.com` |
| `APP_ADMIN_PASSWORD` | strong initial admin password (change after first login) |
| `APP_ADMIN_NAME` | `School Admin` |
| `AI_PROVIDER` | `openai` for Groq, or leave unset for Ollama/offline |
| `AI_BASE_URL` | `https://api.groq.com/openai` |
| `AI_MODEL` | `llama-3.3-70b-versatile` |
| `AI_API_KEY` | your Groq key |

> Render free services sleep when idle; first request after sleep can take ~30–60s.
> If you ever expose an API key in chat, rotate it in the provider dashboard.

## 3) Deploy Flutter web to GitHub Pages (free)
1. GitHub repo **Settings → Pages → Source = GitHub Actions**.
2. **Settings → Secrets and variables → Actions**, add:
   - `RENDER_API_URL` = `https://smartschool-api-427n.onrender.com` (no trailing slash)
   - `RENDER_DEPLOY_HOOK_URL` = optional Render deploy hook URL
3. Push to `main`. The workflow builds Flutter web with `--dart-define=API_BASE_URL=$RENDER_API_URL/api` and publishes it.
4. App URL: `https://arun-personal-login.github.io/SmartSchoolOs/`.

`netlify.toml` is also included if you prefer Netlify (set `API_BASE_URL`).

---

## Run locally
Requires Java 17+, Maven, Flutter SDK, and either local Postgres/Supabase credentials.

```powershell
cd E:\SmartSchoolOS\backend
$env:SPRING_DATASOURCE_URL="jdbc:postgresql://db.<ref>.supabase.co:5432/postgres?sslmode=require"
$env:SPRING_DATASOURCE_PASSWORD="<db password>"
$env:SUPABASE_URL="https://<ref>.supabase.co"
$env:SUPABASE_SERVICE_KEY="<service_role key>"
$env:APP_JWT_SECRET="a-long-random-local-secret-key-32-chars"
mvn spring-boot:run
```
Backend: `http://localhost:8080/api` (`/api/health`). A default Super Admin is seeded on first start using `APP_ADMIN_EMAIL` / `APP_ADMIN_PASSWORD` (defaults `admin@smartschool.local` / `Admin@123`).

```powershell
cd E:\SmartSchoolOS\flutter_app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8080/api
```
Default (no define) is `http://10.0.2.2:8080/api` for Android emulator.

## Default sign-in
- Email: `admin@smartschool.local` (or your `APP_ADMIN_EMAIL`)
- Password: `Admin@123` (or your `APP_ADMIN_PASSWORD`)
- Use **Profile → Change password** immediately after first login.
- **Admin / Super Admin → Users** lets you create, edit, enable/disable, reset password, and delete real login accounts. New users can also self-register from the sign-in screen.

## Key API endpoints
All `/api/*` endpoints except the three below require `Authorization: Bearer <token>`:
- Public: `GET /api/health`, `POST /api/auth/login`, `POST /api/auth/register`
- Auth: `GET /api/auth/me`, `POST /api/auth/change-password`
- User management (Admin/Super Admin): `GET/POST /api/users`, `PUT/DELETE /api/users/{id}`
- State: `GET /api/bootstrap`, `GET /api/state`
- File storage (Admin/Super Admin): `GET /api/storage`, `GET /api/storage/excel` (downloads the Excel snapshot)
- School actions: `POST /api/attendance`, `/api/attendance/period`, `/api/fees/pay`, `/api/leave`, `/api/leave/{id}/decision`, `/api/notices/holiday`, `/api/scan`, `/api/remedial/create`, `/api/remedial/send`, `/api/homework`, `/api/homework/{id}/submit`, `/api/homework/{id}/grade`, `/api/exams/publish`, `/api/bus/next`, `/api/admissions`, `/api/admissions/{index}/advance`, `/api/scope`, `/api/language`, `/api/ask`, `/api/ai/draft`, `/api/reset`

## Notes
- Supabase free tier gives 500MB Postgres + 1GB Storage. The DB holds small rows; the Excel workbook lives in Supabase Storage and is uploaded on every mutation.
- CORS is enabled for `/api/**` so GitHub Pages / Netlify can call the Render API.
- Reference prototype: `C:\Users\dell\Downloads\SmartSchool OS prototype (1).html`.
