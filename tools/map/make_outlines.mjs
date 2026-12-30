// Генерує shared/source/Outlines.mc: Київ, райони Київської області й сусідні області для мапи тривог.
// Дані: https://neptun.in.ua/oblasts.geojson і raions.geojson.
// Запуск: node make_outlines.mjs oblasts.geojson raions.geojson Outlines.mc
import { readFileSync, writeFileSync } from "node:fs";
const [src, srcRaions, out] = process.argv.slice(2);
// Порядок сусідів такий самий, як у полі n відповіді kyiv-alert
const KEYS = ["київська", "житомирська", "чернігівська", "черкаська", "полтавська", "вінницька"];
// Порядок районів такий самий, як у полі r
const RAIONS = ["бучанський", "вишгородський", "броварський", "бориспільський", "обухівський", "білоцерківський", "фастівський"];
const TOL = 2.5, MAX_POINTS = 64; // км; обмеження fillPolygon
const K = Math.cos((50.45 * Math.PI) / 180) * 111.3;
const feats = [src, srcRaions].flatMap((f) => JSON.parse(readFileSync(f, "utf8")).features);
const area = (r) => Math.abs(r.reduce((s, p, i) => { const q = r[(i + 1) % r.length]; return s + p[0] * q[1] - q[0] * p[1]; }, 0));
function ring(key) {
  const f = feats.find((x) => x.properties.key === key);
  if (!f) throw new Error("Немає області " + key);
  const polys = f.geometry.type === "Polygon" ? [f.geometry.coordinates] : f.geometry.coordinates;
  const r = polys.map((p) => p[0].map(([lon, lat]) => [(lon - 30.52) * K, -(lat - 50.45) * 111.3])).sort((a, b) => area(b) - area(a))[0];
  return String(r[0]) === String(r.at(-1)) ? r.slice(0, -1) : r;
}
function segDist(p, a, b) {
  const dx = b[0] - a[0], dy = b[1] - a[1], l = dx * dx + dy * dy;
  const t = l ? Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l)) : 0;
  return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy);
}
function simplify(l, tol) {
  if (l.length < 3) return l;
  let m = 0, k = 0;
  for (let i = 1; i < l.length - 1; i++) { const d = segDist(l[i], l[0], l.at(-1)); if (d > m) { m = d; k = i; } }
  return m <= tol ? [l[0], l.at(-1)] : [...simplify(l.slice(0, k + 1), tol).slice(0, -1), ...simplify(l.slice(k), tol)];
}

// Спільна межа двох сусідів спрощується один раз, тому заливки стикаються без щілин
const edge = (a, b) => [String(a), String(b)].sort().join("|");
function topology(keys, tol) {
const rings = keys.map(ring);
const owners = new Map();
rings.forEach((r, n) => r.forEach((p, i) => { const e = edge(p, r[(i + 1) % r.length]); owners.set(e, [...(owners.get(e) ?? []), n]); }));
const arcs = new Map();
const polys = rings.map((r) => {
  const own = r.map((p, i) => owners.get(edge(p, r[(i + 1) % r.length])).join());
  const cuts = own.map((o, i) => i).filter((i) => own[i] !== own[(i + r.length - 1) % r.length]);
  if (!cuts.length) cuts.push(0);
  const poly = [];
  cuts.forEach((c, j) => {
    const len = ((cuts[(j + 1) % cuts.length] - c + r.length - 1) % r.length) + 1;
    const raw = Array.from({ length: len + 1 }, (_, i) => r[(c + i) % r.length]);
    const id = edge(raw[0], raw.at(-1)) + own[c];
    const same = arcs.get(id);
    const line = same ? (String(same.line[0]) === String(raw[0]) ? same.line : [...same.line].reverse()) : simplify(raw, tol);
    if (!same) arcs.set(id, { line, owners: own[c].split(",").map(Number) });
    poly.push(...line.slice(0, -1));
  });
  return poly;
});
return { polys, arcs: [...arcs.values()] };
}
const obl = topology(KEYS, TOL), rai = topology(RAIONS, 1.8);
const polys = [...obl.polys.slice(1), ...rai.polys], names = [...KEYS.slice(1), ...RAIONS];

// Багатокутники понад 64 точки ріжемо прямими навпіл
function half(poly, ax, c, sign) {
  const res = [];
  poly.forEach((p, i) => {
    const q = poly[(i + 1) % poly.length], a = (p[ax] - c) * sign, b = (q[ax] - c) * sign;
    if (a >= 0) res.push(p);
    if ((a > 0 && b < 0) || (a < 0 && b > 0)) { const t = a / (a - b); res.push([p[0] + t * (q[0] - p[0]), p[1] + t * (q[1] - p[1])]); }
  });
  return res;
}
function split(poly) {
  if (poly.length <= MAX_POINTS) return [poly];
  const options = [0, 1].map((ax) => { const v = poly.map((p) => p[ax]).sort((a, b) => a - b), c = v[v.length >> 1] + 0.01; return [half(poly, ax, c, 1), half(poly, ax, c, -1)]; });
  const best = options.sort((a, b) => Math.max(a[0].length, a[1].length) - Math.max(b[0].length, b[1].length))[0];
  return best.flatMap(split);
}
const flat = (l) => {
  const pts = l.map((p) => p.map(Math.round));
  return pts.filter((p, i) => !i || String(p) !== String(pts[i - 1])).flat();
};
const city = ring("м. київ"), h = city.length >> 1;
const kyiv = [...simplify(city.slice(0, h + 1), 0.9).slice(0, -1), ...simplify([...city.slice(h), city[0]], 0.9).slice(0, -1)];
if (kyiv.length > MAX_POINTS) throw new Error("Контур Києва завеликий");
const pieces = polys.map((p) => split(p).map(flat));
const list = (a) => a.map((l) => "        [" + l.join(", ") + "]").join(",\n");
const kArcs = obl.arcs.filter((a) => a.owners.includes(0)).map((a) => flat(a.line)), nArcs = obl.arcs.filter((a) => !a.owners.includes(0)).map((a) => flat(a.line));
const rArcs = rai.arcs.filter((a) => a.owners.length > 1).map((a) => flat(a.line));
const block = (a) => a.map((p) => "    [\n" + list(p) + "\n    ]").join(",\n");
writeFileSync(out, `import Toybox.Lang;

// Згенеровано tools/map/make_outlines.mjs із меж NEPTUN. Кілометри від центру Києва (схід, південь).
module Outlines {
    const KYIV as Array<Float> = [${kyiv.flat().map((v) => v.toFixed(1)).join(", ")}];
    // Заливка: ${KEYS.slice(1).join(", ")}. Кожна область складається з частин до 64 точок.
    const AREAS as Array<Array<Array<Number>>> = [
${block(pieces.slice(0, KEYS.length - 1))}
    ];
    // Райони: ${RAIONS.join(", ")}
    const RAIONS as Array<Array<Array<Number>>> = [
${block(pieces.slice(KEYS.length - 1))}
    ];
    // Межі між районами
    const RAION_BORDERS as Array<Array<Number>> = [
${list(rArcs)}
    ];
    // Межі між сусідніми областями
    const BORDERS as Array<Array<Number>> = [
${list(nArcs)}
    ];
    // Межа Київської області
    const OBLAST as Array<Array<Number>> = [
${list(kArcs)}
    ];
}
`);
const sum = (l) => l.reduce((s, p) => s + area(p), 0);
polys.forEach((p, i) => console.log(names[i], p.length, "точок ->", pieces[i].map((x) => x.length / 2).join("+"), "площа", (area(p) / 2).toFixed(0), "км2, частини", (sum(split(p)) / 2).toFixed(0)));
console.log("Київ", kyiv.length, "меж", nArcs.length, "+", kArcs.length);
