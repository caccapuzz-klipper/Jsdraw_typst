#import "../../lib.typ": jsdraw, jsdraw-eval
#set page(width: 18cm, height: auto, margin: 1cm)

= Tutte le primitive (CeTZ)

#jsdraw(debug: true, ```js
style({ width: 0.8 });
line(0, 0, 2, 0, { stroke: "red", dash: "dashed" });
polyline([[0, 0.5], [0.5, 1], [1, 0.5], [1.5, 1]], { stroke: "#1f77b4", width: 1.5, join: "round" });
polygon([[2.5, 0], [3.5, 0], [3, 1]], { fill: "rgb(255, 200, 0)", stroke: "black" });
rect(4, 0, 1.5, 1, { fill: "hsl(200, 70%, 60%)", opacity: 0.6 });
circle(7, 0.5, 0.5, { fill: "lightgreen" });
ellipse(9, 0.5, 1, 0.4, { stroke: "purple", dash: [4, 2] });
arc(11.5, 0, 1, 0, 120, { stroke: "orange", width: 2 });
arc(13.5, 0, 1, 30, 150, { mode: "pie", fill: "#ff000055" });
arc(15.5, 0, 1, -30, 210, { mode: "chord", fill: "gold" });
bezier(0, -2, 1, 0, 2, -2, { stroke: "navy" });               // quadratic
bezier(3, -2, 3.5, 0, 4.5, -4, 5, -2, { stroke: "crimson" });  // cubic
const p = path({ fill: "teal", fillRule: "evenodd", stroke: "black" });
p.moveTo(6, -3).lineTo(9, -3).lineTo(9, -1).lineTo(6, -1).close();
p.moveTo(7, -2.5).lineTo(8, -2.5).curveTo(8.5, -2, 8.5, -1.5, 7.5, -1.5).close();
push(); translate(12, -2); rotate(30);
  rect(-1, -0.5, 2, 1, { stroke: "blue" });
  scale(1.5, 0.6); circle(0, 0, 0.6, { stroke: "green" });
pop();
group(() => { translate(15, -2); rotate(45); arc(0, 0, 0.8, 0, 270, { mode: "pie", fill: "pink" }); });
label("$theta_1$", 1, 0, { anchor: "above" });
label("*bold* and $integral_0^1 f$", 9, 1.2, { anchor: "south", size: 9, color: "gray" });
label("rotated", 12, -2, { angle: 30 });
console.log("primitives drawn, random = " + Math.random().toFixed(4));
```)

== Data e seed
#let f = jsdraw-eval("const v = input.values; v.forEach((y, i) => circle(i, y, 0.1)); label(input.title, 0, 0)", data: (values: (1, 2.5, 3), title: "hello", w: 2cm, a: 90deg, c: red))
Count: #f.count, bbox: #repr(f.bbox)
#let r1 = jsdraw-eval("circle(Math.random(), 0, 1)", seed: 7)
#let r2 = jsdraw-eval("circle(Math.random(), 0, 1)", seed: 7)
#let r3 = jsdraw-eval("circle(Math.random(), 0, 1)", seed: 8)
seed 7 = seed 7: #(r1 == r2), seed 7 ≠ seed 8: #(r1 != r3)

== Show rule
#import "../../lib.typ": jsdraw-show
#show: jsdraw-show.with(unit: 5mm)
```jsdraw
for (let i = 0; i < 12; i++) {
  push(); rotate(i * 30); line(0, 0, 3, 0, { stroke: `hsl(${i * 30}, 80%, 45%)`, width: 1.5 }); pop();
}
label("$omega$", 0, 0, { anchor: "center" })
```
