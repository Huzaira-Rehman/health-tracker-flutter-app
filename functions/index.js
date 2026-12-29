'use strict';

const admin = require('firebase-admin');
const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');

if (!admin.apps.length) {
  admin.initializeApp();
}

// Re-export real 6-digit Email OTP Cloud Functions.
const otpFunctions = require('./otp');
exports.sendEmailOtp = otpFunctions.sendEmailOtp;
exports.verifyEmailOtp = otpFunctions.verifyEmailOtp;

// Secrets stored in Google Cloud Secret Manager (NEVER committed or sent to Flutter).
//   firebase functions:secrets:set GEMINI_API_KEY --project health-tracker-aaa5f
// Optional USDA FoodData Central key (set via environment variable USDA_FDC_API_KEY
// so deploying without a USDA key does not fail Secret Manager validation):
const GEMINI_API_KEY = defineSecret('GEMINI_API_KEY');

const MAX_IMAGE_BYTES = 6 * 1024 * 1024; // 6 MB decoded (~8 MB base64, safely below 10 MB Cloud Functions limit)
const ALLOWED_MIME_TYPES = new Set(['image/jpeg', 'image/png', 'image/webp']);
const DEFAULT_MODEL = process.env.FOOD_AI_MODEL || 'gemini-3.5-flash-lite';
const REQUEST_TIMEOUT_MS = 35000;

const SYSTEM_PROMPT = [
  'You are a careful nutrition estimation assistant analyzing a meal photo.',
  'Return ONLY a valid JSON object matching this exact schema:',
  '{',
  '  "isUncertain": boolean,',
  '  "uncertaintyReason": string | null,',
  '  "notes": string | null,',
  '  "items": [',
  '    {',
  '      "name": string,',
  '      "servingSize": string,',
  '      "estimatedGrams": number | null,',
  '      "cookingMethod": string | null,',
  '      "ingredients": string[],',
  '      "confidence": "high" | "medium" | "low",',
  '      "calories": number | null,',
  '      "proteinG": number | null,',
  '      "carbsG": number | null,',
  '      "fatG": number | null,',
  '      "fiberG": number | null,',
  '      "sugarG": number | null',
  '    }',
  '  ]',
  '}',
  'Rules:',
  '- Identify EVERY distinct visible food, side dish, sauce, or beverage item separately.',
  '- For mixed plates (e.g., chicken biryani with raita and salad), return each dish as its own separate item in "items" rather than combining them into one entry.',
  '- List key visible ingredients in "ingredients" (up to 10 short items) when reasonably identifiable.',
  '- Estimate portion weight in grams ("estimatedGrams") carefully from plate context.',
  '- If the image is blurry, dark, cropped, contains no food, or cannot be reasonably identified, set "isUncertain": true, explain why in "uncertaintyReason", and return "items": [] rather than guessing.',
  '- If foods are visible but portion sizes or hidden ingredients (oils, ghee, sauces) are unclear, still set "isUncertain": true and explain briefly.',
  '- Never present visual estimates as laboratory-exact measurements.',
  '- Use null for any nutrient you cannot reasonably estimate.',
  '- Keep all numeric values non-negative.',
].join('\n');

function toNonNegativeNumber(value) {
  if (typeof value !== 'number' || !Number.isFinite(value) || value < 0) {
    return null;
  }
  return Math.round(value * 10) / 10;
}

function toNonNegativeInt(value) {
  if (typeof value !== 'number' || !Number.isFinite(value) || value < 0) {
    return null;
  }
  return Math.round(value);
}

function toOptionalText(value, maxLength = 240) {
  if (typeof value !== 'string') return null;
  const trimmed = value.trim();
  if (!trimmed) return null;
  return trimmed.slice(0, maxLength);
}

function toIngredientsList(value) {
  if (!Array.isArray(value)) return [];
  const out = [];
  for (const item of value.slice(0, 15)) {
    const clean = toOptionalText(item, 50);
    if (clean) out.push(clean);
  }
  return out;
}

function normalizeConfidence(value) {
  const text = toOptionalText(value, 20)?.toLowerCase();
  if (text === 'high' || text === 'medium' || text === 'low') {
    return text;
  }
  return 'low';
}

/**
 * Optional nutrition cross-check against USDA FoodData Central (when configured).
 * Scales per-100g database values to the AI-estimated portion weight in grams.
 */
async function enrichWithUsda(item, usdaApiKey) {
  if (!usdaApiKey || !item.estimatedGrams || item.estimatedGrams <= 0) {
    return item;
  }
  const url = `https://api.nal.usda.gov/fdc/v1/foods/search?api_key=${encodeURIComponent(
    usdaApiKey,
  )}&query=${encodeURIComponent(item.name)}&pageSize=1&dataType=Foundation,SR%20Legacy,Survey%20(FNDDS)`;

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 5000);
  try {
    const res = await fetch(url, { signal: controller.signal });
    if (!res.ok) return item;
    const json = await res.json();
    const food = json?.foods?.[0];
    if (!food || !Array.isArray(food.foodNutrients)) return item;

    const scale = item.estimatedGrams / 100.0;
    const getNutrient = (ids) => {
      const match = food.foodNutrients.find((n) => ids.includes(n.nutrientId));
      return match && typeof match.value === 'number' && match.value >= 0
        ? match.value * scale
        : null;
    };

    const cal = getNutrient([1008]);
    const protein = getNutrient([1003]);
    const carbs = getNutrient([1005]);
    const fat = getNutrient([1004]);
    const fiber = getNutrient([1079]);
    const sugar = getNutrient([2000]);

    if (cal === null) return item;

    return {
      ...item,
      calories: Math.round(cal),
      proteinG: protein !== null ? Math.round(protein * 10) / 10 : item.proteinG,
      carbsG: carbs !== null ? Math.round(carbs * 10) / 10 : item.carbsG,
      fatG: fat !== null ? Math.round(fat * 10) / 10 : item.fatG,
      fiberG: fiber !== null ? Math.round(fiber * 10) / 10 : item.fiberG,
      sugarG: sugar !== null ? Math.round(sugar * 10) / 10 : item.sugarG,
      nutritionSource: `USDA FoodData Central (${food.description || item.name})`,
    };
  } catch (_) {
    return item;
  } finally {
    clearTimeout(timeout);
  }
}

async function sanitizeResponse(raw, modelName, usdaApiKey) {
  const isUncertain = raw && raw.isUncertain === true;
  const uncertaintyReason = toOptionalText(raw?.uncertaintyReason, 300);
  const notes = toOptionalText(raw?.notes, 300);
  const rawItems = Array.isArray(raw?.items) ? raw.items : [];

  const parsedItems = [];
  for (const entry of rawItems.slice(0, 20)) {
    if (!entry || typeof entry !== 'object') continue;
    const name = toOptionalText(entry.name ?? entry.foodName, 120);
    if (!name) continue;
    parsedItems.push({
      name,
      servingSize: toOptionalText(entry.servingSize, 80) || '',
      estimatedGrams: toNonNegativeNumber(entry.estimatedGrams),
      cookingMethod: toOptionalText(entry.cookingMethod, 60),
      ingredients: toIngredientsList(entry.ingredients),
      confidence: normalizeConfidence(entry.confidence),
      calories: toNonNegativeInt(entry.calories),
      proteinG: toNonNegativeNumber(entry.proteinG),
      carbsG: toNonNegativeNumber(entry.carbsG),
      fatG: toNonNegativeNumber(entry.fatG),
      fiberG: toNonNegativeNumber(entry.fiberG),
      sugarG: toNonNegativeNumber(entry.sugarG),
      nutritionSource: `Gemini Vision estimate (${modelName})`,
    });
  }

  const enrichedItems = usdaApiKey
    ? await Promise.all(parsedItems.map((item) => enrichWithUsda(item, usdaApiKey)))
    : parsedItems;

  const hasUsda = enrichedItems.some(
    (item) => typeof item.nutritionSource === 'string' && item.nutritionSource.startsWith('USDA'),
  );

  return {
    items: enrichedItems,
    isUncertain: isUncertain || enrichedItems.length === 0,
    uncertaintyReason:
      uncertaintyReason ||
      (enrichedItems.length === 0
        ? 'No food items could be clearly identified in this photo. Please retake in better lighting or enter details manually.'
        : null),
    notes,
    source: hasUsda
      ? `Gemini Vision (${modelName}) + USDA FoodData Central`
      : `Gemini Vision (${modelName}) visual estimate`,
  };
}

exports.analyzeFood = onRequest(
  {
    region: 'us-central1',
    timeoutSeconds: 60,
    memory: '256MiB',
    secrets: [GEMINI_API_KEY],
    cors: false,
  },
  async (req, res) => {
    if (req.method !== 'POST') {
      res.status(405).json({ error: 'Method not allowed. Use POST.' });
      return;
    }

    const authHeader = req.headers.authorization || '';
    if (!authHeader.startsWith('Bearer ')) {
      res.status(401).json({ error: 'Authentication required. Please sign in and try again.' });
      return;
    }

    const idToken = authHeader.slice('Bearer '.length).trim();
    if (!idToken) {
      res.status(401).json({ error: 'Missing authentication token.' });
      return;
    }

    try {
      await admin.auth().verifyIdToken(idToken);
    } catch (_) {
      res.status(401).json({ error: 'Invalid or expired session. Please sign in again.' });
      return;
    }

    const body = req.body;
    if (!body || typeof body !== 'object') {
      res.status(400).json({ error: 'Invalid JSON request body.' });
      return;
    }

    const mimeType = typeof body.mimeType === 'string' ? body.mimeType.trim().toLowerCase() : '';
    if (!ALLOWED_MIME_TYPES.has(mimeType)) {
      res.status(400).json({ error: 'Unsupported image format. Use JPG, PNG, or WEBP.' });
      return;
    }

    const imageBase64 = typeof body.imageBase64 === 'string' ? body.imageBase64.trim() : '';
    if (!imageBase64) {
      res.status(400).json({ error: 'Missing image data.' });
      return;
    }

    let decoded;
    try {
      decoded = Buffer.from(imageBase64, 'base64');
    } catch (_) {
      res.status(400).json({ error: 'Image data is not valid base64.' });
      return;
    }

    if (decoded.length === 0) {
      res.status(400).json({ error: 'Uploaded image is empty.' });
      return;
    }
    if (decoded.length > MAX_IMAGE_BYTES) {
      res.status(413).json({ error: 'Image exceeds the 6 MB limit.' });
      return;
    }

    const apiKey = GEMINI_API_KEY.value();
    if (!apiKey) {
      res.status(503).json({
        error: 'Food analysis AI credentials are not configured on the server.',
      });
      return;
    }

    const usdaApiKey = (process.env.USDA_FDC_API_KEY || '').trim();
    const modelName = DEFAULT_MODEL;
    const url = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
      modelName,
    )}:generateContent`;

    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), REQUEST_TIMEOUT_MS);

    try {
      const geminiRes = await fetch(url, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
        },
        signal: controller.signal,
        body: JSON.stringify({
          systemInstruction: {
            parts: [{ text: SYSTEM_PROMPT }],
          },
          contents: [
            {
              role: 'user',
              parts: [
                {
                  text: 'Analyze this meal photo. Separate mixed dishes and side items individually, list visible ingredients, estimate grams, and return structured nutrition JSON.',
                },
                {
                  inlineData: {
                    mimeType,
                    data: imageBase64,
                  },
                },
              ],
            },
          ],
          generationConfig: {
            responseMimeType: 'application/json',
          },
        }),
      });

      if (!geminiRes.ok) {
        const status = geminiRes.status;
        if (status === 429) {
          res.status(429).json({
            error: 'AI analysis quota exceeded. Please try again shortly or enter meal details manually.',
          });
          return;
        }
        res.status(502).json({
          error: `Upstream AI service returned HTTP ${status}. Please try again or enter meal details manually.`,
        });
        return;
      }

      const geminiJson = await geminiRes.json();
      const text = geminiJson?.candidates?.[0]?.content?.parts
        ?.map((p) => (typeof p.text === 'string' ? p.text : ''))
        .join('')
        .trim();

      if (!text) {
        res.status(502).json({
          error: 'AI model returned an empty response. Please retry or enter details manually.',
        });
        return;
      }

      let parsed;
      try {
        parsed = JSON.parse(text);
      } catch (_) {
        res.status(502).json({
          error: 'AI model returned malformed JSON. Please retry or enter details manually.',
        });
        return;
      }

      const result = await sanitizeResponse(parsed, modelName, usdaApiKey);
      res.status(200).json(result);
    } catch (err) {
      if (err && err.name === 'AbortError') {
        res.status(504).json({
          error: 'AI analysis timed out. Please retry or enter meal details manually.',
        });
        return;
      }
      res.status(502).json({
        error: 'Could not complete AI food analysis. Please try again later.',
      });
    } finally {
      clearTimeout(timeoutId);
    }
  },
);
