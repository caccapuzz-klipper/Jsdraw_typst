// Grafico di funzione con assi, tacche ed etichette.
#import "../lib.typ": jsdraw
#set page(width: auto, height: auto, margin: 8mm)
#set text(font: "New Computer Modern", size: 11pt)

#jsdraw(unit: 1cm, ```js
const X0 = -0.5, X1 = 10.5, Y0 = -1.4, Y1 = 1.6;
const sx = 1.2, sy = 2.2;               // scala dei dati -> unità della figura
const P = (x, y) => [x * sx, y * sy];

// griglia
style({ stroke: "#e5e5e5", width: 0.4 });
for (let x = 0; x <= 10; x++) line(...P(x, Y0), ...P(x, Y1 - 0.2));
for (let y = -1; y <= 1; y += 0.5) line(...P(X0, y), ...P(X1 - 0.3, y));

// assi con freccia
style({ stroke: "black", width: 0.8 });
line(...P(X0, 0), ...P(X1, 0));
line(...P(0, Y0), ...P(0, Y1));
polygon([P(X1, 0), [X1 * sx - 0.25, 0.1], [X1 * sx - 0.25, -0.1]], { fill: "black" });
polygon([P(0, Y1), [0.1, Y1 * sy - 0.25], [-0.1, Y1 * sy - 0.25]], { fill: "black" });
label("$x$", X1 * sx, -0.15, { anchor: "north-east" });
label("$y$", 0.18, Y1 * sy, { anchor: "north-west" });

// tacche
for (let x = 2; x <= 10; x += 2) {
  line(...P(x, 0), x * sx, -0.08);
  label("$" + x + "$", x * sx, -0.12, { anchor: "north", size: 9 });
}
for (const y of [-1, 1]) {
  line(...P(0, y), -0.08, y * sy);
  label("$" + y + "$", -0.12, y * sy, { anchor: "east", size: 9 });
}

// f(x) = e^(-x/5) sin(2x) e il suo inviluppo
const f = (x) => Math.exp(-x / 5) * Math.sin(2 * x);
polyline(linspace(0, 10, 300).map((x) => P(x, f(x))), { stroke: "#d62728", width: 1.4, join: "round" });
for (const s of [1, -1])
  polyline(linspace(0, 10, 60).map((x) => P(x, s * Math.exp(-x / 5))), { stroke: "#1f77b4", dash: "dashed", width: 0.8 });

label("$f(x) = e^(-x slash 5) sin 2x$", ...P(5.5, 1.25), { anchor: "west", color: "#d62728" });
label("$plus.minus e^(-x slash 5)$", ...P(7.6, Math.exp(-7.6 / 5) + 0.1), { anchor: "south-west", size: 9, color: "#1f77b4" });
```)
