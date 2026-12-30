// Стискає відповідь NEPTUN (~26 КБ) до кількох сотень байтів для годинника.
const KYIV = { lat: 50.45, lon: 30.52 };
const MAX_KM = 250;
const MAX_THREATS = 6;
const CODES: Record<string, number> = { uav: 0, missile: 1, ballistic: 2, kab: 3, mig31k: 4, recon: 5, fpv: 6 };

// Сусідні області в тому самому порядку, що й у shared/source/Outlines.mc
const NEIGHBOURS = ["Житомирська", "Чернігівська", "Черкаська", "Полтавська", "Вінницька"];
// Райони Київської області, порядок теж із Outlines.mc
const RAIONS = ["бучанський", "вишгородський", "броварський", "бориспільський", "обухівський", "білоцерківський", "фастівський"];

const epoch = (s?: string) => (s ? Math.floor(Date.parse(s) / 1000) || 0 : 0);

// deno-lint-ignore no-explicit-any
export function compact(alerts: any, threats: any | null, now = Date.now()) {
  if (!Array.isArray(alerts?.raions) || !Array.isArray(alerts?.oblasts)) throw new Error("bad alerts");
  const all = [...alerts.oblasts, ...alerts.raions];
  // Будь-який рівень для Києва є тривогою. Сайт NEPTUN вважає червоний вищим, а тривогу без рівня показує червоною.
  const kyiv = all.find((a) => a.key === "м. київ");
  const whole = alerts.oblasts.some((a: { key: string }) => a.key === "київська");
  // Стан області: 1 спокійно, 2 жовтий і 3 червоний у частині районів, 4 жовтий і 5 червоний у всій області.
  // Рівень не вказано, отже червоний. Якщо рівні різні, береться вищий.
  const status = (name: string) => {
    // deno-lint-ignore no-explicit-any
    const red = (l: any[]) => l.some((a) => a.level !== "yellow");
    const full = alerts.oblasts.filter((a: { key: string }) => a.key === name.toLowerCase());
    const part = alerts.raions.filter((a: { oblast: string; key: string }) => a.oblast === name + " область" && a.key !== "м. київ");
    if (full.length) return red([...full, ...part]) ? 5 : 4;
    if (part.length) return red(part) ? 3 : 2;
    return 1;
  };
  const own = alerts.oblasts.filter((a: { key: string }) => a.key === "київська");
  const raion = (key: string) => {
    // deno-lint-ignore no-explicit-any
    const l: any[] = [...own, ...alerts.raions.filter((a: { oblast: string; key: string }) => a.oblast === "Київська область" && a.key === key)];
    return !l.length ? 1 : l.some((a) => a.level !== "yellow") ? 5 : 4;
  };
  const raions = alerts.raions.filter((a: { oblast: string; key: string }) =>
    a.oblast === "Київська область" && a.key !== "м. київ").length;

  // [код, кількість, км на схід, км на південь, курс або -1, відстань або -1]
  let th: number[][] | null = null;
  if (Array.isArray(threats?.threats)) {
    th = [];
    for (const t of threats.threats) {
      if (t.advisory || t.status === "resolved") continue;
      const code = /шахед/i.test(t.title ?? "") ? 7 : CODES[t.type] ?? 8;
      const count = Math.max(1, t.count || 1);
      if (t.areaOnly) {
        // Відома лише область: ані точки, ані відстані показувати не можна.
        if (/^(Київська область|м\. Київ|Київ)$/.test(t.region ?? "")) th.push([code, count, 0, 0, -1, -1]);
        continue;
      }
      if (typeof t.lat !== "number" || typeof t.lon !== "number") continue;
      const x = (t.lon - KYIV.lon) * Math.cos((KYIV.lat * Math.PI) / 180) * 111.3;
      const y = -(t.lat - KYIV.lat) * 111.3;
      const d = Math.round(Math.hypot(x, y));
      if (d > MAX_KM) continue;
      const h = typeof t.heading === "number" ? Math.round(t.heading) % 360 : -1;
      th.push([code, count, Math.round(x), Math.round(y), h, d]);
    }
    th.sort((a, b) => (a[5] < 0 ? 9999 : a[5]) - (b[5] < 0 ? 9999 : b[5]));
    th = th.slice(0, MAX_THREATS);
  }
  return {
    t: Math.floor(now / 1000),
    k: kyiv ? 1 : 0,
    // Рівень тривоги в Києві: 0 не вказано або тривоги немає, 1 жовтий, 2 червоний
    kl: kyiv?.level === "yellow" ? 1 : kyiv?.level === "red" ? 2 : 0,
    ks: epoch(kyiv?.since),
    o: whole ? 99 : raions,
    // Стан Київської області й сусідніх областей
    os: status("Київська"),
    n: NEIGHBOURS.map(status),
    // Стан кожного району: 1 спокійно, 4 жовтий, 5 червоний
    r: RAIONS.map(raion),
    // Немає ключа th, якщо дані про цілі недоступні
    ...(th ? { th } : {}),
  };
}
