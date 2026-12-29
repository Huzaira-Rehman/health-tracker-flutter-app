'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const Module = require('node:module');

// --- Minimal in-memory Firestore & Auth stubs for testing production handlers ---
const secretValues = {
  GEMINI_API_KEY: 'test-gemini-key',
  OTP_SECRET: 'test-otp-secret-at-least-32-chars-long',
  RESEND_API_KEY: 'test-resend-key',
  OTP_FROM_EMAIL: 'Health Tracker <noreply@example.com>',
};

const docs = new Map();
const authUsers = new Map();
let verifyTokenImpl = async (token) => {
  if (token === 'valid-token') {
    return { uid: 'user-1', email: 'user1@example.com', email_verified: false };
  }
  if (token === 'verified-token') {
    return { uid: 'user-2', email: 'user2@example.com', email_verified: true };
  }
  throw new Error('invalid token');
};

function makeDocRef(path) {
  return {
    path,
    async get() {
      const data = docs.get(path);
      return {
        exists: data !== undefined,
        data: () => (data ? { ...data } : undefined),
      };
    },
    async set(data, opts) {
      if (opts && opts.merge && docs.has(path)) {
        docs.set(path, { ...docs.get(path), ...data });
      } else {
        docs.set(path, { ...data });
      }
    },
    async update(patch) {
      const cur = docs.get(path) || {};
      docs.set(path, { ...cur, ...patch });
    },
  };
}

const fakeAdmin = {
  apps: [{}],
  initializeApp() {},
  auth() {
    return {
      verifyIdToken: (t) => verifyTokenImpl(t),
      async updateUser(uid, patch) {
        authUsers.set(uid, { ...(authUsers.get(uid) || {}), ...patch });
      },
    };
  },
  firestore() {
    return {
      collection(col) {
        return { doc: (id) => makeDocRef(`${col}/${id}`) };
      },
      async runTransaction(fn) {
        const tx = {
          get: (ref) => ref.get(),
          update: (ref, patch) => ref.update(patch),
          set: (ref, data, opts) => ref.set(data, opts),
        };
        return fn(tx);
      },
    };
  },
};
fakeAdmin.firestore.FieldValue = {
  serverTimestamp: () => 'SERVER_TS',
};

const origLoad = Module._load;
Module._load = function (request, parent, isMain) {
  if (request === 'firebase-admin') return fakeAdmin;
  if (request === 'firebase-functions/v2/https') {
    return {
      onRequest: (_opts, handler) => handler,
    };
  }
  if (request === 'firebase-functions/params') {
    return {
      defineSecret: (name) => ({
        value: () => secretValues[name] || '',
      }),
    };
  }
  return origLoad.apply(this, arguments);
};

const { analyzeFood, sendEmailOtp, verifyEmailOtp } = require('../index');

function createRes() {
  return {
    statusCode: 200,
    payload: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(data) {
      this.payload = data;
      return this;
    },
  };
}

const SMALL_PNG_B64 = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]).toString('base64');

test.beforeEach(() => {
  docs.clear();
  authUsers.clear();
  secretValues.GEMINI_API_KEY = 'test-gemini-key';
  secretValues.OTP_SECRET = 'test-otp-secret-at-least-32-chars-long';
  secretValues.RESEND_API_KEY = 'test-resend-key';
  secretValues.OTP_FROM_EMAIL = 'Health Tracker <noreply@example.com>';
  delete process.env.USDA_FDC_API_KEY;
});

test('analyzeFood rejects non-POST, missing auth, bad MIME, and >6MB images', async () => {
  let res = createRes();
  await analyzeFood({ method: 'GET', headers: {} }, res);
  assert.equal(res.statusCode, 405);

  res = createRes();
  await analyzeFood({ method: 'POST', headers: {}, body: {} }, res);
  assert.equal(res.statusCode, 401);

  res = createRes();
  await analyzeFood(
    {
      method: 'POST',
      headers: { authorization: 'Bearer valid-token' },
      body: { mimeType: 'image/gif', imageBase64: SMALL_PNG_B64 },
    },
    res,
  );
  assert.equal(res.statusCode, 400);

  const over6Mb = Buffer.alloc(6 * 1024 * 1024 + 10).toString('base64');
  res = createRes();
  await analyzeFood(
    {
      method: 'POST',
      headers: { authorization: 'Bearer valid-token' },
      body: { mimeType: 'image/jpeg', imageBase64: over6Mb },
    },
    res,
  );
  assert.equal(res.statusCode, 413);
});

test('analyzeFood returns multi-item biryani/raita/salad JSON and handles uncertainty', async () => {
  const origFetch = global.fetch;
  try {
    global.fetch = async () => ({
      ok: true,
      async json() {
        return {
          candidates: [
            {
              content: {
                parts: [
                  {
                    text: JSON.stringify({
                      isUncertain: false,
                      uncertaintyReason: null,
                      notes: 'Visual estimate only.',
                      items: [
                        {
                          name: 'Chicken biryani',
                          servingSize: '1 plate',
                          estimatedGrams: 300,
                          cookingMethod: 'steamed',
                          ingredients: ['basmati rice', 'chicken', 'spices'],
                          confidence: 'high',
                          calories: 480,
                          proteinG: 24,
                          carbsG: 58,
                          fatG: 16,
                          fiberG: 2.5,
                          sugarG: -5,
                        },
                        {
                          name: 'Raita',
                          servingSize: '1 small bowl',
                          estimatedGrams: 100,
                          cookingMethod: 'raw',
                          ingredients: ['yogurt', 'cucumber'],
                          confidence: 'medium',
                          calories: 65,
                          proteinG: 3.5,
                          carbsG: 5,
                          fatG: 3,
                        },
                        {
                          name: 'Salad',
                          servingSize: '1 side',
                          estimatedGrams: 80,
                          ingredients: ['tomato', 'onion', 'cucumber'],
                          confidence: 'high',
                          calories: 22,
                          proteinG: 1,
                          carbsG: 4.5,
                          fatG: 0.2,
                        },
                      ],
                    }),
                  },
                ],
              },
            },
          ],
        };
      },
    });

    const res = createRes();
    await analyzeFood(
      {
        method: 'POST',
        headers: { authorization: 'Bearer valid-token' },
        body: { mimeType: 'image/png', imageBase64: SMALL_PNG_B64 },
      },
      res,
    );

    assert.equal(res.statusCode, 200);
    assert.equal(res.payload.items.length, 3);
    assert.equal(res.payload.items[0].name, 'Chicken biryani');
    assert.deepEqual(res.payload.items[0].ingredients, ['basmati rice', 'chicken', 'spices']);
    assert.equal(res.payload.items[0].sugarG, null); // negative stripped
    assert.equal(res.payload.isUncertain, false);

    // Uncertain / empty photo never fabricates items
    global.fetch = async () => ({
      ok: true,
      async json() {
        return {
          candidates: [
            {
              content: {
                parts: [
                  {
                    text: JSON.stringify({
                      isUncertain: true,
                      uncertaintyReason: 'Photo is blurry.',
                      items: [],
                    }),
                  },
                ],
              },
            },
          ],
        };
      },
    });

    const res2 = createRes();
    await analyzeFood(
      {
        method: 'POST',
        headers: { authorization: 'Bearer valid-token' },
        body: { mimeType: 'image/png', imageBase64: SMALL_PNG_B64 },
      },
      res2,
    );
    assert.equal(res2.statusCode, 200);
    assert.equal(res2.payload.isUncertain, true);
    assert.equal(res2.payload.items.length, 0);
  } finally {
    global.fetch = origFetch;
  }
});

test('sendEmailOtp stores only hashed OTP, enforces cooldown, and fails cleanly if email fails', async () => {
  const origFetch = global.fetch;
  let capturedOtp = null;
  try {
    // Delivery failure MUST return 502 and MUST NOT write OTP doc
    global.fetch = async () => ({ ok: false, status: 500 });
    const failRes = createRes();
    await sendEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' } },
      failRes,
    );
    assert.equal(failRes.statusCode, 502);
    assert.equal(docs.has('email_otps/user-1'), false);

    // Successful send stores hash + salt (never plaintext OTP)
    global.fetch = async (_url, opts) => {
      const body = JSON.parse(opts.body);
      const match = body.text.match(/\b(\d{6})\b/);
      assert.ok(match, 'email body should contain a 6-digit OTP');
      capturedOtp = match[1];
      return { ok: true, status: 200 };
    };
    const okRes = createRes();
    await sendEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' } },
      okRes,
    );
    assert.equal(okRes.statusCode, 200);
    assert.equal(okRes.payload.sent, true);

    const stored = docs.get('email_otps/user-1');
    assert.ok(stored.otpHash);
    assert.ok(stored.salt);
    assert.notEqual(stored.otpHash, capturedOtp);
    assert.equal(JSON.stringify(stored).includes(capturedOtp), false);

    // Immediate resend triggers 429 cooldown
    const coolRes = createRes();
    await sendEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' } },
      coolRes,
    );
    assert.equal(coolRes.statusCode, 429);
    assert.ok(coolRes.payload.retryAfterSeconds > 0);
  } finally {
    global.fetch = origFetch;
  }
});

test('verifyEmailOtp handles wrong code, lockout, expiry, success, and replay prevention', async () => {
  const origFetch = global.fetch;
  let issuedOtp = null;
  try {
    global.fetch = async (_url, opts) => {
      const body = JSON.parse(opts.body);
      issuedOtp = body.text.match(/\b(\d{6})\b/)[1];
      return { ok: true, status: 200 };
    };

    const sendRes = createRes();
    await sendEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' } },
      sendRes,
    );
    assert.equal(sendRes.statusCode, 200);

    // Bad format
    const badRes = createRes();
    await verifyEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' }, body: { code: '12' } },
      badRes,
    );
    assert.equal(badRes.statusCode, 400);

    // Wrong code 4 times -> decrements remaining attempts; 5th -> 429 lockout
    const wrongCode = issuedOtp === '000000' ? '111111' : '000000';
    for (let i = 1; i <= 4; i++) {
      const r = createRes();
      await verifyEmailOtp(
        { method: 'POST', headers: { authorization: 'Bearer valid-token' }, body: { code: wrongCode } },
        r,
      );
      assert.equal(r.statusCode, 400);
      assert.equal(r.payload.remainingAttempts, 5 - i);
    }
    const lockRes = createRes();
    await verifyEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' }, body: { code: wrongCode } },
      lockRes,
    );
    assert.equal(lockRes.statusCode, 429);

    // Reset attempts & expire OTP -> 400 expired
    docs.set('email_otps/user-1', {
      ...docs.get('email_otps/user-1'),
      attempts: 0,
      expiresAtMs: Date.now() - 1000,
    });
    const expRes = createRes();
    await verifyEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' }, body: { code: issuedOtp } },
      expRes,
    );
    assert.equal(expRes.statusCode, 400);
    assert.match(expRes.payload.error, /expired/i);

    // Restore valid expiry -> 200 verified & Auth emailVerified updated
    docs.set('email_otps/user-1', {
      ...docs.get('email_otps/user-1'),
      expiresAtMs: Date.now() + 60000,
    });
    const winRes = createRes();
    await verifyEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' }, body: { code: issuedOtp } },
      winRes,
    );
    assert.equal(winRes.statusCode, 200);
    assert.equal(winRes.payload.verified, true);
    assert.equal(authUsers.get('user-1').emailVerified, true);
    assert.equal(docs.get('users/user-1').emailVerified, true);

    // Replay same OTP -> 400 already used
    const replayRes = createRes();
    await verifyEmailOtp(
      { method: 'POST', headers: { authorization: 'Bearer valid-token' }, body: { code: issuedOtp } },
      replayRes,
    );
    assert.equal(replayRes.statusCode, 400);
    assert.match(replayRes.payload.error, /already been used/i);
  } finally {
    global.fetch = origFetch;
  }
});

test('analyzeFood enriches nutrients via optional USDA FoodData Central key', async () => {
  const origFetch = global.fetch;
  process.env.USDA_FDC_API_KEY = 'test-usda-key';
  try {
    global.fetch = async (url) => {
      if (String(url).includes('generativelanguage.googleapis.com')) {
        return {
          ok: true,
          async json() {
            return {
              candidates: [
                {
                  content: {
                    parts: [
                      {
                        text: JSON.stringify({
                          isUncertain: false,
                          items: [
                            {
                              name: 'Banana',
                              servingSize: '1 medium',
                              estimatedGrams: 120,
                              confidence: 'high',
                              calories: 100,
                            },
                          ],
                        }),
                      },
                    ],
                  },
                },
              ],
            };
          },
        };
      }
      // USDA response (per 100g)
      return {
        ok: true,
        async json() {
          return {
            foods: [
              {
                description: 'Bananas, raw',
                foodNutrients: [
                  { nutrientId: 1008, value: 89 },
                  { nutrientId: 1003, value: 1.1 },
                  { nutrientId: 1005, value: 22.8 },
                  { nutrientId: 1004, value: 0.3 },
                ],
              },
            ],
          };
        },
      };
    };

    const res = createRes();
    await analyzeFood(
      {
        method: 'POST',
        headers: { authorization: 'Bearer valid-token' },
        body: { mimeType: 'image/jpeg', imageBase64: SMALL_PNG_B64 },
      },
      res,
    );
    assert.equal(res.statusCode, 200);
    assert.equal(res.payload.items[0].calories, Math.round(89 * 1.2));
    assert.match(res.payload.items[0].nutritionSource, /^USDA FoodData Central/);
    assert.match(res.payload.source, /USDA/);
  } finally {
    global.fetch = origFetch;
  }
});
