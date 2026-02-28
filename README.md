# Intune Dashboard

A production-ready personal admin tool for managing Microsoft Intune devices remotely.
Consists of a **Python FastAPI backend** and a native **iOS SwiftUI app**.

---

## Project Structure

```
intune-dashboard/
├── backend/
│   ├── main.py            # FastAPI app, auth routes
│   ├── auth.py            # MSAL OAuth2, session management
│   ├── config.py          # Pydantic settings from .env
│   ├── graph_client.py    # Async Microsoft Graph API client
│   ├── models.py          # Pydantic data models
│   ├── routes/
│   │   ├── devices.py     # GET /devices, GET /devices/{id}
│   │   └── actions.py     # POST /actions/{id}/sync|restart
│   ├── requirements.txt
│   └── .env.example
└── ios/
    └── IntuneDashboard/
        ├── IntuneDashboard.xcodeproj/
        └── IntuneDashboard/
            ├── IntuneDashboardApp.swift
            ├── Info.plist              ← URL scheme registered here
            ├── Models/Device.swift
            ├── Networking/NetworkClient.swift
            ├── Utilities/
            │   ├── KeychainHelper.swift
            │   └── RelativeDate.swift
            ├── ViewModels/
            │   ├── AuthViewModel.swift
            │   ├── DevicesViewModel.swift
            │   └── DeviceDetailViewModel.swift
            └── Views/
                ├── LoginView.swift
                ├── ComplianceBadge.swift
                ├── DeviceRowView.swift
                ├── DeviceListView.swift
                ├── DeviceDetailView.swift
                └── SettingsView.swift
```

---

## 1. Azure App Registration

1. Go to [portal.azure.com](https://portal.azure.com) → **Microsoft Entra ID** → **App registrations** → **New registration**
2. **Name**: `Intune Dashboard`
3. **Supported account types**: Accounts in this organizational directory only (Single tenant)
4. **Redirect URI**: Web → `http://localhost:8000/auth/callback`
5. Click **Register**
6. Note down:
   - **Application (client) ID** → `AZURE_CLIENT_ID`
   - **Directory (tenant) ID** → `AZURE_TENANT_ID`

### Create a Client Secret

1. Go to **Certificates & secrets** → **New client secret**
2. Set an expiry, click **Add**
3. Copy the **Value** immediately → `AZURE_CLIENT_SECRET`

### Grant API Permissions

1. Go to **API permissions** → **Add a permission** → **Microsoft Graph** → **Application permissions**
2. Add the following permissions:
   - `DeviceManagementManagedDevices.ReadWrite.All`
   - `DeviceManagementManagedDevices.PrivilegedOperations.All`
   - `User.Read`
3. Click **Grant admin consent for [your org]** — this requires a Global Admin account

---

## 2. Backend Setup

```bash
cd backend
python -m venv venv
source venv/bin/activate          # Windows: venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env
```

Edit `.env` and fill in your Azure values:

```env
AZURE_TENANT_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
AZURE_CLIENT_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
AZURE_CLIENT_SECRET=your-secret-value
REDIRECT_URI=http://localhost:8000/auth/callback
SESSION_SECRET=replace-with-a-long-random-string
```

Start the server:

```bash
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

The API will be available at `http://localhost:8000`.
Interactive docs: `http://localhost:8000/docs`

### Backend API Summary

| Method | Path | Description |
|--------|------|-------------|
| GET | `/auth/login` | Redirect to Microsoft OAuth login |
| GET | `/auth/callback` | Handle OAuth callback, redirect to iOS app |
| GET | `/auth/status` | Check if session token is valid |
| POST | `/auth/logout` | Invalidate session token |
| GET | `/devices` | List all managed devices (`?platform=ios\|macos\|windows`) |
| GET | `/devices/{id}` | Get a single device's full details |
| POST | `/actions/{id}/sync` | Trigger a device sync/check-in |
| POST | `/actions/{id}/restart` | Trigger a remote device restart |

Device actions are logged to `backend/actions.log`.

---

## 3. iOS App Setup

### Prerequisites

- Xcode 15+
- macOS 13+
- A physical iOS 17+ device or Simulator

### Steps

1. Open the project in Xcode:
   ```bash
   open ios/IntuneDashboard/IntuneDashboard.xcodeproj
   ```

2. **Signing & Capabilities**:
   - Select the `IntuneDashboard` target
   - Under **Signing & Capabilities**, set your **Team** (Apple Developer account)
   - Xcode will manage provisioning automatically

3. **URL Scheme** — already configured in `Info.plist`:
   ```
   intuneadmin
   ```
   This is how the FastAPI backend redirects back to the app after OAuth login.

4. **Build & Run** on your device or Simulator (iOS 17+)

5. In the app, tap the **gear icon** → **Settings** and set the **Backend URL** to your running FastAPI instance (e.g. `http://192.168.1.x:8000` for local LAN access)

6. Tap **Sign in with Microsoft** — this opens an in-app browser for OAuth, then redirects back to the app automatically

---

## 4. How Authentication Works

```
iOS App                    FastAPI Backend             Microsoft
   │                            │                          │
   │  Open /auth/login          │                          │
   │ ──────────────────────────>│                          │
   │                            │  Redirect to MS login    │
   │                            │ ────────────────────────>│
   │                            │                          │
   │     User signs in with Microsoft account              │
   │                            │                          │
   │                            │<────────────────────────│
   │                            │  Auth code               │
   │                            │                          │
   │                            │  Exchange code for tokens│
   │                            │ ────────────────────────>│
   │                            │<────────────────────────│
   │                            │  Access + Refresh tokens │
   │                            │                          │
   │  intuneadmin://auth?token=XYZ                         │
   │<──────────────────────────│                          │
   │                            │                          │
   │  Store token in Keychain   │                          │
   │                            │                          │
   │  GET /devices              │                          │
   │  Authorization: Bearer XYZ │                          │
   │ ──────────────────────────>│                          │
```

---

## 5. Production Deployment

### Deploy Backend to a VPS or Azure App Service

1. Set environment variables in your hosting environment (not a `.env` file)
2. Update `REDIRECT_URI` to your production URL, e.g.:
   ```
   REDIRECT_URI=https://intune-api.yourdomain.com/auth/callback
   ```
3. Update the Redirect URI in the **Azure App Registration** portal to match
4. HTTPS is **required** for production OAuth flows
5. Run with a production ASGI server:
   ```bash
   uvicorn main:app --host 0.0.0.0 --port 8000 --workers 1
   ```
   > Single worker is intentional — the session store is in-memory and not shared across workers

### Point iOS App to Production

In the app Settings screen, update the Backend URL to your production HTTPS URL.

---

## 6. Audit Log

All device actions (sync and restart) are written to `backend/actions.log`:

```
2024-01-15T14:30:00+00:00 | action=sync | device_id=abc123 | device_name=Johns-iPhone
2024-01-15T14:35:00+00:00 | action=restart | device_id=def456 | device_name=Jane-MacBook
```

---

## Security Notes

- The session token is stored in the iOS **Keychain** — it is never written to disk or UserDefaults
- The FastAPI backend validates every request's Bearer token before touching Microsoft Graph
- Tokens are refreshed silently via MSAL's `acquire_token_silent` — no re-login required until the refresh token expires (typically 90 days)
- `NSAllowsArbitraryLoads` is set in Info.plist for local HTTP development; for production, remove this and use HTTPS exclusively
