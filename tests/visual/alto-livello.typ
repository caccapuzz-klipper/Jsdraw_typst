// High-level API of js/shim.js: geometry/anchors, arrow, arcArrow, axes, plot, parametric,
// dimension, box and relative placement. Also checked for CeTZ/SVG equivalence by the backends group.
#import "../../lib.typ": jsdraw
#set page(width: 18cm, height: auto, margin: 1cm)

= Piano inclinato (arcArrow, polar, perp, dimension)

#jsdraw(unit: 1.4cm, ```js
const A = [0, 0], B = [6, 0], C = [6, 3];
polygon([A, B, C], { fill: "#f2efe6", stroke: "#555" });
const ang = deg(Math.atan2(3, 6));
arcArrow(0, 0, 1.3, 0, ang, { headSize: 0.14, stroke: "#d62728" });
label("$alpha$", polar(1.55, ang / 2), { color: "#d62728" });

// block on the slope: centre at 3.2 units along the slope, 0.4 above it
const c = vadd(polar(3.2, ang), polar(0.4, ang + 90));
group(() => { rotate(ang, c[0], c[1]); rect(c[0] - 0.6, c[1] - 0.4, 1.2, 0.8, { fill: "#e8f1f8", stroke: "#1f4e79" }); });
circle(c, 0.04, { fill: "black", stroke: null });

const g = arrow(c, vadd(c, [0, -1.6]), { stroke: "#1f77b4", width: 1.4 });
label("$m g$", g.south, { anchor: "below", dy: -0.05 });
const nEnd = vadd(c, polar(1.4, ang + 90));
arrow(c, nEnd, { stroke: "#2ca02c", width: 1.4 });
label("$N$", nEnd, { anchor: "above-left", dx: -0.05 });
const fEnd = vadd(c, polar(-1.3, ang));
arrow(c, fEnd, { stroke: "#9467bd", width: 1.4 });
label("$F_a$", perp(c, fEnd, -0.2, 0.8), { anchor: "below" });

dimension(A, B, "$L$", { offset: -0.45 });
dimension(B, C, "$h$", { offset: -0.45 });
```)

= Assi, grafici, curve parametriche

#jsdraw(unit: 1cm, ```js
axes(-1, 7, -2.5, 2.5, { xStep: 1, yStep: 1, tickLabels: true, grid: true, xLabel: "$x$", yLabel: "$y$" });
plot((x) => 2 * Math.sin(x) * Math.exp(-0.25 * x), -1, 7, { samples: 300, stroke: "#1f77b4", width: 1.4 });
plot((x) => Math.tan(x) / 2, -1, 7, { samples: 600, yMinClip: -2.3, yMaxClip: 2.3, stroke: "#d62728", dash: "dashed" });
plot((x) => (x < 3 ? null : 0.5 * Math.sqrt(x - 3) - 2), -1, 7, { stroke: "#ff7f0e" });
parametric((t) => [5.5 + 0.8 * Math.cos(t), 1.3 + 0.7 * Math.sin(2 * t)], 0, 2 * Math.PI,
  { closed: true, fill: "#2ca02c33", stroke: "#2ca02c" });
```)

#jsdraw(unit: 1cm, ```js
// axes away from the origin (crossing at the nearest end), automatic ticks, no grid
axes(2, 8, 1, 4, { tickLabels: true, xLabel: "$t$ (s)", yLabel: "$v$" });
plot((t) => 1 + 3 / (1 + Math.exp(-(t - 5))), 2, 7.6, { stroke: "#1f77b4" });
```)

= Schema a blocchi (box, place*, ancore, group)

#jsdraw(unit: 1cm, ```js
style({ width: 0.8 });
const s = box("Sensore", 0, 0, { fill: "#e8f1f8" });
const f = box("Filtro", placeRightOf(s, { gap: 1.5 }), { fill: "#e8f1f8" });
const m = box("*ESP32*", placeRightOf(f, 2.4, 1.4, { gap: 1.5 }), { w: 2.4, h: 1.4, fill: "#fdeedc" });
const d = box("Display", placeBelow(m, 2.4, 0.8, { gap: 1 }), { w: 2.4, h: 0.8 });
const p = box("Alimentazione", placeBelow(s, 4.4, 0.8, { gap: 1, align: "start" }), { w: 4.4, h: 0.8, dash: "dashed" });
arrow(s.east, f.west);
arrow(f.east, m.west);
arrow(m.south, d.north, { head: "both" });
arrow(p.east, [d.x0, p.cy], { stroke: "#888" });
label("$v(t)$", mid(s.east, f.west), { anchor: "above", dy: 0.05, size: 9 });
label("$v_f (t)$", mid(f.east, m.west), { anchor: "above", dy: 0.05, size: 9 });

// group(): bounding box of a whole sub-figure, used to frame it
const all = group(() => { translate(0.4, -5); circle(0, 0, 0.3); circle(1, 0.2, 0.2); line(0, 0, 1, 0.2); });
rect(all.x - 0.1, all.y - 0.1, all.w + 0.2, all.h + 0.2, { dash: "dotted", stroke: "#888" });
const frame = group(() => { translate(3, -5.2); const g = group(() => { circle(0.5, 0.2, 0.3); }); rect(g.sw, g.w, g.h, { stroke: "red" }); });
label("group", frame.east, { anchor: "west", dx: 0.15, size: 8 });

// arrow variants and a path's geometry
arrow(8, -3, 10, -3, { head: "start" });
arrow(8, -3.5, 10, -3.5, { head: "both", headSize: 0.25, headAngle: 20, width: 2 });
arrow(8, -4, 10, -4, { head: "none", dash: "dashed" });
arcArrow(11.5, -3.5, 0.5, 90, -180, { head: "both", stroke: "#1f77b4" });
const pa = path({ fill: "#eee" }).moveTo(13, -4).lineTo(14.5, -4).arc(14.5, -3.5, 0.5, -90, 90).lineTo(13, -3).close();
label("path", pa.north, { anchor: "above", dy: 0.05, size: 8 });
```)

= Vettori e opacità (drawVector, opacity)

#jsdraw(unit: 1cm, ```js
// translucent vectors: shaft and head must have the same, uniform transparency (no darker overlap)
const pO = [0, 0];
for (let k = 0; k < 6; k++) {
  const pZ = polar(2.2, 15 + 30 * k);
  drawVector(pO, pZ, { width: 1.5, headLen: 0.25, headW: 0.08, opacity: 0.4, stroke: "#1f4e79" });
}
drawVector([-0.5, -0.8], [2.8, -0.8], { width: 6, stroke: "#d62728", opacity: 0.35 });
drawVector([-0.5, -1.4], [2.8, -1.4], { width: 6, stroke: "#d62728" });
arrow([3.6, 0], [6, 1.5], { stroke: "#2ca02c80", width: 4, head: "both" });
arcArrow(4.8, -0.6, 0.6, 200, -60, { width: 3, opacity: 0.4, headLen: 0.3, headW: 0.15 });
box("$F$", 6.8, -1.4, { w: 1.2, h: 1, fill: "#fdeedc", opacity: 0.5 });
dimension([3.6, -1.6], [6, -1.6], "$d$", { opacity: 0.4 });
label("testo al 40%", [6.8, 0.6], { anchor: "west", opacity: 0.4 });
```)
