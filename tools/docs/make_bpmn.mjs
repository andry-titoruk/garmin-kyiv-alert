// Генерує BPMN 2.0 зі схемою оновлення даних: node make_bpmn.mjs <файл.bpmn> [en]
import { writeFileSync } from "node:fs";
const SIZE = { start: [36, 36], timer: [36, 36], message: [36, 36], cond: [36, 36], wait: [36, 36], end: [36, 36], x: [50, 50], task: [120, 70] };
// id: [тип, x, y центра, підпис, [x, y, ширина підпису]]
const W = {
  w_timer: ["timer", 220, 190, "Кожні 5 хв (:00, :05, :10…)", [165, 214, 110]],
  w_open: ["start", 220, 300, "Відкрито мапу або короткий перегляд", [150, 322, 140]],
  w_phone: ["x", 320, 190, "Телефон поруч?", [275, 218, 90]],
  w_no: ["end", 320, 85, "Запиту немає", [212, 78, 85]],
  w_join: ["x", 430, 190, ""],
  w_get: ["task", 560, 190, "Запитати свіжі дані"],
  w_ok: ["x", 700, 190, "Дані отримано?", [655, 218, 90]],
  w_pub: ["task", 850, 190, "Зберегти й передати циферблату"],
  w_join2: ["x", 980, 190, ""],
  w_still: ["x", 1090, 190, "Мапа відкрита?", [1045, 218, 90]],
  w_wait: ["wait", 1090, 50, "30 секунд", [1115, 43, 70]],
  w_end: ["end", 1210, 190, "Чекаємо наступної події", [1160, 214, 100]],
};
const F = {
  f_timer: ["timer", 220, 620, "Кожні 5 хв", [180, 644, 80]],
  f_old: ["x", 320, 620, "Віджет передає дані?", [265, 648, 110]],
  f_fresh: ["end", 320, 540, "Запит не потрібен", [205, 533, 92]],
  f_phone: ["x", 440, 620, "Телефон поруч?", [395, 648, 90]],
  f_no: ["end", 440, 540, "Запиту немає", [462, 533, 50]],
  f_get: ["task", 590, 620, "Запитати дані самостійно"],
  f_ok: ["x", 730, 620, "Дані отримано?", [757, 628, 90]],
  f_keep: ["end", 730, 700, "Лишаються попередні дані", [755, 693, 150]],
  f_msg: ["message", 850, 540, "Надійшли дані віджета", [875, 510, 130]],
  f_save: ["task", 1000, 620, "Зберегти дані"],
  f_end: ["end", 1130, 620, "Дані оновлено", [1085, 644, 90]],
};
const D = {
  d_start: ["cond", 220, 850, "Нові дані, нова хвилина або екран активовано", [160, 874, 120]],
  d_on: ["x", 340, 850, "Екран активний?", [295, 808, 90]],
  d_stale: ["x", 490, 850, "Даним понад 15 хв або їх немає?", [435, 795, 110]],
  d_alert: ["x", 640, 850, "Тривога в Києві?", [595, 808, 90]],
  d_black: ["task", 340, 950, "Чорний екран"],
  d_grey: ["task", 490, 950, "Сіра мапа зі знаком «?»"],
  d_small: ["task", 640, 950, "Панорама й мала мапа області"],
  d_map: ["task", 800, 850, "Велика мапа тривоги"],
  d_end: ["end", 940, 850, "Показано", [962, 843, 60]],
};
const N = { ...W, ...F, ...D };
// [звідки, куди, точки, підпис, [x, y]]
const E = [
  ["w_timer", "w_phone", [[238, 190], [295, 190]]],
  ["w_phone", "w_no", [[320, 165], [320, 103]], "ні", [327, 130]],
  ["w_phone", "w_join", [[345, 190], [405, 190]], "так", [360, 172]],
  ["w_open", "w_join", [[238, 300], [430, 300], [430, 215]]],
  ["w_join", "w_get", [[455, 190], [500, 190]]],
  ["w_get", "w_ok", [[620, 190], [675, 190]]],
  ["w_ok", "w_pub", [[725, 190], [790, 190]], "так", [745, 172]],
  ["w_ok", "w_join2", [[700, 165], [700, 110], [980, 110], [980, 165]], "ні: лишаються попередні дані", [745, 92]],
  ["w_pub", "w_join2", [[910, 190], [955, 190]]],
  ["w_join2", "w_still", [[1005, 190], [1065, 190]]],
  ["w_still", "w_end", [[1115, 190], [1192, 190]], "ні", [1140, 172]],
  ["w_still", "w_wait", [[1090, 165], [1090, 68]], "так", [1097, 130]],
  ["w_wait", "w_join", [[1072, 50], [430, 50], [430, 165]]],
  ["f_timer", "f_old", [[238, 620], [295, 620]]],
  ["f_old", "f_fresh", [[320, 595], [320, 558]], "так", [327, 570]],
  ["f_old", "f_phone", [[345, 620], [415, 620]], "ні", [365, 602]],
  ["f_phone", "f_no", [[440, 595], [440, 558]], "ні", [447, 570]],
  ["f_phone", "f_get", [[465, 620], [530, 620]], "так", [482, 602]],
  ["f_get", "f_ok", [[650, 620], [705, 620]]],
  ["f_ok", "f_keep", [[730, 645], [730, 682]], "ні", [710, 655]],
  ["f_ok", "f_save", [[755, 620], [940, 620]], "так", [860, 602]],
  ["f_msg", "f_save", [[868, 540], [1000, 540], [1000, 585]]],
  ["f_save", "f_end", [[1060, 620], [1112, 620]]],
  ["d_start", "d_on", [[238, 850], [315, 850]]],
  ["d_on", "d_black", [[340, 875], [340, 915]], "ні", [347, 885]],
  ["d_on", "d_stale", [[365, 850], [465, 850]], "так", [405, 832]],
  ["d_stale", "d_grey", [[490, 875], [490, 915]], "так", [497, 885]],
  ["d_stale", "d_alert", [[515, 850], [615, 850]], "ні", [560, 832]],
  ["d_alert", "d_small", [[640, 875], [640, 915]], "ні", [647, 885]],
  ["d_alert", "d_map", [[665, 850], [740, 850]], "так", [692, 832]],
  ["d_map", "d_end", [[860, 850], [922, 850]]],
  ["d_black", "d_end", [[340, 985], [340, 1010], [940, 1010], [940, 868]]],
  ["d_grey", "d_end", [[490, 985], [490, 1010], [940, 1010], [940, 868]]],
  ["d_small", "d_end", [[640, 985], [640, 1010], [940, 1010], [940, 868]]],
];
const M = [
  ["w_get", "P_server", [[545, 225], [545, 400]], "запит", [505, 375]],
  ["P_server", "w_get", [[575, 400], [575, 225]], "стани й цілі", [582, 375]],
  ["f_get", "P_server", [[575, 585], [575, 460]], "запит", [535, 468]],
  ["P_server", "f_get", [[605, 460], [605, 585]], "стани й цілі", [612, 468]],
  ["w_pub", "f_msg", [[850, 225], [850, 522]], "стани й цілі", [857, 420]],
];
// Англійська версія: node make_bpmn.mjs <файл.bpmn> en
const EN = {
  "Кожні 5 хв (:00, :05, :10…)": "Every 5 min (:00, :05, :10…)", "Відкрито мапу або короткий перегляд": "Map or glance opened",
  "Телефон поруч?": "Phone nearby?", "Запиту немає": "No request", "Запитати свіжі дані": "Request fresh data", "Дані отримано?": "Data received?",
  "Зберегти й передати циферблату": "Save and pass to the watch face", "Мапа відкрита?": "Map open?", "30 секунд": "30 seconds",
  "Чекаємо наступної події": "Wait for the next event", "Кожні 5 хв": "Every 5 min", "Віджет передає дані?": "Widget sending data?",
  "Запит не потрібен": "No request needed", "Запитати дані самостійно": "Request data directly", "Лишаються попередні дані": "Previous data stays",
  "Надійшли дані віджета": "Widget data arrived", "Зберегти дані": "Save data", "Дані оновлено": "Data updated",
  "Нові дані, нова хвилина або екран активовано": "New data, new minute or screen woken", "Екран активний?": "Screen active?",
  "Даним понад 15 хв або їх немає?": "Data missing or over 15 min old?", "Тривога в Києві?": "Alert in Kyiv?", "Чорний екран": "Black screen",
  "Сіра мапа зі знаком «?»": "Grey map with “?”", "Панорама й мала мапа області": "Skyline and small oblast map", "Велика мапа тривоги": "Full-screen alert map",
  "Показано": "Shown", "так": "yes", "ні": "no", "ні: лишаються попередні дані": "no: previous data stays", "запит": "request", "стани й цілі": "states and targets",
  "нові дані, нова хвилина або екран активовано": "new data, new minute or screen woken", "Віджет «Тривога Київ»": "Widget “Тривога Київ”",
  "Сервер kyiv-alert (дані NEPTUN)": "kyiv-alert server (NEPTUN data)", "Циферблат «Нічний Київ»": "Watch face “Нічний Київ”",
  "Отримання даних": "Getting data", "Показ": "Display",
};
const tr = (s) => {
  if (process.argv[3] !== "en" || !s) return s;
  if (!EN[s]) throw new Error("Немає перекладу: " + s);
  return EN[s];
};
for (const n of Object.values(N)) n[3] = tr(n[3]);
for (const e of [...E, ...M]) e[3] = tr(e[3]);
// «request» довше за «запит», тому підпис відсувається від стрілки
if (process.argv[3] === "en") for (const e of M) if (e[3] === "request") e[4][0] -= 14;
const esc = (s) => s.replaceAll("&", "&amp;").replaceAll('"', "&quot;").replaceAll("<", "&lt;");
const all = E.map((e, i) => ["s" + i, ...e]), msg = M.map((e, i) => ["m" + i, ...e]);
const TAG = { start: "startEvent", timer: "startEvent", message: "startEvent", cond: "startEvent", wait: "intermediateCatchEvent", end: "endEvent", x: "exclusiveGateway", task: "task" };
const every = (v) => `<bpmn:timerEventDefinition><bpmn:${v[0]} xsi:type="bpmn:tFormalExpression">${v[1]}</bpmn:${v[0]}></bpmn:timerEventDefinition>`;
const DEF = { timer: every(["timeCycle", "R/PT5M"]), wait: every(["timeDuration", "PT30S"]), message: "<bpmn:messageEventDefinition/>",
  cond: `<bpmn:conditionalEventDefinition><bpmn:condition xsi:type="bpmn:tFormalExpression">${tr("нові дані, нова хвилина або екран активовано")}</bpmn:condition></bpmn:conditionalEventDefinition>` };
const node = ([id, [t, , , name]]) => `<bpmn:${TAG[t]} id="${id}"${name ? ` name="${esc(name)}"` : ""}>` +
  all.filter((e) => e[2] === id).map((e) => `<bpmn:incoming>${e[0]}</bpmn:incoming>`).join("") +
  all.filter((e) => e[1] === id).map((e) => `<bpmn:outgoing>${e[0]}</bpmn:outgoing>`).join("") + (DEF[t] ?? "") + `</bpmn:${TAG[t]}>`;
const flows = (set) => all.filter((e) => set[e[1]]).map(([id, a, b, , n]) => `<bpmn:sequenceFlow id="${id}"${n ? ` name="${esc(n)}"` : ""} sourceRef="${a}" targetRef="${b}"/>`).join("\n");
const lane = (id, name, set) => `<bpmn:lane id="${id}" name="${name}">${Object.keys(set).map((k) => `<bpmn:flowNodeRef>${k}</bpmn:flowNodeRef>`).join("")}</bpmn:lane>`;
const box = (x, y, w, h) => `<dc:Bounds x="${x}" y="${y}" width="${w}" height="${h}"/>`;
const shape = (id, b, extra = "", label = "") => `<bpmndi:BPMNShape id="${id}_di" bpmnElement="${id}"${extra}>${box(...b)}${label}</bpmndi:BPMNShape>`;
const lab = (l, w = 40) => (l ? `<bpmndi:BPMNLabel>${box(l[0], l[1], l[2] ?? w, 14)}</bpmndi:BPMNLabel>` : "");
const edge = ([id, , , pts, n, l]) => `<bpmndi:BPMNEdge id="${id}_di" bpmnElement="${id}">${pts.map(([x, y]) => `<di:waypoint x="${x}" y="${y}"/>`).join("")}${n ? lab([...l, n.length * 6.5]) : ""}</bpmndi:BPMNEdge>`;
const xml = `<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" xmlns:di="http://www.omg.org/spec/DD/20100524/DI" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" id="defs" targetNamespace="urn:kyiv-alert:data-updates">
<bpmn:collaboration id="C">
<bpmn:participant id="P_widget" name="${tr("Віджет «Тривога Київ»")}" processRef="Widget"/>
<bpmn:participant id="P_server" name="${tr("Сервер kyiv-alert (дані NEPTUN)")}"/>
<bpmn:participant id="P_face" name="${tr("Циферблат «Нічний Київ»")}" processRef="Face"/>
${msg.map(([id, a, b, , n]) => `<bpmn:messageFlow id="${id}" name="${esc(n)}" sourceRef="${a}" targetRef="${b}"/>`).join("\n")}
</bpmn:collaboration>
<bpmn:process id="Widget" isExecutable="false">
${Object.entries(W).map(node).join("\n")}
${flows(W)}
</bpmn:process>
<bpmn:process id="Face" isExecutable="false">
<bpmn:laneSet id="LS">${lane("L_data", tr("Отримання даних"), F)}${lane("L_show", tr("Показ"), D)}</bpmn:laneSet>
${[...Object.entries(F), ...Object.entries(D)].map(node).join("\n")}
${flows({ ...F, ...D })}
</bpmn:process>
<bpmndi:BPMNDiagram id="Dg"><bpmndi:BPMNPlane id="Pl" bpmnElement="C">
${shape("P_widget", [100, 10, 1200, 360], ' isHorizontal="true"')}
${shape("P_server", [460, 400, 260, 60], ' isHorizontal="true"')}
${shape("P_face", [100, 500, 1200, 540], ' isHorizontal="true"')}
${shape("L_data", [130, 500, 1170, 240], ' isHorizontal="true"')}
${shape("L_show", [130, 740, 1170, 300], ' isHorizontal="true"')}
${Object.entries(N).map(([id, [t, x, y, , l]]) => { const [w, h] = SIZE[t]; return shape(id, [x - w / 2, y - h / 2, w, h], t === "x" ? ' isMarkerVisible="true"' : "", lab(l)); }).join("\n")}
${[...all, ...msg].map(edge).join("\n")}
</bpmndi:BPMNPlane></bpmndi:BPMNDiagram>
</bpmn:definitions>
`;
writeFileSync(process.argv[2], xml);
