// Figura procedurale con molte primitive: albero frattale con ramificazione casuale (seed fisso).
#import "../lib.typ": jsdraw
#set page(width: auto, height: auto, margin: 8mm)

#jsdraw(unit: 1cm, seed: 2026, debug: true, ```js
let n = 0;
function branch(len, depth) {
  if (depth === 0) {
    circle(0, 0, 0.06, { fill: `hsl(${100 + random(-30, 30)}, 60%, 45%)`, stroke: null, opacity: 0.8 });
    n++;
    return;
  }
  const w = 0.3 + depth * 0.45;
  line(0, 0, 0, len, { stroke: `hsl(25, 45%, ${20 + (11 - depth) * 4}%)`, width: w, cap: "round" });
  n++;
  push();
  translate(0, len);
  for (const side of [-1, 1]) {
    push();
    rotate(side * random(15, 35));
    branch(len * random(0.68, 0.8), depth - 1);
    pop();
  }
  pop();
}
branch(3, 11);
label("albero frattale: " + n + " primitive", 0, -0.4, { anchor: "north" });
```)
