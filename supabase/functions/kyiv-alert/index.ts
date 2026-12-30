// Supabase Edge Function "kyiv-alert". Лише читання публічних даних: без бази, ключів і персональних даних.
import { compact } from "./core.ts";
const API = "https://neptun.in.ua/api/v1/";

async function get(path: string) {
  const r = await fetch(API + path, { signal: AbortSignal.timeout(8000) });
  if (!r.ok) throw new Error(path + " " + r.status);
  return await r.json();
}

let cached: { at: number; body: string } | null = null;

Deno.serve(async (req) => {
  if (req.method !== "GET") return new Response(null, { status: 405 });
  const headers = { "Content-Type": "application/json", "Cache-Control": "public, max-age=10" };
  if (cached && Date.now() - cached.at < 10_000) return new Response(cached.body, { headers });
  try {
    const [alerts, threats] = await Promise.all([get("alerts"), get("threats").catch(() => null)]);
    cached = { at: Date.now(), body: JSON.stringify(compact(alerts, threats)) };
    return new Response(cached.body, { headers });
  } catch (_) {
    // Помилка, а не «тривоги немає»: годинник покаже сірий знак питання.
    return new Response('{"error":"upstream"}', { status: 502, headers: { "Content-Type": "application/json" } });
  }
});
