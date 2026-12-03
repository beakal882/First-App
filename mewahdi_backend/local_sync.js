const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");
const axios = require("axios");
const cheerio = require("cheerio");
const serviceAccount = require("./serviceAccountKey.json");

initializeApp({ credential: cert(serviceAccount) });
const db = getFirestore();

const DELIVER_ADDIS_BASE = "https://deliveraddis.com";
const BROWSER_HEADERS = {
  "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
  "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8",
  "Accept-Language": "en-US,en;q=0.9",
  "Referer": "https://deliveraddis.com/",
};

function slugify(text) {
  return String(text || "").toLowerCase().trim().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "").slice(0, 60);
}

function parseEtbPrice(text) {
  const match = String(text || "").replace(/,/g, "").match(/(\d+(?:\.\d{1,2})?)\s*ETB/i);
  return match ? parseFloat(match[1]) : 0;
}

async function commitInChunks(operations) {
  for (let i = 0; i < operations.length; i += 400) {
    const batch = db.batch();
    for (const op of operations.slice(i, i + 400)) {
      batch.set(op.ref, op.data, { merge: true });
    }
    await batch.commit();
  }
}

async function scrapeSingleRestaurant(slug, cardMeta = {}) {
  const url = `${DELIVER_ADDIS_BASE}/restaurants/${slug}`;
  const { data: html } = await axios.get(url, { timeout: 20000, headers: BROWSER_HEADERS });
  const $ = cheerio.load(html);
  const restaurantId = slugify(slug);
  const rawTitle = $("h1").first().text().trim() || $("title").text().split("-")[0].trim();
  const name = rawTitle || cardMeta.name || slug;
  const description = $('meta[name="description"]').attr("content")?.trim() || "";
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
    if (!etbMatches || etbMatches.length !== 1 || text.length > 500) return;
    const priceEtb = parseEtbPrice(etbMatches[0]);
    if (priceEtb <= 0) return;

    let itemName = $(el).find("h3, h4, h5, strong, b").first().text().replace(/\s+/g, " ").trim();
    if (!itemName || /ETB/i.test(itemName)) {
      itemName = text.split(etbMatches[0])[0].trim().split(".")[0].trim();
    }
    itemName = itemName.replace(/^\*\s*/, "").trim();
    if (!itemName || itemName.length < 2 || itemName.length > 80) return;

    const itemDesc = text.replace(itemName, "").replace(etbMatches[0], "").replace(/Choose\?.*$/i, "").replace(/\s+/g, " ").trim();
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
          updated_at: FieldValue.serverTimestamp(),
        },
      });
    }
  });

  return {
    restaurantOp: {
      ref: db.collection("restaurants").doc(restaurantId),
      data: {
        name,
        description,
        cuisine: "Restaurant",
        emoji: "",
        image_url: cardMeta.imageUrl || null,
        rating: 4.5,
        open_hour: 8,
        close_hour: 21,
        is_fasting_friendly: cardMeta.isFastingFriendly || false,
        min_delivery_km: 3.0,
        max_delivery_km: 9.0,
        min_delivery_fee_etb: 120.0,
        max_delivery_fee_etb: 300.0,
        source_url: url,
        updated_at: FieldValue.serverTimestamp(),
      },
    },
    itemOps: Array.from(itemsMap.values()),
  };
}

(async () => {
  console.log("Fetching restaurant list from Deliver Addis...");
  const { data: listHtml } = await axios.get(`${DELIVER_ADDIS_BASE}/restaurants`, { timeout: 20000, headers: BROWSER_HEADERS });
  const $ = cheerio.load(listHtml);
  const restaurantsToFetch = new Map();

  $('a[href^="/restaurants/"]').each((_, el) => {
    const cleanPath = ($(el).attr("href") || "").split("?")[0].replace(/\/+$/, "");
    const parts = cleanPath.split("/");
    if (parts.length === 3 && parts[2] && parts[2] !== "cuisines" && parts[2].toLowerCase() !== "cuisines") {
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
  console.log(`Found ${slugs.length} restaurants. Scraping menus...`);
  const allOperations = [];
  let restaurantsSynced = 0, itemsSynced = 0;

  for (let i = 0; i < slugs.length; i += 3) {
    const batchSlugs = slugs.slice(i, i + 3);
    const results = await Promise.allSettled(
      batchSlugs.map((slug) => scrapeSingleRestaurant(slug, restaurantsToFetch.get(slug)))
    );
    for (const res of results) {
      if (res.status === "fulfilled" && res.value.itemOps.length > 0) {
        allOperations.push(res.value.restaurantOp, ...res.value.itemOps);
        restaurantsSynced++;
        itemsSynced += res.value.itemOps.length;
      }
    }
    process.stdout.write(`\rProcessed ${Math.min(i + 3, slugs.length)}/${slugs.length} (${restaurantsSynced} synced, ${itemsSynced} dishes)...`);
  }

  console.log("\nSaving to Firestore...");
  await commitInChunks(allOperations);
  console.log(`DONE! Synced ${restaurantsSynced} restaurants and ${itemsSynced} menu items.`);
})();
