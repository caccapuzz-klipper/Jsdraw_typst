// drawVector and opacity: translucent arrows must have a uniform transparency (no darker overlap
// between shaft and head); helpers pass their opacity to their labels.
#import "../../lib.typ": jsdraw
#set page(width: 18cm, height: auto, margin: 1cm)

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
