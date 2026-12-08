// Supabase Edge Function (products project): verify a Durba Gumroad membership key.
// The browser never decides premium status on its own; it asks this function.
// Env: GUMROAD_PRODUCT_ID (the membership product id), ALLOWED_ORIGIN (e.g. https://durba.app)
const PRODUCT_ID = Deno.env.get("GUMROAD_PRODUCT_ID") ?? "";
const ORIGIN = Deno.env.get("ALLOWED_ORIGIN") ?? "*";
const cors = { "Access-Control-Allow-Origin": ORIGIN, "Access-Control-Allow-Headers": "content-type, apikey, authorization", "Access-Control-Allow-Methods": "POST, OPTIONS" };

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });
  if (req.method !== "POST") return new Response("method", { status: 405, headers: cors });
  let key = "";
  try { key = String((await req.json()).key ?? "").trim(); } catch { /* fallthrough */ }
  if (!/^[A-Za-z0-9-]{8,64}$/.test(key)) return json({ active: false, reason: "bad_key" });

  // Gumroad: POST /v2/licenses/verify, no token needed; increment_uses_count=false so checks don't count as uses.
  const body = new URLSearchParams({ product_id: PRODUCT_ID, license_key: key, increment_uses_count: "false" });
  const r = await fetch("https://api.gumroad.com/v2/licenses/verify", { method: "POST", body });
  const d = await r.json().catch(() => ({}));
  if (!d.success) return json({ active: false, reason: "not_found" });
  const p = d.purchase ?? {};
  // A cancelled membership keeps access until Gumroad marks it ended.
  const ended = !!p.subscription_ended_at;
  const failed = !!p.subscription_failed_at;
  const refunded = !!(p.refunded || p.chargebacked || p.disputed);
  const active = !ended && !failed && !refunded;
  return json({ active, reason: active ? "ok" : refunded ? "refunded" : failed ? "payment_failed" : "ended", plan: p.variants ?? null });
});

function json(o: unknown) { return new Response(JSON.stringify(o), { headers: { ...cors, "Content-Type": "application/json" } }); }
