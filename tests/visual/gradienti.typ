// Gradients: both backends must give the same image (tests/compare_backends.py).
#import "../../lib.typ": jsdraw
#set page(width: 20cm, height: auto, margin: 6mm)

= Gradienti lineari: angoli e rapporti d'aspetto
#jsdraw(unit: 1cm, ```js
const g = (a) => linearGradient(["#d62728", "#ffdd57", "#1f77b4"], { angle: a });
[0, 30, 45, 90, 135, 200, -60, 300].forEach((a, i) => {
  rect((i % 4) * 4.5, -Math.floor(i / 4) * 2.2, 4, 1.4, { fill: g(a), stroke: null });   // wide
  rect(18.5 + (i % 4) * 0.0, 0, 0.1, 0.1, { stroke: null });                            // (no-op filler)
  label("" + a + "°", (i % 4) * 4.5 + 2, -Math.floor(i / 4) * 2.2 + 0.7, { size: 9 });
});
[0, 45, 120, -30].forEach((a, i) => rect(i * 2.2, -6.5, 1.2, 2.6, { fill: g(a) }));         // tall
```)

= Radiali, stop espliciti, trasparenza, bordi
#jsdraw(unit: 1cm, ```js
circle(1, 0, 1, { fill: radialGradient(["white", "navy"]) });
circle(3.5, 0, 1, { fill: radialGradient(["#fff3b0", "#ff7b00", "#ef233c"], { center: [0.35, 0.7], radius: 0.7 }) });
ellipse(7, 0, 1.6, 0.8, { fill: radialGradient([["yellow", 0], ["orange", 0.3], ["#6e0d12", 1]]) });
rect(9.5, -1, 3, 2, { fill: radialGradient(["#ffffff", "#ffffff00"], { center: [0.2, 0.2], radius: 1 }), stroke: "gray" });
rect(13, -1, 3, 2, { fill: linearGradient([["#2ca02c", 0], ["#2ca02c", 0.4], ["#9467bd", 0.6], ["#9467bd", 1]], { angle: 20 }) });
rect(16.5, -1, 2.5, 2, { fill: linearGradient(["red", "blue"], { angle: 90 }), opacity: 0.4 });
circle(1, -3, 0.9, { fill: null, stroke: linearGradient(["orange", "purple"], { angle: 45 }), width: 6 });
polygon([[3, -4], [5, -4], [4, -2]], { fill: linearGradient(["#17becf", "#e377c2"], { angle: -45 }) });
arc(7, -4, 1.6, 20, 160, { mode: "pie", fill: radialGradient(["#fffbe6", "#e85d04"], { center: [0.5, 0] }) });
const p = path({ fill: linearGradient(["#8c564b", "#f0bfa6", "#8c564b"]), stroke: "black" });
p.moveTo(9.5, -4).curveTo(10, -1.5, 12, -1.5, 12.5, -4).quadTo(11, -3.2, 9.5, -4).close();
group(() => {               // rotated shapes: the gradient stays in world orientation (as in CeTZ)
  translate(15, -3); rotate(30);
  rect(-1.5, -0.4, 3, 0.8, { fill: linearGradient(["#7c4732", "#f0bfa6", "#693926"]) });
  scale(1, 0.5); circle(0, 2.2, 0.8, { fill: radialGradient(["white", "teal"], { center: [0.3, 0.7] }) });
});
```)
