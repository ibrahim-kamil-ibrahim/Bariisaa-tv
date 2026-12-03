# Parent PIN identity verification (Email · SMS · Fayda National ID)

The Parent PIN is a 4–6 digit code used to confirm a grown-up for parent actions. It is created,
changed and recovered only after a successful identity verification. Parents can verify with an
**email code**, an **SMS code**, or a **National ID (Fayda / eSignet)**.

All three methods issue the same short-lived `verificationToken` that
`POST /parent-pin/set` and `POST /parent-pin/reset` accept.

---

## 1. User flow

```text
Parent Zone
  → Parent PIN
      ├─ PIN not set  → Create PIN
      └─ PIN set      → Change PIN / Forgot PIN?
            ↓
      Verify identity
        ├─ Email code   → 6-digit code → verified
        ├─ SMS code     → 6-digit code → verified
        └─ National ID  → Consent → Fayda (in-app browser) → verified
            ↓
      Choose / confirm new PIN
            ↓
      POST /parent-pin/set or /reset (verificationToken)
            ↓
      PIN saved
```

- The PIN screens are reachable **only from Parent Zone**, never from a child-facing screen.
- Guest mode cannot use a PIN or National ID. The screen offers **Sign in** instead.
- Email/SMS require a **verified** email/phone on the account. If one is missing, the method tile is
  disabled and the UI points to Edit Profile.

## 2. National ID flow

1. Parent taps **Verify with National ID**.
2. **Consent screen** (`NationalIdConsentScreen`)
   - What is checked, why (adult parent), and exactly what is never stored.
   - Explicit checkbox; **Continue** is disabled until accepted.
   - Back arrow is always visible; “Use email or SMS instead” is always available.
3. App calls `GET /auth/national-id/start` (authenticated).
   - Backend generates `state`, `nonce` and a PKCE `code_verifier`, stores them for 10 minutes and
     returns the Fayda authorization URL.
4. The app opens the URL in an in-app WebView (`NationalIdBrowserScreen`).
   - The browser never receives a client secret or private key.
   - The redirect URI (`bariisaatv://fayda-callback` by default) is intercepted locally.
5. App posts `{ code, state }` to `POST /auth/national-id/callback`.
   - Backend exchanges the code at the token endpoint using `client_secret` or
     `private_key_jwt`, validates the ID token, checks `nonce`, links the hashed `sub`, and returns a
     `verificationToken` (10 minutes, single use).
6. App continues to PIN entry and calls `/parent-pin/set` or `/parent-pin/reset`.

If Fayda is unreachable, misconfigured, or rejects the identity, the app shows a calm message with
**Use email or SMS** — the parent is never blocked from recovering access.

## 3. API

All endpoints require a bearer access token.

| Method | Path | Body | Returns |
|---|---|---|---|
| GET | `/parent-pin/status` | — | `pinSet`, `nationalIdLinked`, `methods` |
| POST | `/parent-pin/verification/email/start` | — | `channel`, masked `sentTo`, `expiresAt` |
| POST | `/parent-pin/verification/phone/start` | — | `channel`, masked `sentTo`, `expiresAt` |
| POST | `/parent-pin/verification/code/verify` | `{ channel: "email"\|"sms", code }` | `verificationToken`, `method`, `expiresAt` |
| GET | `/auth/national-id/start` | — | `authorizationUrl`, `state`, `nonce`, `redirectUri`, `expiresAt` |
| POST | `/auth/national-id/callback` | `{ code, state }` | `verificationToken`, `method: "national_id"`, `expiresAt` |
| POST | `/parent-pin/set` | `{ pin, verificationToken }` | `{ pinSet: true }` |
| POST | `/parent-pin/reset` | `{ pin, verificationToken }` | `{ pinSet: true }` |
| POST | `/parent-pin/verify` | `{ pin }` | `{ valid: true }` or 400 |

## 4. Data stored (data minimisation)

New tables (migration `20261117000001_add_parent_pin_national_id`):

| Table | Fields | Notes |
|---|---|---|
| `parent_pins` | `userId`, `pinHash`, timestamps | bcrypt (cost 12); plain PIN never stored |
| `parent_identity_links` | `userId`, `method`, `subjectHash`, `verifiedAt`, `lastVerifiedAt` | `subjectHash = HMAC-SHA256(sub, pepper)`; unique per user **and** per subject |
| `parent_verification_tokens` | `userId`, `tokenHash`, `method`, `expiresAt`, `usedAt` | only SHA-256 hash of the token |
| `national_id_auth_requests` | `state`, `nonce`, `codeVerifier`, `redirectUri`, `expiresAt`, `usedAt` | PKCE material for 10 minutes, single use |

**Never stored:** the raw ID number (FIN/FAN), name, photo, address, birthdate, ID token or access
token. Audit events contain only a reason code (for example `subject_mismatch`), never the subject.

## 5. Security rules

- **PKCE S256**, `state` and `nonce` generated server-side, single use, 10-minute expiry.
- **ID token validation:** signature against provider JWKS, issuer, audience, expiry (±60s), nonce.
- **One subject per account:** a different `sub` for an already-linked account is rejected.
- **One account per subject:** the unique `subjectHash` prevents linking the same Fayda identity to
  another parent account.
- **Age check (optional):** if the ID token contains `birthdate`, under-18 identities are rejected.
- **Rate limit:** 5 failed National ID attempts per account per hour (audit-log based). Further
  attempts return 429 with a calm message.
- **Audit events:** `PARENT_NATIONAL_ID_STARTED`, `..._LINKED`, `..._VERIFIED`, `..._FAILED`
  (with reason), `PARENT_EMAIL_CODE_SENT`, `PARENT_SMS_CODE_SENT`, `PARENT_EMAIL_VERIFIED`,
  `PARENT_SMS_VERIFIED`, `PARENT_PIN_SET`, `PARENT_PIN_RESET`.
- **Fallback:** provider/config/network failures return 503 and the UI offers email/SMS.
- **Secrets:** client secret / private key stay in backend environment variables only.

## 6. Configuration

Backend environment (see `backend/.env.example`):

```dotenv
FAYDA_ISSUER=https://esignet.example.gov.et
FAYDA_AUTHORIZATION_ENDPOINT=https://esignet.example.gov.et/authorize
FAYDA_TOKEN_ENDPOINT=https://esignet.example.gov.et/token
FAYDA_JWKS_URI=https://esignet.example.gov.et/.well-known/jwks.json
FAYDA_CLIENT_ID=parent-pin-client
FAYDA_CLIENT_SECRET=            # or use private_key_jwt below
FAYDA_PRIVATE_KEY=              # PEM, \n escaped
FAYDA_PRIVATE_KEY_ALG=RS256
FAYDA_KEY_ID=
FAYDA_REDIRECT_URI=bariisaatv://fayda-callback
FAYDA_SCOPE=openid profile
FAYDA_TIMEOUT_MS=15000
PARENT_ID_SUBJECT_PEPPER=       # long random string, never rotate without re-linking
```

Register `FAYDA_REDIRECT_URI` in the Fayda client. The app intercepts exactly this URI inside the
in-app browser; no custom-scheme OS registration is required.

## 7. Mobile screens and routes

| Route | Screen | Purpose |
|---|---|---|
| `/parent-pin` | `ParentPinScreen` | Status, create/change/forgot PIN, PIN entry |
| `/verify-identity` | `ParentIdentityScreen` | Method chooser, code entry, success, error/fallback |
| `/national-id/consent` | `NationalIdConsentScreen` | Consent + “continue to Fayda” |
| `/national-id/browser` | `NationalIdBrowserScreen` | In-app WebView handoff + redirect interception |

Entry point: **Profile → Parent Zone → Parent PIN** (`ParentZoneScreen._pinCard`).

## 8. Tests

`backend/src/modules/parent-pin/parent-pin.test.ts` covers:

- authorization URL contains state, nonce and PKCE S256
- unknown and expired `state` rejected (and logged)
- wrong nonce rejected
- expired ID token rejected
- ID token signed by the wrong key rejected
- mismatched subject rejected with `subject_mismatch`
- happy path links the HMAC subject and **does not store the raw ID**
- under-18 identity rejected when `birthdate` is present
- 5 failed attempts in an hour are throttled (429)
- email/SMS code issue a 10-minute verification token
- missing verified phone falls back with a calm error
- verification token is single-use and expiry is enforced
- PIN is bcrypt-hashed, never stored in plain text

Run:

```bash
cd backend
npx jest src/modules/parent-pin --runInBand
npm run build
```

## 9. Deployment checklist

1. Apply the Prisma migration (`npx prisma migrate deploy`) during a maintenance window.
2. Add the `FAYDA_*` variables and a long random `PARENT_ID_SUBJECT_PEPPER` to the production
   environment, then restart the API.
3. Register the redirect URI with Fayda and confirm the client can use `client_secret` or
   `private_key_jwt`.
4. Verify the JWKS URL and issuer match the ID tokens exactly (trailing slash included).
5. Smoke test: status → email code → verify → set PIN; repeat with SMS; repeat with National ID in
   the provider sandbox.
6. Confirm the audit log receives `PARENT_NATIONAL_ID_VERIFIED` and no raw ID value appears in any
   log or database row.

## 10. Known limits

- The app does not replace the existing math gate with the PIN yet; the PIN is available and
  enforced for PIN management. Switching `ParentalGate` to PIN-first is a follow-up.
- Email/SMS templates reuse the existing OTP email/SMS senders.
- Fayda sandbox credentials are required to exercise the real provider end-to-end.
