# Health Tracker — Firebase Cloud Functions Backend

This folder contains **ready-to-deploy, NOT yet deployed** Firebase Cloud Functions v2 (Node.js 20) for Health Tracker:

1. **`analyzeFood`** — Multi-item AI meal photo analysis (Gemini Vision + optional USDA FoodData Central nutrition lookup).
2. **`sendEmailOtp`** — Generates a cryptographically secure 6-digit OTP, emails it via Resend, and stores only an HMAC-SHA256 hash (`email_otps/{uid}`, blocked to all clients in `firestore.rules`).
3. **`verifyEmailOtp`** — Verifies the 6-digit OTP atomically inside a Firestore transaction (5-minute expiry, max 5 attempts, single-use) and marks `emailVerified: true` in Firebase Auth + Firestore.

**No API keys or OTP secrets are ever stored in the Flutter client code.**

## Prerequisites

1. Node.js 20+ installed locally.
2. Enable **Blaze billing** on Firebase project `health-tracker-aaa5f` (required by Google Cloud for outbound HTTPS requests and Secret Manager in Cloud Functions v2).
3. Install dependencies:
   ```bash
   cd functions
   npm install
   ```

## Configure Secrets (Google Cloud Secret Manager)

Set secrets directly in Firebase — never commit them to Git or put them in Dart files:

```bash
# Required for AI food photo recognition:
firebase functions:secrets:set GEMINI_API_KEY --project health-tracker-aaa5f

# Optional (recommended): USDA FoodData Central key for nutrition cross-checking.
# Configure as an environment variable (NOT in defineSecret) so deploying without it succeeds:
#   USDA_FDC_API_KEY=<your-key>  (in functions/.env or Cloud Functions env vars)

# Required for real 6-digit Email OTP:
firebase functions:secrets:set OTP_SECRET --project health-tracker-aaa5f
firebase functions:secrets:set RESEND_API_KEY --project health-tracker-aaa5f
firebase functions:secrets:set OTP_FROM_EMAIL --project health-tracker-aaa5f
```

Notes:
- `OTP_SECRET`: Use a long random string (e.g., 32+ random bytes).
- `RESEND_API_KEY`: API key from your Resend account.
- `OTP_FROM_EMAIL`: A verified sender email address in Resend (e.g., `Health Tracker <verify@yourdomain.com>`).
- Optional env var `FOOD_AI_MODEL` defaults to `gemini-3.5-flash-lite`.

## Deploy (Requires Your Explicit Approval)

```bash
firebase deploy --only functions --project health-tracker-aaa5f
```

Firebase CLI will print the deployed HTTPS URLs, typically:
- `https://us-central1-health-tracker-aaa5f.cloudfunctions.net/analyzeFood`
- `https://us-central1-health-tracker-aaa5f.cloudfunctions.net/sendEmailOtp`
- `https://us-central1-health-tracker-aaa5f.cloudfunctions.net/verifyEmailOtp`

## Run / Build Flutter With Live Endpoints

```bash
flutter run \
  --dart-define=FOOD_ANALYSIS_ENDPOINT=https://us-central1-health-tracker-aaa5f.cloudfunctions.net/analyzeFood \
  --dart-define=EMAIL_OTP_BASE_URL=https://us-central1-health-tracker-aaa5f.cloudfunctions.net
```

## Security Guarantees

- All three functions verify a valid Firebase Auth ID token (`Authorization: Bearer <token>`).
- `analyzeFood` enforces `POST`, MIME type allowlist (`image/jpeg`, `image/png`, `image/webp`), and `<= 6 MB` decoded size (~8 MB base64, safely inside Cloud Functions' 10 MB JSON limit).
- `sendEmailOtp` sends email **before** persisting the hashed OTP, so it never pretends delivery succeeded on failure. Enforces a 60-second resend cooldown.
- `verifyEmailOtp` uses `crypto.timingSafeEqual`, max 5 attempts, 5-minute TTL, and transactional single-use marking.
- `email_otps/{uid}` is strictly denied (`allow read, write: if false`) in `firestore.rules`.
- `food_analysis_history/{historyId}` is owner-only and immutable (no raw image bytes stored).
- When `FOOD_ANALYSIS_ENDPOINT` or `EMAIL_OTP_BASE_URL` is not configured, the Flutter app honestly informs the user and falls back to manual food entry / Firebase verification links without fabricating results.
