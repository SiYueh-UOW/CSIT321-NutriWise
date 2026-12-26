# NutriWise â€” Google Sign-In Setup and Functional Testing Guide

**For:** NutriWise FYP developers and functional testers  
**Last updated:** 5 December 2026  
**Scope:** Flutter **Web (Chrome)** + FastAPI + local MySQL. This is **not** an Android/iOS or cloud-deployment guide.  
**Current status:** Google OAuth client created and configured by the backend developer; **successful end-to-end sign-in has not yet been confirmed by the testing team**.

> **Using ChatGPT to follow this guide?** Start with [Section 11](#11-how-to-use-chatgpt-as-your-testing-assistant). Give the AI this entire Markdown file and ask it to guide you **one step at a time**. The steps below are designed for Windows 11 and VS Code, but can be adapted for other environments.

---

## 1. What this feature does

NutriWise lets a user click **Continue with Google** instead of typing a NutriWise email and password.

```text
Google account â†’ Google's sign-in UI â†’ Google ID token
                                           â†“
Flutter Web â†’ POST /auth/google â†’ FastAPI validates token with Google
                                      â†“
                               Local MySQL database
                           (users + google_identities)
                                      â†“
                           NutriWise access token (JWT)
                                      â†“
                              User dashboard
```

According to the Google Sign-In integration code prepared for NutriWise:

- Flutter uses Google's rendered sign-in button (`google_sign_in` / `google_sign_in_web`).
- FastAPI verifies the Google **ID token** before creating or authenticating a user.
- A first-time Google account is created as a **regular USER**, not an admin.
- `google_identities` links a Google account to the NutriWise account using Google's subject ID.
- **Existing NutriWise email/password accounts are not automatically linked.** A Google sign-in attempt with the same email can return **HTTP 409**. Explicit account linking is a separate authenticated backend operation (`POST /auth/google/link`); the current login screen should not be assumed to implement it.

**Important:** A visible Google button proves only that the widget is displayed. A feature passes only when Google authentication succeeds and the NutriWise dashboard opens.

## 2. Shared project configuration (use these exact values)

| Setting | Value |
|---|---|
| GitHub repository | `https://github.com/SiYueh-UOW/CSIT321-NutriWise` |
| Google Cloud project name | `NutriWise-FYP` |
| Google Cloud project ID | `nutriwise-fyp-516714` |
| OAuth client type | **Web application** |
| OAuth client name | `NutriWise Flutter Web` |
| **Google OAuth Web Client ID** | `737123531065-e362i2pjajt39bmoj5qr1kjf039fshfs.apps.googleusercontent.com` |
| Flutter Web address | `http://localhost:7357` |
| Local FastAPI address | `http://127.0.0.1:8000` |
| MySQL schema | `nutriwise` |
| Database table count used by the backend developer | **31**, including `google_identities` |
| Application audience | External, in **Testing** mode |

**The Client ID is public** and may be stored in this guide or `frontend/web/index.html`. **It is NOT a Client Secret.** Never share or commit the OAuth **Client Secret**, database passwords, JWT signing key, SMTP passwords, Google ID tokens, or NutriWise JWT access tokens. Never upload `backend/.env` to GitHub or an AI assistant.

A different team member's computer may use the **same** `http://localhost:7357` address: `localhost` always means *that person's own machine*. The hostname **and port** must match the authorized origin in Google Cloud.

## 3. Before you start (tester checklist)

You need:

- [ ] Windows PC with **Git, Python, MySQL Server/MySQL Workbench, Flutter SDK, Chrome, and VS Code** installed.
- [ ] A local NutriWise project checkout with the **latest Google Sign-In code**.
- [ ] A working local `nutriwise` MySQL schema and your own local `backend/.env`.
- [ ] Your **Google account email added as an OAuth test user** by the Google Cloud project owner.
- [ ] Preferably, a Google account email **not already registered** as an ordinary NutriWise email/password user. See Section 8 for why.

### Important: check the GitHub branch first

**The project owner must push and merge the Google Sign-In implementation before it is available to teammates.** A README alone does not implement the feature.

In VS Code, open a terminal in your repository root:

```powershell
git branch --show-current
git status
git pull origin main
```

**Only run `git pull origin main` if you intend to update the current `main` branch and have dealt with any uncommitted changes.** Otherwise coordinate with the team before switching or pulling. If Google Sign-In is still only on `feature/backend-development`, use the branch the team has approved for testing.

From the repository root, verify these files exist:

```powershell
Test-Path backend\app\routers\google_auth.py
Test-Path frontend\lib\auth\google_sign_in_action_web.dart
Test-Path backend\database\nutriwise_missing_auth_features.sql
```

All three should normally return `True`. If any return `False`, **stop** and ask the backend developer whether the Google Sign-In changes have reached your branch. Do not create replacement code based solely on this guide.

## 4. Google Cloud access â€” project owner vs. tester

**Tester:** Send the Google email address you plan to use to the backend developer or Google Cloud project owner. You do **not** need to send your Google password or verification code.

**Project owner:**

1. Open [Google Auth Platform â€” Audience](https://console.cloud.google.com/auth/audience?project=nutriwise-fyp-516714).
2. Confirm the project is `NutriWise-FYP` and the application is in **Testing** mode.
3. Under **Test users**, select **Add users** and add the tester's Google email; save.
4. Open [Google Auth Platform â€” Clients](https://console.cloud.google.com/auth/clients?project=nutriwise-fyp-516714) and select `NutriWise Flutter Web`.
5. Confirm **Authorized JavaScript origins** include `http://localhost:7357`. `http://127.0.0.1:7357` is a separate origin and can also be added if required. Do **not** add private LAN or personal home IP addresses.

Only authorized test users should be expected to sign in during the current testing stage. The project owner can add teammates later.

## 5. MySQL setup â€” check the table before testing

**Do not assume downloading GitHub updates your MySQL database.** Git downloads SQL files; it does not execute them.

Open **MySQL Workbench** and run:

```sql
USE nutriwise;

SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'nutriwise' AND table_type = 'BASE TABLE';

SHOW TABLES LIKE 'google_identities';
SELECT name, access_type, status FROM roles;
```

Expected for the current developer environment:

- The schema has **31 tables** (this count is context, not a strict requirement if the team later adds migrations).
- `google_identities` exists.
- There is an active `USER` role. The Google account-creation endpoint requires this role.

### If you have only 28 tables

You likely have not executed the newer authentication migration. **Back up your local development database first.** Then, if `google_identities` and the other two newer authentication tables are absent, review and execute this checked-in SQL file in MySQL Workbench:

`backend/database/nutriwise_missing_auth_features.sql`

This migration defines `admin_notification_preferences`, `google_identities`, and `reset_code_attempts` using `CREATE TABLE IF NOT EXISTS`. It assumes the base schema, roles, and previous migrations already exist. Do **not** rerun the base schema, drop tables, or import seed data over an existing database just to get 31 tables.

If the migration fails, capture the SQL error and ask the backend developer before making schema changes.

## 6. Start FastAPI â€” Terminal 1

**File to configure (on your own computer):** `backend/.env`

If the file does not exist, create it from `backend/.env.example` and fill in your **own** existing local database and JWT settings. Keep your local database URL and other secrets private.

Add this setting (or replace an existing blank value):

```dotenv
GOOGLE_CLIENT_ID=737123531065-e362i2pjajt39bmoj5qr1kjf039fshfs.apps.googleusercontent.com
```

Do **not** add the OAuth Client Secret.

### Start the backend

From the repository root, open **Terminal 1** in VS Code:

```powershell
cd backend
```

If you already have a working `.venv`, use it. If this is a fresh checkout, create one and install the backend dependencies:

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Then run:

```powershell
.\.venv\Scripts\python.exe -m uvicorn app.main:app --reload
```

Keep Terminal 1 running. Test these URLs:

- [FastAPI health](http://127.0.0.1:8000/health) â€” expected `{"status":"ok"}`.
- [FastAPI Swagger UI](http://127.0.0.1:8000/docs) â€” should list **`POST /auth/google`** (and possibly `POST /auth/google/link`).

If `POST /auth/google` is absent, the checkout likely lacks the Google authentication router or it is not registered in `backend/app/main.py`. Ask the backend developer to confirm the branch, rather than guessing at code changes.

If FastAPI reports missing modules such as `google.auth` or `requests`, check the current `backend/requirements.txt` and ensure it includes the dependencies required by `google_auth.py` (notably `google-auth` and its HTTP transport dependencies). Report the exact error before changing dependency versions.

## 7. Start Flutter Web â€” Terminal 2

Check `frontend/web/index.html`. Its `<head>` should contain **one** Google client meta tag with the same Client ID:

```html
<meta name="google-signin-client_id" content="737123531065-e362i2pjajt39bmoj5qr1kjf039fshfs.apps.googleusercontent.com">
```

If the tag already exists, **edit it**, rather than creating a duplicate. This is the client ID recognized by the Flutter web Google Sign-In plugin.

Open **Terminal 2** in VS Code. From the repository root:

```powershell
cd frontend
flutter pub get
flutter run -d chrome --web-hostname localhost --web-port 7357 --dart-define=GOOGLE_CLIENT_ID=737123531065-e362i2pjajt39bmoj5qr1kjf039fshfs.apps.googleusercontent.com --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

The `--dart-define=GOOGLE_CLIENT_ID=...` argument is **required by the Google Sign-In widget in the prepared NutriWise code**. Adding only the HTML meta tag is not sufficient for that implementation.

Keep both terminals running. Chrome should open `http://localhost:7357`.

**Note:** This specific Google Sign-In code is for Flutter **Web (Chrome)**. Native Android/iOS Google Sign-In would need separate OAuth setup.

## 8. Functional tests â€” what to click and what should happen

**Before testing:** Use a Google email that has been added to the OAuth **Test users** list. For the **first successful registration test**, prefer an email that has **never** been registered in NutriWise.

### Test A â€” New Google user signs in

1. Open `http://localhost:7357`.
2. On the NutriWise login screen, click **Continue with Google**.
3. Choose the approved Google test account and complete Google's prompts if displayed.
4. **Expected:** Google supplies an ID token; FastAPI verifies it; NutriWise creates the regular user if necessary and opens the **user dashboard**.
5. The backend should return a NutriWise access token; **do not paste or share it**.

### Test B â€” Existing Google identity signs in again

1. Log out of NutriWise.
2. Click **Continue with Google** again using the **same** Google account.
3. **Expected:** The existing NutriWise user is recognized, no duplicate user is created, and the dashboard opens.

### Test C â€” Existing email/password account (known limitation)

If your Google email is already used by a NutriWise **email/password** account but has never been explicitly linked, the backend may return **HTTP 409**:

> An account already uses this email. Sign in with its password and link Google first.

**This is an expected safety restriction**, not proof that OAuth configuration failed. For the first Google sign-in test, use a different authorized Google account that is not already in NutriWise. Do not delete an existing NutriWise account just to make the test pass. Explicit account linking requires an authenticated backend operation and should be tested as a separate feature.

### Test D â€” Optional database verification (backend developer)

After a *new* Google user successfully signs in, open MySQL Workbench and run a read-only query. Replace the sample email with the test account's email **locally**, not in public screenshots:

```sql
USE nutriwise;
SELECT u.user_id, u.email, u.account_status, g.created_at
FROM users AS u
JOIN google_identities AS g ON g.user_id = u.user_id
WHERE u.email = 'TEST_GOOGLE_EMAIL@example.com';
```

**Expected:** One linked row for the Google-created NutriWise account. Never disclose or post the Google subject identifier (`google_sub`), password hashes, Google ID tokens, or NutriWise access tokens.

### Test checklist

- [ ] `POST /auth/google` appears in Swagger UI.
- [ ] MySQL `google_identities` table exists.
- [ ] Google button is visible at `http://localhost:7357`.
- [ ] An authorized Google test account can open account selection.
- [ ] A new Google account reaches the **user dashboard**.
- [ ] The new user and identity are linked in MySQL.
- [ ] Logout and login again using the same Google account succeeds.
- [ ] No duplicate user record is created.
- [ ] Existing password-account email is handled safely (no silent account takeover).

**Pass condition:** A new authorized Google account completes sign-in, is recognized by FastAPI/MySQL, and reaches the NutriWise user dashboard; subsequent login also succeeds.

## 9. Troubleshooting â€” match the symptom before changing anything

| Symptom | Likely cause / next action |
|---|---|
| Google button doesn't appear / says client ID required | Confirm `--dart-define=GOOGLE_CLIENT_ID=...`, `index.html` meta tag, and correct branch; stop/restart Flutter after changes. |
| `origin_mismatch`, Error 400 | Open **exactly** `http://localhost:7357`; confirm this origin in Google Auth Platform â†’ Clients. `localhost` and `127.0.0.1` are not interchangeable. |
| `access_blocked`, app in Testing mode, unverified-user warning | Ask the project owner to add the **exact selected Google email** under Audience â†’ Test users. |
| Google account selection opens but NutriWise doesn't navigate | Inspect Chrome console, the Flutter terminal, FastAPI terminal, and relevant HTTP response. Avoid copying tokens. |
| HTTP **503**: Google login not configured | Check `GOOGLE_CLIENT_ID` in **local** `backend/.env` and restart FastAPI. |
| HTTP **401**: Invalid Google identity token | Confirm backend and Flutter use the same Client ID; check OAuth origin, sign in again for a fresh token. |
| HTTP **409**: Email already exists | The Google email has an existing NutriWise password account. Use a new email for first-time sign-in or coordinate explicit account linking. |
| HTTP **403**: Account suspended | Ask an admin/backend developer to inspect the existing user's status and role. |
| HTTP **500** mentioning role not configured | Check that an active `USER` role exists in MySQL. |
| Backend cannot start: missing Python module | Install the project's `requirements.txt` in the correct `.venv`; report the exact missing dependency. |
| FastAPI missing `POST /auth/google` | Confirm the Google router is committed, present in this branch, and registered in `main.py`. |
| API/network/CORS error | Check backend on `http://127.0.0.1:8000`, Flutter at `http://localhost:7357`, and that local CORS is enabled. |
| Flutter runs on a random port | Stop Flutter; restart with `--web-hostname localhost --web-port 7357`. |
| MySQL shows 28 tables and Google registration fails | Check `google_identities`; back up and apply `nutriwise_missing_auth_features.sql` if required. |

**Security note:** Never paste raw Google ID tokens, NutriWise bearer tokens, `.env` content, Client Secrets, JWT signing secrets, SMTP credentials, or database passwords into AI chats, GitHub issues, screenshots, or group chats. The **Client ID in Section 2 is safe to share**.

## 10. What to report to the team

Copy this template and fill in the results:

```text
NutriWise Google Sign-In Test Report
Tester: [name or initials]
Date: [date]
Branch / last commit: [e.g., main / git log -1 --oneline]
Flutter URL: http://localhost:7357
FastAPI URL: http://127.0.0.1:8000
OAuth test user added: Yes / No / Unsure
Was this Google email already registered in NutriWise? Yes / No / Unsure
Google button visible: Pass / Fail
Google account selection: Pass / Fail
Dashboard opened: Pass / Fail
MySQL identity verified (if checked): Pass / Fail / Not checked
Repeat Google sign-in: Pass / Fail / Not checked
Exact error message or HTTP status (if any): [redacted]
Screenshots/logs: [secrets and personal details hidden]
```

A failure is useful too: report **which step failed** and the **exact error message** without exposing account credentials or tokens. Do not change backend code or SQL merely to make a test pass without consulting the backend developer.

## 11. How to use ChatGPT as your testing assistant

1. Download/open this Markdown file.
2. Upload it to ChatGPT along with the appropriate NutriWise project files **only if needed**. Do **not** upload `.env`, Client Secrets, passwords, API tokens, or other credentials.
3. Copy the following prompt into ChatGPT:

```text
I am a functional tester on the NutriWise FYP project. I have uploaded
GOOGLE_SIGNIN_TESTING.md, which contains the project's actual Google OAuth
Web Client ID and the local setup instructions.

Please guide me through this README ONE STEP AT A TIME using Windows 11,
VS Code, Flutter Web (Chrome), FastAPI, MySQL Workbench, and GitHub.

At each step:
1. Tell me the exact folder, file, command, or button to use.
2. Explain what successful output looks like.
3. Ask me to share only the non-secret result or a redacted screenshot.
4. Wait for me to finish before moving to the next step.
5. If I receive an error, diagnose that error from what I actually show you;
   don't guess or tell me to rebuild my database.
6. Do not ask me to share .env files, passwords, client secrets, Google ID
   tokens, NutriWise JWT tokens, or database credentials.
7. Preserve my team's current Flutter UI and backend implementation.

Start by helping me confirm that the correct branch includes Google Sign-In,
then check OAuth test-user access, MySQL, FastAPI, and Flutter in that order.
```

**If the code on your computer differs from this README:** The current checked-out source code is authoritative for implementation details. Ask the backend developer which branch or commit should be tested before changing code.

## 12. Maintainer handover / limits

- The Google Cloud **project owner** manages the OAuth client and test-user list. Teammates do not need owner access.
- The same OAuth **Client ID** works on each teammate's computer using the registered `localhost:7357` origin.
- Each tester needs their **own local MySQL database** and private `backend/.env` configuration.
- Google Sign-In **is not considered functionally complete** until the team reports a successful end-to-end login.
- Do not mark native Android/iOS sign-in, production cloud hosting, or automatic linking of existing email/password accounts as tested: they are outside this guide.
- If the Google Sign-In code has not yet been pushed/merged, **finish that handover first**. The Client ID and this README cannot replace the missing source files.

## Official references

- [Google Identity Services â€” obtaining a web Client ID and JavaScript origins](https://developers.google.com/identity/gsi/web/guides/get-google-api-clientid)
- [Google Cloud â€” OAuth app audience and test users](https://support.google.com/cloud/answer/15549945)
- [Flutter `google_sign_in_web` integration instructions](https://pub.dev/documentation/google_sign_in_web/latest/)
- [Google Cloud â€” OAuth Clients for NutriWise-FYP](https://console.cloud.google.com/auth/clients?project=nutriwise-fyp-516714) *(project owner access required)*
