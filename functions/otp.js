'use strict';

const crypto = require('crypto');
const admin = require('firebase-admin');
const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');

// Secrets stored ONLY in Google Cloud Secret Manager (never in Flutter code).
// Configure before deploying:
//   firebase functions:secrets:set OTP_SECRET --project health-tracker-aaa5f
//   firebase functions:secrets:set RESEND_API_KEY --project health-tracker-aaa5f
//   firebase functions:secrets:set OTP_FROM_EMAIL --project health-tracker-aaa5f
const OTP_SECRET = defineSecret('OTP_SECRET');
const RESEND_API_KEY = defineSecret('RESEND_API_KEY');
const OTP_FROM_EMAIL = defineSecret('OTP_FROM_EMAIL');

const OTP_COLLECTION = 'email_otps'; // Server-only; blocked to all clients in firestore.rules
const OTP_TTL_MS = 5 * 60 * 1000; // 5 minutes
const RESEND_COOLDOWN_MS = 60 * 1000; // 60 seconds
const MAX_ATTEMPTS = 5;

function hashOtp(otp, salt, secret) {
  return crypto
    .createHmac('sha256', secret)
    .update(`${salt}:${otp}`)
    .digest('hex');
}

function safeHexEqual(a, b) {
  if (typeof a !== 'string' || typeof b !== 'string') return false;
  const bufA = Buffer.from(a, 'hex');
  const bufB = Buffer.from(b, 'hex');
  if (bufA.length === 0 || bufA.length !== bufB.length) return false;
  return crypto.timingSafeEqual(bufA, bufB);
}

async function verifyBearerToken(req, res) {
  const authHeader = req.headers.authorization || '';
  if (!authHeader.startsWith('Bearer ')) {
    res.status(401).json({
      error: 'Authentication required. Please sign in and try again.',
    });
    return null;
  }
  const token = authHeader.slice('Bearer '.length).trim();
  if (!token) {
    res.status(401).json({ error: 'Missing authentication token.' });
    return null;
  }
  try {
    return await admin.auth().verifyIdToken(token);
  } catch (_) {
    res.status(401).json({
      error: 'Invalid or expired session. Please sign in again.',
    });
    return null;
  }
}

async function sendOtpEmailViaResend({ apiKey, fromEmail, toEmail, otp }) {
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: fromEmail,
      to: [toEmail],
      subject: 'Your Health Tracker Verification Code',
      text: [
        'Hello,',
        '',
        `Your Health Tracker verification code is: ${otp}`,
        '',
        'This code expires in 5 minutes and can only be used once.',
        'If you did not request this code, please ignore this email.',
      ].join('\n'),
      html: `
        <div style="font-family: Roboto, Arial, sans-serif; max-width: 480px; margin: 0 auto; padding: 24px; color: #182235;">
          <h2 style="margin: 0 0 12px; color: #182235;">Verify your email</h2>
          <p style="font-size: 14px; color: #65718A; line-height: 1.5;">
            Enter this 6-digit code in Health Tracker to verify your email address:
          </p>
          <div style="margin: 20px 0; padding: 16px; border-radius: 12px; background: #FFF4EF; text-align: center;">
            <span style="font-size: 32px; font-weight: 800; letter-spacing: 8px; color: #FF6536;">${otp}</span>
          </div>
          <p style="font-size: 12px; color: #65718A;">
            This code expires in <strong>5 minutes</strong> and can only be used once.
          </p>
        </div>
      `,
    }),
  });

  if (!res.ok) {
    throw new Error(`Email provider returned HTTP ${res.status}`);
  }
}

exports.sendEmailOtp = onRequest(
  {
    region: 'us-central1',
    timeoutSeconds: 30,
    memory: '256MiB',
    secrets: [OTP_SECRET, RESEND_API_KEY, OTP_FROM_EMAIL],
    cors: false,
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).json({ error: 'Method not allowed. Use POST.' });
      return;
    }

    const decoded = await verifyBearerToken(req, res);
    if (!decoded) return;

    const uid = decoded.uid;
    const email = (decoded.email || '').trim().toLowerCase();
    if (!email) {
      res.status(400).json({ error: 'No email address is attached to this account.' });
      return;
    }

    if (decoded.email_verified === true) {
      res.status(200).json({
        alreadyVerified: true,
        message: 'Your email address is already verified.',
      });
      return;
    }

    const otpSecret = OTP_SECRET.value();
    const resendApiKey = RESEND_API_KEY.value();
    const fromEmail = OTP_FROM_EMAIL.value();

    if (!otpSecret || !resendApiKey || !fromEmail) {
      res.status(503).json({
        error:
          'Email OTP provider is not configured on the server. Set OTP_SECRET, RESEND_API_KEY, and OTP_FROM_EMAIL secrets.',
      });
      return;
    }

    const db = admin.firestore();
    const docRef = db.collection(OTP_COLLECTION).doc(uid);
    const nowMs = Date.now();

    // Enforce 60-second resend cooldown atomically before issuing a new OTP.
    try {
      const existing = await docRef.get();
      if (existing.exists) {
        const lastSentMs = existing.data()?.lastSentAtMs || 0;
        const elapsed = nowMs - lastSentMs;
        if (elapsed < RESEND_COOLDOWN_MS) {
          const retryAfterSeconds = Math.ceil((RESEND_COOLDOWN_MS - elapsed) / 1000);
          res.status(429).json({
            error: `Please wait ${retryAfterSeconds} seconds before requesting a new code.`,
            retryAfterSeconds,
          });
          return;
        }
      }

      // Cryptographically secure 6-digit OTP (100000–999999).
      const otp = crypto.randomInt(100000, 1000000).toString();
      const salt = crypto.randomBytes(16).toString('hex');
      const otpHash = hashOtp(otp, salt, otpSecret);
      const expiresAtMs = nowMs + OTP_TTL_MS;

      // Deliver email FIRST so we never pretend an OTP was sent if email delivery fails.
      await sendOtpEmailViaResend({
        apiKey: resendApiKey,
        fromEmail,
        toEmail: email,
        otp,
      });

      await docRef.set({
        uid,
        email,
        otpHash,
        salt,
        expiresAtMs,
        lastSentAtMs: nowMs,
        attempts: 0,
        maxAttempts: MAX_ATTEMPTS,
        used: false,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      res.status(200).json({
        sent: true,
        expiresInSeconds: Math.floor(OTP_TTL_MS / 1000),
        cooldownSeconds: Math.floor(RESEND_COOLDOWN_MS / 1000),
        message: `A 6-digit verification code has been sent to ${email}.`,
      });
    } catch (_) {
      res.status(502).json({
        error: 'Could not send verification email right now. Please try again shortly.',
      });
    }
  },
);

exports.verifyEmailOtp = onRequest(
  {
    region: 'us-central1',
    timeoutSeconds: 30,
    memory: '256MiB',
    secrets: [OTP_SECRET],
    cors: false,
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).json({ error: 'Method not allowed. Use POST.' });
      return;
    }

    const decoded = await verifyBearerToken(req, res);
    if (!decoded) return;

    const code = typeof req.body?.code === 'string' ? req.body.code.trim() : '';
    if (!/^\d{6}$/.test(code)) {
      res.status(400).json({ error: 'Please enter a valid 6-digit numeric code.' });
      return;
    }

    const otpSecret = OTP_SECRET.value();
    if (!otpSecret) {
      res.status(503).json({
        error: 'Email OTP verification secret is not configured on the server.',
      });
      return;
    }

    const uid = decoded.uid;
    const db = admin.firestore();
    const docRef = db.collection(OTP_COLLECTION).doc(uid);
    const nowMs = Date.now();

    let outcome;
    try {
      outcome = await db.runTransaction(async (tx) => {
        const snap = await tx.get(docRef);
        if (!snap.exists) {
          return {
            status: 400,
            error: 'No active verification code found. Please request a new code.',
          };
        }

        const data = snap.data();
        if (data.used === true) {
          return {
            status: 400,
            error: 'This code has already been used. Please request a new code.',
          };
        }

        if (nowMs > (data.expiresAtMs || 0)) {
          return {
            status: 400,
            error: 'This verification code has expired. Please request a new code.',
          };
        }

        const attempts = Number.isInteger(data.attempts) ? data.attempts : 0;
        const maxAttempts = Number.isInteger(data.maxAttempts)
          ? data.maxAttempts
          : MAX_ATTEMPTS;

        if (attempts >= maxAttempts) {
          return {
            status: 429,
            error: 'Too many incorrect attempts. Please request a new code.',
          };
        }

        const candidateHash = hashOtp(code, data.salt || '', otpSecret);
        const matches = safeHexEqual(candidateHash, data.otpHash || '');

        if (!matches) {
          const nextAttempts = attempts + 1;
          const remaining = Math.max(0, maxAttempts - nextAttempts);
          tx.update(docRef, {
            attempts: nextAttempts,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
          return {
            status: remaining === 0 ? 429 : 400,
            error:
              remaining === 0
                ? 'Maximum attempts reached. Please request a new code.'
                : `Incorrect code. ${remaining} attempt${remaining === 1 ? '' : 's'} remaining.`,
            remainingAttempts: remaining,
          };
        }

        // Single-use: mark consumed atomically inside the transaction.
        tx.update(docRef, {
          used: true,
          verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        return { status: 200, verified: true };
      });
    } catch (_) {
      res.status(500).json({
        error: 'Could not verify code right now. Please try again.',
      });
      return;
    }

    if (outcome.status !== 200) {
      res.status(outcome.status).json(outcome);
      return;
    }

    try {
      await admin.auth().updateUser(uid, { emailVerified: true });
      await db.collection('users').doc(uid).set(
        {
          uid,
          emailVerified: true,
          emailVerifiedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true },
      );
      res.status(200).json({
        verified: true,
        message: 'Email verified successfully.',
      });
    } catch (_) {
      res.status(500).json({
        error: 'Code matched, but updating account verification status failed. Please try again.',
      });
    }
  },
);
