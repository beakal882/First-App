const fs = require("fs");
const cheerio = require("cheerio");
const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

const htmlFile = process.argv[2] || "add_burger.html";
const shouldWrite = process.argv.includes("--write");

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

const html = fs.readFileSync(htmlFile, "utf8");
const $ = cheerio.load(html);

const title = $("h1").first().text().trim() || $("title").text().split("-")[0].trim() || "Add Burger and Cafe";
const restaurantId = slugify(title) || "add_burger_and_cafe";

const items = [];
const seen = new Set();
let currentCategory = "Menu";

$("h2, h3, h4, div, li, article, tr").each((_, el) => {
  const tag = el.tagName?.toLowerCase();
  const text = $(el).text().replace(/\s+/g, " ").trim();

  if ((tag === "h2" || tag === "h3" || tag === "h4") && text.length > 1 && text.length < 50) {
    if (!/ETB/i.test(text) && !/deliver addis|delivery hours|days/i.test(text)) {
      currentCategory = text;
    }
    return;
  }

  const priceMatches = text.match(/\d[\d,]*(?:\.\d{1,2})?\s*ETB/gi);
  if (!priceMatches || priceMatches.length !== 1 || text.length > 600) return;

  const priceEtb = parseEtbPrice(priceMatches[0]);
  if (priceEtb <= 0) return;

  let name = $(el).find("h3, h4, h5, strong, b").first().text().replace(/\s+/g, " ").trim();
  if (!name || /ETB/i.test(name)) {
    name = text.split(priceMatches[0])[0].trim().split(".")[0].trim();
  }
  name = name.replace(/^\*\s*/, "").trim();
  if (!name || name.length < 2 || name.length > 90) return;

  const description = text
    .replace(name, "")
    .replace(priceMatches[0], "")
    .replace(/\s+/g, " ")
    .trim();

  const id = `${restaurantId}_${slugify(name)}`;
  if (seen.has(id)) return;
  seen.add(id);

  items.push({
    id,
    restaurant_id: restaurantId,
    name,
    description,
    category: currentCategory,
    price_etb: priceEtb,
    is_available: true,
    has_spicy: /spicy|chili|chilly|mitmita|berbere/i.test(`${name} ${description}`),
  });
});

console.log(`Restaurant: ${title} (${restaurantId})`);
console.log(`Parsed ${items.length} menu items. Sample (first 8):`);
console.log(JSON.stringify(items.slice(0, 8), null, 2));

if (shouldWrite) {
  (async () => {
    const serviceAccount = require("./serviceAccountKey.json");
    initializeApp({ credential: cert(serviceAccount) });
    const db = getFirestore();

    await db.collection("restaurants").doc(restaurantId).set({
      name: title,
      cuisine: "Multi-Cuisine",
      rating: 4.5,
      open_hour: 8,
      close_hour: 21,
      is_fasting_friendly: true,
      min_delivery_km: 3.0,
      max_delivery_km: 9.0,
      min_delivery_fee_etb: 120.0,
      max_delivery_fee_etb: 300.0,
      updated_at: FieldValue.serverTimestamp(),
    }, { merge: true });

    const batch = db.batch();
    for (const item of items) {
      const { id, ...data } = item;
      batch.set(db.collection("menu").doc(id), {
        ...data,
        max_sides: 0,
        options: {},
        updated_at: FieldValue.serverTimestamp(),
      }, { merge: true });
    }
    await batch.commit();
    console.log(`Saved restaurant "${title}" and ${items.length} items to Firestore!`);
  })();
} else {
  console.log("\nDry run only. To save this restaurant to Firestore, run:");
  console.log(`node parse_one.js ${htmlFile} --write`);
}
