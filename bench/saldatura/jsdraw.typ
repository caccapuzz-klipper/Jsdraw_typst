// La stessa figura di originale.typ riscritta per jsdraw.
// Differenze dovute a funzioni che jsdraw non ha (ancora):
//   - curve hobby                -> curve Catmull-Rom (funzione `smooth` qui sotto)
//   - frecce con punta (mark)    -> linea + triangolo (funzione `arrow`)
//   - rect con angoli arrotondati -> rettangolo normale
// Il backend si sceglie con --input jsdraw-render=cetz|svg (default: auto).
#import "/lib.typ": jsdraw
#set page(width: 21cm, height: auto, margin: 1.5cm)
#set text(lang: "it")

#grid(
  columns: 2,
  gutter: 1em,
  [La saldatura ad arco sommerso è un procedimento autogeno per fusione in cui l'arco elettrico scocca tra un filo elettrodo fusibile, alimentato automaticamente, e il pezzo da saldare. L'arco risulta completamente sommerso e invisibile, poiché la zona di saldatura è ricoperta da un #strong[flusso] granulare (simile a polvere/sabbia) che svolge le medesime funzioni protettive della scoria nella saldatura a elettrodo rivestito, proteggendo il bagno dall'ossidazione dell'aria.

],
  jsdraw(unit: 1cm, ```js
const luma = (v, a = 1) => `rgba(${v}, ${v}, ${v}, ${a})`;

// ---------- gradienti (angoli Typst convertiti: Typst 90deg = jsdraw -90) ----------
const G = {
  base: linearGradient([luma(215), luma(178), luma(195)], { angle: -90 }),
  weld: linearGradient([luma(128), luma(88), luma(108)], { angle: -90 }),
  slag: linearGradient(["#6e35a3", "#451870", "#2d0e4a"], { angle: -90 }),
  moltenFlux: linearGradient(["#8e2c7d", "#e85d04", "#faa307"]),
  flux: linearGradient(["#ebe6dc", "#d4ccbe", "#beb5a5"], { angle: -90 }),
  poolOuter: radialGradient([["#e63946", 0], ["#b5171e", 0.55], ["#6e0d12", 1]]),
  poolInner: radialGradient([["#fff3b0", 0], ["#ff7b00", 0.35], ["#ef233c", 1]]),
  contact: linearGradient(["#784310", "#d98c36", "#f7cb77", "#b86b18", "#633409"]),
  wire: linearGradient(["#7d4018", "#f0a868", "#c46d30", "#6e3612"]),
  pipeCu: linearGradient(["#7c4732", "#dca084", "#f0bfa6", "#b87356", "#693926"]),
  pipeTip: linearGradient([luma(70), luma(145), luma(175), luma(105), luma(60)]),
  guide: linearGradient(["rgba(255,255,255,0.6)", "rgba(230,199,194,0.45)", "rgba(191,161,156,0.6)"]),
  cavity: radialGradient([["#fff9db", 0], ["rgba(255,209,102,0.8)", 0.65], ["rgba(247,127,0,0.4)", 1]]),
  arc: radialGradient([["#ffffff", 0], ["#ffe066", 0.45], ["#f77f00", 1]]),
};

// ---------- helper ----------
const frac = (x) => Math.abs(x) % 1;   // calc.rem(calc.abs(x), 1.0)

// Curva morbida per i punti P (al posto di hobby), da aggiungere a un path già posizionato su P[0].
function smooth(b, P, closed = false) {
  const Q = closed ? P.concat([P[0]]) : P, n = Q.length;
  const at = (i) => closed ? Q[((i % (n - 1)) + (n - 1)) % (n - 1)] : Q[Math.max(0, Math.min(n - 1, i))];
  for (let i = 0; i < n - 1; i++) {
    const p0 = at(i - 1), p1 = Q[i], p2 = Q[i + 1], p3 = at(i + 2);
    b.curveTo(p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6,
              p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6, p2[0], p2[1]);
  }
  return b;
}
const hobby = (P, opts, closed = false) => smooth(path(opts).moveTo(P[0][0], P[0][1]), P, closed);

// Arco ellittico dentro un path: si usa la trasformazione corrente.
function earc(b, cx, cy, rx, ry, a0, a1) {
  push(); translate(cx, cy); scale(rx, ry); b.arc(0, 0, 1, a0, a1); pop();
}

// Freccia "stealth" con punta piena.
function arrow(x1, y1, x2, y2) {
  const L = Math.hypot(x2 - x1, y2 - y1), ux = (x2 - x1) / L, uy = (y2 - y1) / L, h = 0.16, w = 0.06;
  line(x1, y1, x2 - ux * h * 0.7, y2 - uy * h * 0.7, { stroke: luma(20), width: 0.7 });
  polygon([[x2, y2], [x2 - ux * h - uy * w, y2 - uy * h + ux * w],
           [x2 - ux * h * 0.7, y2 - uy * h * 0.7], [x2 - ux * h + uy * w, y2 - uy * h - ux * w]],
          { fill: "black", stroke: null });
}

function granule(gx, gy, r, shade) {
  circle(gx, gy, r, { fill: luma(shade), stroke: luma(105), width: 0.2 });
}

// ---------- tubo di flusso inclinato ----------
function fluxTube(cx, cy, ang, lenTotal, lenTip, radius, arrowUp) {
  push(); translate(cx, cy); rotate(ang);
  const rTip = radius * 1.03, rIn = radius * 0.76;

  const rim = path({ fill: "#8f533a", stroke: luma(40), width: 0.75 });
  earc(rim, 0, lenTotal, radius, radius * 0.30, 0, 180);
  rim.lineTo(-rIn, lenTotal);
  earc(rim, 0, lenTotal, rIn, radius * 0.22, 180, 0);
  rim.lineTo(radius, lenTotal).close();

  const inner = path({ fill: G.flux, stroke: null });
  inner.moveTo(-rIn, -0.03).lineTo(rIn, -0.03).lineTo(rIn, lenTotal);
  earc(inner, 0, lenTotal, rIn, radius * 0.22, 0, 180);
  inner.lineTo(-rIn, -0.03).close();

  for (let i = 0; i < 120; i++) {
    const u = frac(Math.sin(i * 12.9898 + cx * 3.1) * 43758.5453);
    const v = frac(Math.sin(i * 78.233 + cy * 5.7) * 24634.6345);
    granule(-(rIn - 0.025) + u * 2 * (rIn - 0.025), -0.01 + v * (lenTotal - 0.01),
            0.018 + ((i * 7) % 4) * 0.006, 145 + ((i * 23) % 85));
  }

  const cu = { fill: G.pipeCu, stroke: luma(40), width: 0.75 };
  rect(-radius, lenTip, radius - rIn, lenTotal - lenTip, cu);
  rect(rIn, lenTip, radius - rIn, lenTotal - lenTip, cu);
  const tip = { fill: G.pipeTip, stroke: luma(35), width: 0.75 };
  rect(-rTip, 0, rTip - rIn, lenTip, tip);
  rect(rIn, 0, rTip - rIn, lenTip, tip);

  line(-radius * 1.04, lenTip, -rIn, lenTip, { stroke: luma(30), width: 1.1 });
  line(rIn, lenTip, radius * 1.04, lenTip, { stroke: luma(30), width: 1.1 });

  const s = arrowUp ? 1 : -1, y0 = lenTip * 0.5;
  polygon([[-0.055, y0 - s * 0.24], [0.055, y0 - s * 0.24], [0.055, y0 + s * 0.06], [0.13, y0 + s * 0.06],
           [0, y0 + s * 0.28], [-0.13, y0 + s * 0.06], [-0.055, y0 + s * 0.06]],
          { fill: "white", stroke: luma(30), width: 0.55 });
  pop();
}

// ---------- 1. metallo base e metallo saldato ----------
polygon([[4.95, 0.45], [8.95, 0.45], [9.03, 0.75], [8.88, 1.05], [9.02, 1.38], [8.93, 1.72], [5.05, 1.72]],
        { fill: G.base, stroke: luma(40), width: 0.85 });
polygon([[1.05, 0.45], [5.00, 0.45], [5.00, 0.72], [4.62, 0.90], [4.22, 1.30], [3.92, 1.72], [3.75, 1.80],
         [1.05, 1.80], [0.97, 1.48], [1.12, 1.15], [0.98, 0.80]],
        { fill: G.weld, stroke: luma(35), width: 0.85 });
for (const x of [1.6, 2.2, 2.8, 3.4])
  hobby([[x, 1.78], [x + 0.25, 1.25], [x + 0.65, 0.75]], { stroke: luma(145, 0.55), width: 0.4 });

// ---------- 2. bagno di fusione ----------
function pool(pts, opts) {
  const b = path(opts).moveTo(pts[pts.length - 1][0], pts[pts.length - 1][1]).lineTo(pts[0][0], pts[0][1]);
  smooth(b, pts); b.close();
}
pool([[6.30, 1.72], [5.92, 1.18], [5.48, 0.76], [5.05, 0.65], [4.62, 0.74], [4.15, 1.18], [3.72, 1.72]],
     { fill: luma(135, 0.65), stroke: luma(80), width: 0.4, dash: "densely-dashed" });
pool([[6.15, 1.72], [5.82, 1.28], [5.42, 0.86], [5.05, 0.73], [4.65, 0.84], [4.22, 1.25], [3.88, 1.72]],
     { fill: G.poolOuter, stroke: "#4a070a", width: 0.85 });
pool([[5.84, 1.72], [5.60, 1.38], [5.32, 1.06], [5.05, 0.96], [4.80, 1.04], [4.48, 1.36], [4.22, 1.72]],
     { fill: G.poolInner, stroke: "#ff9e00", width: 0.5 });

// ---------- 3. flusso fuso ----------
hobby([[3.82, 1.82], [4.15, 1.94], [4.70, 1.97], [5.40, 1.94], [5.85, 1.83], [6.05, 1.72]],
      { fill: G.moltenFlux, stroke: "#6e1423", width: 0.6 }).lineTo(3.88, 1.72).lineTo(3.82, 1.82).close();

// ---------- 4. scoria solidificata ----------
polygon([[1.05, 1.80], [3.80, 1.80], [4.06, 1.93], [3.82, 2.00], [1.05, 2.00]],
        { fill: G.slag, stroke: "#24093d", width: 0.8 });
line(1.12, 1.96, 3.78, 1.96, { stroke: "rgba(168, 117, 217, 0.7)", width: 0.7 });

// ---------- 5. cumulo di flusso granulare ----------
const heap = path({ fill: G.flux, stroke: luma(80), width: 0.75 }).moveTo(2.05, 2.00);
smooth(heap, [[2.05, 2.00], [2.22, 2.10], [2.27, 2.28]]);
heap.lineTo(2.75, 2.40);
smooth(heap, [[2.75, 2.40], [2.82, 2.22], [3.30, 2.26], [4.25, 2.48], [5.00, 2.56], [5.75, 2.48], [6.75, 2.24], [7.14, 2.15], [7.18, 2.28]]);
heap.lineTo(7.66, 2.16);
smooth(heap, [[7.66, 2.16], [7.72, 1.95], [7.92, 1.72]]);
for (const p of [[6.05, 1.72], [5.85, 1.83], [5.40, 1.94], [4.70, 1.97], [4.15, 1.94], [3.82, 2.00], [2.05, 2.00]]) heap.lineTo(p[0], p[1]);
heap.close();

for (let i = 0; i < 400; i++) {
  const u = frac(Math.sin(i * 12.9898 + 0.5) * 43758.5453), v = frac(Math.sin(i * 78.233 + 1.7) * 24634.6345);
  const gx = 2.15 + u * 5.65, dx = (gx - 5.0) / 2.85, yTop = 2.52 - 0.58 * dx * dx;
  const yBot = gx < 3.85 ? 2.03 : gx < 5.95 ? 1.97 : 1.76;
  if (yTop > yBot + 0.05) {
    const gy = yBot + 0.025 + v * (yTop - yBot - 0.06);
    if (Math.hypot(gx - 5.0, gy - 1.75) > 0.46) granule(gx, gy, 0.018 + ((i * 7) % 4) * 0.006, 145 + ((i * 23) % 85));
  }
}
for (const [cx, cy, ang] of [[2.51, 2.26, 14], [7.42, 2.14, -14]]) {
  push(); translate(cx, cy); rotate(ang);
  for (let i = 0; i < 28; i++) {
    const u = frac(Math.sin(i * 19.31 + cx) * 19283.41), v = frac(Math.sin(i * 41.77 + cy) * 31827.19);
    granule(-0.20 + u * 0.40, -0.14 + v * 0.20, 0.018 + ((i * 5) % 4) * 0.005, 145 + ((i * 19) % 85));
  }
  pop();
}

// ---------- 6. cavità e arco elettrico ----------
hobby([[5.46, 1.72], [5.38, 2.04], [5.00, 2.18], [4.62, 2.04], [4.54, 1.72]],
      { fill: G.cavity, stroke: "rgba(255, 159, 28, 0.6)", width: 0.5 }).close();
hobby([[4.94, 2.00], [4.74, 1.62], [4.80, 1.32], [5.00, 1.24], [5.20, 1.32], [5.26, 1.62], [5.06, 2.00]],
      { fill: G.arc, stroke: "#e85d04", width: 0.55 }, true).close();
hobby([[4.97, 1.95], [4.86, 1.62], [4.90, 1.40], [5.00, 1.36], [5.10, 1.40], [5.14, 1.62], [5.03, 1.95]],
      { fill: "#fffbe6", stroke: null }, true).close();
ellipse(5.0, 1.92, 0.042, 0.058, { fill: "#ffd166", stroke: "#e85d04", width: 0.4 });

// ---------- 7. tubi di flusso ----------
fluxTube(2.51, 2.30, 14, 2.37, 0.75, 0.25, true);
fluxTube(7.42, 2.18, -14, 2.46, 0.82, 0.25, false);

// ---------- 8. elettrodo, guida, tubo di contatto ----------
rect(4.94, 1.98, 0.12, 1.47, { fill: G.wire, stroke: "#4a250d", width: 0.7 });
rect(4.76, 2.66, 0.48, 0.72, { fill: G.guide, stroke: luma(90), width: 0.65 });
line(4.83, 2.72, 4.83, 3.32, { stroke: "rgba(255, 255, 255, 0.65)", width: 0.6 });
line(5.18, 2.72, 5.18, 3.32, { stroke: luma(120, 0.5), width: 0.5 });
polygon([[4.72, 3.38], [4.72, 4.92], [5.28, 4.92], [5.28, 3.30], [5.00, 3.38]],
        { fill: G.contact, stroke: "#4a2508", width: 0.8 });
ellipse(5.0, 4.92, 0.28, 0.09, { fill: "#9c5a14", stroke: "#4a2508", width: 0.8 });
ellipse(5.0, 4.92, 0.12, 0.04, { fill: "#3b1f05", stroke: null });

// ---------- 9. etichette e frecce ----------
const T = { size: 7.5 };
const labels = [
  ["flusso di \\ recupero", 0.75, 4.85, [1.22, 4.55, 1.92, 4.10]],
  ["scoria \\ solidifica", 1.10, 3.35, [1.32, 3.00, 1.82, 2.02]],
  ["metallo \\ saldato", 0.95, 2.40, [1.22, 2.12, 1.80, 1.32]],
  ["elettrodo \\ consumabile", 3.55, 3.90, [4.02, 3.55, 4.92, 2.48]],
  ["flusso \\ fuso", 3.30, 2.88, [3.55, 2.60, 4.22, 1.88]],
  ["arco", 4.30, 2.32, [4.42, 2.18, 4.84, 1.62]],
  ["tubo di \\ contatto", 6.30, 4.30, [5.78, 4.30, 5.30, 4.30]],
  ["bagno di \\ fusione", 6.35, 3.35, [5.98, 3.05, 5.42, 1.45]],
  ["flusso", 6.70, 2.65, [6.70, 2.48, 6.70, 2.18]],
  ["flusso di \\ alimentazione", 9.00, 4.85, [8.75, 4.50, 8.18, 4.10]],
  ["metallo \\ base", 8.95, 2.45, [8.70, 2.15, 8.22, 1.32]],
];
for (const [t, x, y, a] of labels) { label(t, x, y, T); arrow(...a); }
```),
)
