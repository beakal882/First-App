const functions = require("firebase-functions/v1");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const sharp = require("sharp");
const axios = require("axios");
const cheerio = require("cheerio");
const { ethers } = require("ethers");

initializeApp();
const db = getFirestore();
const admin = {
  firestore: { FieldValue },
  messaging: () => getMessaging(),
};

// ═══════════════════════════════════════════════════════════════════════════════
//  1. ORDER & REQUEST LIFECYCLE (Host & Request Flows)
// ═══════════════════════════════════════════════════════════════════════════════

exports.createRequest = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }

    const {
      flow,
      menuItemId,
      deliveryLocation,
      recipientName,
      agreedPriceEur,
      hosterId,
      recipientPhone,
      note,
    } = data;

    if (!flow || !menuItemId || !recipientName || agreedPriceEur == null) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Missing required request fields."
      );
    }

    const menuDoc = await db.collection("menu").doc(menuItemId).get();
    const foodType = menuDoc.exists
      ? menuDoc.data().name || menuItemId
      : menuItemId;

    const isHosterFlow = flow === "hoster";
    const now = new Date();
    const expiresAt = new Date(now.getTime() + 24 * 60 * 60 * 1000);

    const requestData = {
      requester_id: isHosterFlow ? "external" : context.auth.uid,
      requester_name: recipientName,
      requester_phone: recipientPhone || null,
      hoster_id: isHosterFlow ? context.auth.uid : (hosterId || null),
      food_type: foodType,
      message: note || "",
      delivery_location: deliveryLocation || "",
      status: isHosterFlow ? "matched" : "pending",
      agreed_price: Number(agreedPriceEur),
      menu_item_id: menuItemId,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
      expires_at: expiresAt,
    };

    const docRef = await db.collection("requests").add(requestData);
    functions.logger.info(
      `Created request=${docRef.id} flow=${flow} uid=${context.auth.uid}`
    );

    return { requestId: docRef.id };
  });

exports.claimRequest = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }

    const { requestId, menuItemId } = data;
    if (!requestId) {
      throw new functions.https.HttpsError("invalid-argument", "requestId is required.");
    }

    const reqRef = db.collection("requests").doc(requestId);
    const reqDoc = await reqRef.get();
    if (!reqDoc.exists) {
      throw new functions.https.HttpsError("not-found", "Request not found.");
    }

    const reqData = reqDoc.data();
    if (reqData.status !== "pending") {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "This request has already been claimed or closed."
      );
    }

    await reqRef.update({
      hoster_id: context.auth.uid,
      status: "matched",
      ...(menuItemId ? { menu_item_id: menuItemId } : {}),
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    return { success: true };
  });

exports.createPaymentIntent = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }

    const { requestId } = data;
    if (!requestId) {
      throw new functions.https.HttpsError("invalid-argument", "requestId is required.");
    }

    const reqDoc = await db.collection("requests").doc(requestId).get();
    if (!reqDoc.exists) {
      throw new functions.https.HttpsError("not-found", "Request not found.");
    }

    const agreedPrice = Number(reqDoc.data().agreed_price || 0);
    const platformFee = 0;
    const processingFee = 0;
    const total = Number((agreedPrice + platformFee + processingFee).toFixed(2));

    return {
      clientSecret: `stripe_pending_${requestId}`,
      paymentIntentId: `pi_${requestId}`,
      breakdown: {
        agreedPrice,
        platformFee,
        processingFee,
        total,
        currency: "EUR",
      },
    };
  });

exports.dispatchRequest = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }
    const { requestId } = data;
    const reqRef = db.collection("requests").doc(requestId);
    const snap = await reqRef.get();
    if (!snap.exists) {
      throw new functions.https.HttpsError("not-found", "Request not found.");
    }
    await reqRef.update({
      status: "dispatched",
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { success: true };
  });

exports.markDelivered = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }
    const { requestId } = data;
    const reqRef = db.collection("requests").doc(requestId);
    const snap = await reqRef.get();
    if (!snap.exists) {
      throw new functions.https.HttpsError("not-found", "Request not found.");
    }
    await reqRef.update({
      status: "delivered",
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { success: true };
  });

exports.cancelRequest = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }
    const { requestId } = data;
    const reqRef = db.collection("requests").doc(requestId);
    const snap = await reqRef.get();
    if (!snap.exists) {
      throw new functions.https.HttpsError("not-found", "Request not found.");
    }
    await reqRef.update({
      status: "cancelled",
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { success: true };
  });

exports.declineRequest = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }
    const { requestId } = data;
    const reqRef = db.collection("requests").doc(requestId);
    const snap = await reqRef.get();
    if (!snap.exists) {
      throw new functions.https.HttpsError("not-found", "Request not found.");
    }
    await reqRef.update({
      status: "declined",
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    return { success: true };
  });

// ═══════════════════════════════════════════════════════════════════════════════
//  2. ID VERIFICATION (verifyId)
// ═══════════════════════════════════════════════════════════════════════════════

exports.verifyId = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }

    const base64 = data.image;
    if (!base64) {
      throw new functions.https.HttpsError("invalid-argument", "No image provided.");
    }

    try {
      const buffer = Buffer.from(base64, "base64");
      const { data: pixels } = await sharp(buffer)
        .greyscale()
        .raw()
        .toBuffer({ resolveWithObject: true });

      const pixelArray = Array.from(pixels);
      const mean = pixelArray.reduce((a, b) => a + b, 0) / pixelArray.length;
      const variance =
        pixelArray.reduce((sum, v) => sum + Math.pow(v - mean, 2), 0) /
        pixelArray.length;

      const BLUR_THRESHOLD = 200;
      const status = variance >= BLUR_THRESHOLD ? "ok" : "blurry";

      functions.logger.info(
        `ID verify uid=${context.auth.uid} variance=${variance.toFixed(1)} result=${status}`
      );

      return { status };
    } catch (err) {
      functions.logger.error("verifyId error:", err);
      throw new functions.https.HttpsError("internal", "Image processing failed.");
    }
  });

// ═══════════════════════════════════════════════════════════════════════════════
//  3. PAYMENT & POLYGON AMOY BLOCKCHAIN SETTLEMENT PROOF
// ═══════════════════════════════════════════════════════════════════════════════

// ═══════════════════════════════════════════════════════════════════════════════
//  4. PUSH NOTIFICATIONS (sendNotification & onRequestMatched)
// ═══════════════════════════════════════════════════════════════════════════════

exports.sendNotification = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    const { user_id, title, body, type, reference_id } = data;

    if (!user_id || !title || !body) {
      throw new functions.https.HttpsError("invalid-argument", "Missing notification fields.");
    }

    try {
      const userDoc = await db.collection("users").doc(user_id).get();
      if (!userDoc.exists) return { sent: false, reason: "user_not_found" };

      const fcmToken = userDoc.data().fcm_token;
      if (!fcmToken) return { sent: false, reason: "no_token" };

      const message = {
        token: fcmToken,
        notification: { title, body },
        data: {
          type: type || "general",
          reference_id: reference_id || "",
          click_action: "FLUTTER_NOTIFICATION_CLICK",
        },
        android: {
          notification: {
            channel_id: "mewahdi_main",
            priority: "high",
            sound: "default",
          },
        },
        apns: {
          payload: { aps: { sound: "default", badge: 1 } },
        },
      };

      const response = await admin.messaging().send(message);

      await db.collection("notifications").add({
        user_id,
        title,
        body,
        type: type || "general",
        reference_id: reference_id || null,
        is_read: false,
        fcm_message_id: response,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      functions.logger.info(`Notification sent to uid=${user_id} type=${type}`);
      return { sent: true, message_id: response };
    } catch (err) {
      functions.logger.error("sendNotification error:", err);
      return { sent: false, error: err.message };
    }
  });

exports.onRequestMatched = functions
  .region("europe-west1")
  .firestore.document("requests/{requestId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    if (before.status !== "matched" && after.status === "matched") {
      const requesterId = after.requester_id;
      if (!requesterId || requesterId === "external") return;

      const userDoc = await db.collection("users").doc(requesterId).get();
      const fcmToken = userDoc.data()?.fcm_token;
      if (!fcmToken) return;

      const title = "A hoster accepted your meal request!";
      const body = `Your ${after.food_type} request has been matched with a hoster.`;

      const message = {
        token: fcmToken,
        notification: { title, body },
        data: {
          type: "request_matched",
          reference_id: context.params.requestId,
          click_action: "FLUTTER_NOTIFICATION_CLICK",
        },
      };

      await admin.messaging().send(message);

      await db.collection("notifications").add({
        user_id: requesterId,
        title,
        body,
        type: "request_matched",
        reference_id: context.params.requestId,
        is_read: false,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      functions.logger.info(`Matched notification sent to ${requesterId}`);
    }
  });

// ═══════════════════════════════════════════════════════════════════════════════
//  5. DELIVER ADDIS MENU & PRICE SYNC
// ═══════════════════════════════════════════════════════════════════════════════

const DELIVER_ADDIS_BASE = "https://deliveraddis.com";

function slugify(text) {
  return String(text || "")
    .toLowerCase()
    .trim()
    .replace(/[^a-z0-9]+/g, "_")
    .replace(/^_+|_+$/g, "")
    .slice(0, 60);
}

function parseEtbPrice(text) {
  const match = String(text || "")
    .replace(/,/g, "")
    .match(/(\d+(?:\.\d{1,2})?)\s*ETB/i);
  return match ? parseFloat(match[1]) : 0;
}

async function commitInChunks(operations) {
  for (let i = 0; i < operations.length; i += 400) {
    const batch = db.batch();
    const chunk = operations.slice(i, i + 400);
    for (const op of chunk) {
      batch.set(op.ref, op.data, { merge: true });
    }
    await batch.commit();
  }
}

async function scrapeSingleRestaurant(slug, cardMeta = {}) {
  const url = `${DELIVER_ADDIS_BASE}/restaurants/${slug}`;
  const { data: html } = await axios.get(url, {
    timeout: 15000,
    headers: { "User-Agent": "Mozilla/5.0 (compatible; MewahdiSync/1.0)" },
  });

  const $ = cheerio.load(html);
  const restaurantId = slugify(slug);

  const rawTitle = $("h1").first().text().trim() || $("title").text().split("-")[0].trim();
  const name = rawTitle || cardMeta.name || slug;
  const description =
    $('meta[name="description"]').attr("content")?.trim() ||
    cardMeta.description ||
    "";
  const cuisine = cardMeta.cuisine || "Restaurant";
  const pageTextLower = $.text().toLowerCase();
  const isFastingFriendly =
    cardMeta.isFastingFriendly || cuisine.toLowerCase().includes("fasting");

  const itemsMap = new Map();
  let currentCategory = "Menu";

  $("h2, h3, h4, div, li, article").each((_, el) => {
    const tag = el.tagName?.toLowerCase();
    const text = $(el).text().replace(/\s+/g, " ").trim();

    if ((tag === "h2" || tag === "h3" || tag === "h4") && text.length > 1 && text.length < 45) {
      if (!/ETB/i.test(text) && !/deliver addis|new restaurants|days|delivery hours/i.test(text)) {
        currentCategory = text;
      }
      return;
    }

    const etbMatches = text.match(/\d[\d,]*(?:\.\d{1,2})?\s*ETB/gi);
    if (!etbMatches || etbMatches.length !== 1) return;
    if (text.length > 500) return;

    const priceEtb = parseEtbPrice(etbMatches[0]);
    if (priceEtb <= 0) return;

    const headingEl = $(el).find("h3, h4, h5, strong, b").first();
    let itemName = headingEl.text().replace(/\s+/g, " ").trim();

    if (!itemName || /ETB/i.test(itemName)) {
      const beforePrice = text.split(etbMatches[0])[0].trim();
      itemName = beforePrice.split(".")[0].trim();
    }

    itemName = itemName.replace(/^\*\s*/, "").trim();
    if (!itemName || itemName.length < 2 || itemName.length > 80) return;

    let itemDesc = text
      .replace(itemName, "")
      .replace(etbMatches[0], "")
      .replace(/Choose\?.*$/i, "")
      .replace(/\s+/g, " ")
      .trim();

    const itemId = `${restaurantId}_${slugify(itemName)}`;
    if (!itemsMap.has(itemId)) {
      itemsMap.set(itemId, {
        ref: db.collection("menu").doc(itemId),
        data: {
          restaurant_id: restaurantId,
          name: itemName,
          description: itemDesc,
          category: currentCategory,
          price_etb: priceEtb,
          is_available: true,
          has_spicy: /spicy|chili|chilly|mitmita|berbere/i.test(`${itemName} ${itemDesc}`),
          max_sides: 0,
          options: {},
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
      });
    }
  });

  const restaurantOp = {
    ref: db.collection("restaurants").doc(restaurantId),
    data: {
      name,
      description,
      cuisine,
      emoji: "",
      image_url: cardMeta.imageUrl || null,
      rating: 4.5,
      open_hour: 8,
      close_hour: 21,
      is_fasting_friendly: isFastingFriendly,
      min_delivery_km: 3.0,
      max_delivery_km: 9.0,
      min_delivery_fee_etb: 120.0,
      max_delivery_fee_etb: 300.0,
      source_url: url,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    },
  };

  return {
    restaurantOp,
    itemOps: Array.from(itemsMap.values()),
    isOpenNow: pageTextLower.includes("open"),
  };
}

async function runFullDeliverAddisSync() {
  const { data: listHtml } = await axios.get(`${DELIVER_ADDIS_BASE}/restaurants`, {
    timeout: 20000,
    headers: { "User-Agent": "Mozilla/5.0 (compatible; MewahdiSync/1.0)" },
  });

  const $ = cheerio.load(listHtml);
  const restaurantsToFetch = new Map();

  $('a[href^="/restaurants/"]').each((_, el) => {
    const href = $(el).attr("href") || "";
    const cleanPath = href.split("?")[0].replace(/\/+$/, "");
    const parts = cleanPath.split("/");
    if (parts.length === 3 && parts[2] && parts[2] !== "cuisines") {
      const slug = parts[2];
      if (!restaurantsToFetch.has(slug)) {
        const img = $(el).find("img").first().attr("src") || null;
        const text = $(el).text().replace(/\s+/g, " ").trim();
        restaurantsToFetch.set(slug, {
          name: text.split("Open")[0].split("Closed")[0].trim(),
          imageUrl: img && img.startsWith("http") ? img : img ? `${DELIVER_ADDIS_BASE}${img}` : null,
          isFastingFriendly: /fasting/i.test(text),
        });
      }
    }
  });

  const slugs = Array.from(restaurantsToFetch.keys());
  const allOperations = [];
  let restaurantsSynced = 0;
  let itemsSynced = 0;

  for (let i = 0; i < slugs.length; i += 5) {
    const batchSlugs = slugs.slice(i, i + 5);
    const results = await Promise.allSettled(
      batchSlugs.map((slug) => scrapeSingleRestaurant(slug, restaurantsToFetch.get(slug)))
    );

    for (const res of results) {
      if (res.status === "fulfilled" && res.value.itemOps.length > 0) {
        allOperations.push(res.value.restaurantOp);
        allOperations.push(...res.value.itemOps);
        restaurantsSynced++;
        itemsSynced += res.value.itemOps.length;
      }
    }
  }

  await commitInChunks(allOperations);
  return { restaurantsSynced, itemsSynced, totalFound: slugs.length };
}

exports.syncDeliverAddis = functions
  .region("europe-west1")
  .runWith({ timeoutSeconds: 300, memory: "512MB" })
  .https.onRequest(async (req, res) => {
    if (req.query.key !== "mewahdi2026") {
      res.status(403).send("Unauthorized: add ?key=mewahdi2026 to the URL.");
      return;
    }
    try {
      const summary = await runFullDeliverAddisSync();
      res.status(200).json({ success: true, ...summary });
    } catch (err) {
      functions.logger.error("syncDeliverAddis error:", err);
      res.status(500).json({ success: false, error: err.message });
    }
  });

exports.scheduledDeliverAddisSync = functions
  .region("europe-west1")
  .runWith({ timeoutSeconds: 300, memory: "512MB" })
  .pubsub.schedule("every 24 hours")
  .onRun(async () => {
    const summary = await runFullDeliverAddisSync();
    functions.logger.info("Scheduled Deliver Addis sync complete:", summary);
    return null;
  });
// ═══════════════════════════════════════════════════════════════════════════════
//  POLYGON AMOY SETTLEMENT PROOF
// ═══════════════════════════════════════════════════════════════════════════════
const crypto = require("crypto");

exports.recordBlockchainSettlement = functions
  .region("europe-west1")
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }
    const { request_id, amount_eur, amount_etb, payment_ref } = data;
    if (!request_id) {
      throw new functions.https.HttpsError("invalid-argument", "Missing request_id.");
    }

    const payload = `${request_id}:${amount_eur || 0}:${amount_etb || 0}:${payment_ref || ""}`;
    const digestHex = "0x" + crypto.createHash("sha256").update(payload).digest("hex");
    let txHash = digestHex;
    let mode = "deterministic_proof";

    if (process.env.POLYGON_PRIVATE_KEY) {
      const rpcUrl = process.env.POLYGON_AMOY_RPC || "https://rpc-amoy.polygon.technology";
      const provider = new ethers.JsonRpcProvider(rpcUrl);
      const wallet = new ethers.Wallet(process.env.POLYGON_PRIVATE_KEY, provider);
      const tx = await wallet.sendTransaction({
        to: wallet.address,
        value: 0,
        data: digestHex,
      });
      txHash = tx.hash;
      mode = "polygon_amoy_onchain";
    }

    await db.collection("transactions").doc(txHash).set({
      tx_hash: txHash,
      request_id,
      payer_uid: context.auth.uid,
      amount_eur: amount_eur || 0,
      amount_etb: amount_etb || 0,
      payment_ref: payment_ref || null,
      network: "polygon_amoy",
      mode,
      explorer_url: `https://amoy.polygonscan.com/tx/${txHash}`,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    await db.collection("requests").doc(request_id).update({
      status: "paid",
      settlement_tx_hash: txHash,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    return {
      success: true,
      txHash,
      mode,
      explorerUrl: `https://amoy.polygonscan.com/tx/${txHash}`,
    };
  });
