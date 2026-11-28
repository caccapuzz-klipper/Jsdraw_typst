// Figura guidata da dati Typst (`data` -> `input` in JS): istogramma con etichette.
#import "../lib.typ": jsdraw
#set page(width: auto, height: auto, margin: 8mm)
#set text(font: "New Computer Modern", size: 11pt)

#let misure = (
  titolo: "Temperature medie",
  unita: "°C",
  valori: (
    (nome: "Gen", v: 3.1), (nome: "Feb", v: 4.6), (nome: "Mar", v: 8.9),
    (nome: "Apr", v: 12.8), (nome: "Mag", v: 17.4), (nome: "Giu", v: 21.9),
    (nome: "Lug", v: 24.6), (nome: "Ago", v: 24.0), (nome: "Set", v: 19.6),
  ),
  colore: rgb("#2a9d8f"),
  max: 30,
)

#jsdraw(unit: 1cm, data: misure, ```js
const { valori, max, colore, unita, titolo } = input;
const W = 0.8, GAP = 0.35, H = 5;
const y = (v) => (v / max) * H;

// asse e linee guida
for (let v = 0; v <= max; v += 10) {
  line(-0.2, y(v), valori.length * (W + GAP), y(v), { stroke: "#ccc", width: 0.5, dash: v ? "dotted" : null });
  label("$" + v + "$", -0.3, y(v), { anchor: "east", size: 9 });
}
valori.forEach((d, i) => {
  const x = GAP / 2 + i * (W + GAP);
  rect(x, 0, W, y(d.v), { fill: colore, stroke: null, opacity: 0.35 + 0.65 * d.v / max });
  label(d.nome, x + W / 2, -0.15, { anchor: "north", size: 9 });
  label(d.v.toFixed(1).replace(".", ","), x + W / 2, y(d.v) + 0.08, { anchor: "south", size: 8 });
});
label("*" + titolo + "* (" + unita + ")", valori.length * (W + GAP) / 2, H + 0.4, { anchor: "south" });
```)
