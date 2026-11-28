// Raggiera: cerchio unitario con raggi e angoli notevoli etichettati in matematica Typst.
#import "../lib.typ": jsdraw
#set page(width: auto, height: auto, margin: 8mm)
#set text(font: "New Computer Modern", size: 11pt)

#jsdraw(unit: 2.6cm, ```js
const R = 1;
// asse e cerchio
style({ width: 0.6, stroke: "#555" });
line(-1.06, 0, 1.06, 0);
line(0, -1.06, 0, 1.06);
circle(0, 0, R, { width: 1, stroke: "black" });

const angles = [
  [30, "pi/6"], [45, "pi/4"], [60, "pi/3"], [90, "pi/2"],
  [120, "(2pi)/3"], [135, "(3pi)/4"], [150, "(5pi)/6"], [180, "pi"],
  [210, "(7pi)/6"], [225, "(5pi)/4"], [240, "(4pi)/3"], [270, "(3pi)/2"],
  [300, "(5pi)/3"], [315, "(7pi)/4"], [330, "(11pi)/6"], [0, "0"],
];
for (const [a, tex] of angles) {
  const x = Math.cos(rad(a)), y = Math.sin(rad(a));
  line(0, 0, x, y, { stroke: "#1f77b4", width: 0.7 });
  circle(x, y, 0.025, { fill: "#1f77b4", stroke: null });
  label("$" + tex + "$", 1.2 * x, 1.2 * y, { size: 9 });
}
// angolo theta evidenziato
arc(0, 0, 0.28, 0, 60, { mode: "pie", fill: "#ff7f0e44", stroke: "#ff7f0e" });
label("$theta$", 0.36 * Math.cos(rad(30)), 0.36 * Math.sin(rad(30)));
circle(Math.cos(rad(60)), Math.sin(rad(60)), 0.035, { fill: "#ff7f0e", stroke: null });
label("$P = (cos theta, sin theta)$", 0.47, 0.8, { anchor: "east", size: 9, color: "#c05800" });
```)
