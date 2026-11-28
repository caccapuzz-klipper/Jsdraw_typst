// Stress test for backend equivalence: every primitive, style and anchor.
// Compiled by tests/compare_backends.py with --input jsdraw-render=cetz and =svg.
#import "../../lib.typ": jsdraw
#set page(width: 20cm, height: auto, margin: 6mm)

= Stili e tratteggi
#jsdraw(unit: 1cm, ```js
const dashes = ["solid", "dotted", "densely-dotted", "loosely-dotted", "dashed", "densely-dashed",
  "loosely-dashed", "dash-dotted", "densely-dash-dotted", "loosely-dash-dotted"];
dashes.forEach((d, i) => line(0, -i * 0.4, 7, -i * 0.4, { dash: d, width: 0.4 + i * 0.25 }));
line(8, 0, 12, 0, { dash: [6, 2, 1, 2], width: 2, stroke: "#c0392b" });
["butt", "round", "square"].forEach((c, i) => line(8.5, -1 - i * 0.6, 11.5, -1 - i * 0.6, { width: 8, cap: c, stroke: "#2c3e5088" }));
["miter", "round", "bevel"].forEach((j, i) =>
  polyline([[13 + i * 2, -3], [13.8 + i * 2, -0.5], [14.6 + i * 2, -3]], { width: 6, join: j, stroke: "steelblue" }));
rect(8, -3.8, 4, 0.5, { fill: "orange", stroke: "black", opacity: 0.5 });
rect(8, -3.6, 4, 0.5, { fill: "purple", strokeOpacity: 0.2, fillOpacity: 0.6, width: 2 });
// dashed closed shapes: the dash pattern depends on where each backend starts the outline
style({ dash: "dashed", width: 1.2 });
rect(0, -5.5, 2, 1);
circle(3.5, -5, 0.6);
ellipse(5.8, -5, 1.2, 0.5);
arc(8.5, -5.5, 1, 20, 160, { mode: "pie" });
arc(11, -5.5, 1, 200, 520 - 180, { mode: "chord" });
arc(13.5, -5, 0.8, 0, 300);
```)

= Primitive e trasformazioni
#jsdraw(unit: 8mm, ```js
circle(0, 0, 1, { fill: "#88ccee" });
ellipse(3, 0, 1.5, 0.6, { fill: "#ddcc77", stroke: "#999933", width: 2 });
arc(6.5, 0, 1, 0, 360, { stroke: "red" });                 // full circle as an arc
arc(9, 0, 1, 90, -120, { mode: "pie", fill: "#cc6677" });  // negative delta (clockwise)
arc(11.5, 0, 1, 200, 340, { mode: "chord", fill: "#44aa99" });
bezier(13, -1, 14, 2, 15, -1, { width: 1.5 });
bezier(15.5, 0, 16, 2, 17, -2, 17.5, 0, { stroke: "#117733", width: 2 });
polygon([[0, -3], [1, -2], [2, -3.5], [1.2, -2.8]], { fill: "#aa4499", fillRule: "evenodd" });
const p = path({ fill: "#332288", fillRule: "evenodd", stroke: "black" });
p.moveTo(3, -4).lineTo(6, -4).quadTo(7, -3, 6, -2).lineTo(3, -2).close();
p.arc(4.5, -3, 0.5, 0, 360).close();
group(() => {
  translate(9, -3); rotate(25); scale(1.4, 0.7);
  rect(-1, -1, 2, 2, { stroke: "#882255", width: 1.5 });
  circle(0, 0, 0.8, { fill: "#ddcc7788" });
  arc(0, 0, 1.2, 0, 135, { mode: "pie", stroke: "teal" });
  bezier(-1, 0, 0, 1.5, 1, 0, { stroke: "navy" });
});
group(() => {
  translate(13.5, -3); rotate(-40);           // similarity: arcs and circles stay native
  arc(0, 0, 1, 0, 200, { mode: "chord", fill: "#999933" });
  circle(1.8, 0, 0.4, { stroke: "maroon", width: 3 });
  scale(-1, 1); arc(0, 0, 1.6, 10, 80, { width: 2 });   // reflection → path
});
line(17.5, -5, 17.5, 1, { width: 0.5 });
```)

= Etichette: ancore, angoli, dimensioni
#jsdraw(unit: 1cm, ```js
const A = ["center", "north", "south", "east", "west", "north-east", "north-west", "south-east", "south-west", "base", "mid"];
A.forEach((a, i) => {
  const x = (i % 6) * 3, y = -Math.floor(i / 6) * 1.6;
  circle(x, y, 0.04, { fill: "red", stroke: null });
  label("$x_" + i + "^2$ " + a, x, y, { anchor: a, size: 9 });
});
label("ruotata 30°", 2, -3.4, { angle: 30, anchor: "west" });
label("*grande*", 8, -3.4, { size: 20, color: "#c0392b" });
label("$integral_0^infinity e^(-x^2) dif x = sqrt(pi)/2$", 14, -3.4, { anchor: "center" });
label("fuori dal riquadro", -1, 1.5, { anchor: "south-east" });   // grows the canvas
rect(0, -4, 16, 4.3, { stroke: "#bbb", width: 0.5 });
```)

= Solo etichette e figura degenere
#jsdraw("label('solo testo $alpha + beta$', 0, 0)")
#h(1cm)
#jsdraw("line(0, 0, 0, 2, { width: 3 }); label('$h$', 0, 1, { anchor: 'west' })")
#h(1cm)
#jsdraw(unit: 1.5em, "circle(0, 0, 1, { fill: 'gold' }); label('em', 0, 0)")
