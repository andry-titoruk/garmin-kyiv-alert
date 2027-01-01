// Supabase Edge Function "kyiv-alert". Лише читання публічних даних: нічого не зберігає, без персональних даних.
import { compact } from "./core.ts";
const API = "https://neptun.in.ua/api/v1/";

async function get(path: string) {
  const r = await fetch(API + path, { signal: AbortSignal.timeout(8000) });
  if (!r.ok) throw new Error(path + " " + r.status);
  return await r.json();
}

let cached: { at: number; body: string } | null = null;

// Безкоштовний тариф Supabase зупиняє проєкт, якщо до бази майже не звертаються.
// Тому в перші 10 хвилин кожної третьої години функція виконує "select 1": таблиць не читає, нічого не пише.
let pinged = -1;
async function keepAlive() {
  const now = new Date();
  const hour = now.getUTCHours();
  if (hour % 3 !== 0 || now.getUTCMinutes() >= 10 || pinged === hour) return;
  pinged = hour;
  try {
    const { default: postgres } = await import("npm:postgres@3.4.3");
    const sql = postgres(Deno.env.get("SUPABASE_DB_URL")!, { max: 1, prepare: false, connect_timeout: 10 });
    try {
      await sql`select 1`;
      console.log("keep-alive ok");
    } finally {
      await sql.end({ timeout: 5 });
    }
  } catch (e) {
    console.error("keep-alive failed", e instanceof Error ? e.name : "");
  }
}

Deno.serve(async (req) => {
  if (req.method !== "GET") return new Response(null, { status: 405 });
  // У фоні: годинник не чекає на базу
  // @ts-ignore EdgeRuntime є лише в Supabase
  EdgeRuntime.waitUntil(keepAlive());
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
