// Examples of README.md (extracted automatically by hand-run script); they must compile.
#import "../../lib.typ": jsdraw, jsdraw-show
#set page(width: 16cm, height: auto, margin: 8mm)

#jsdraw(unit: 2cm, ```js
circle(0, 0, 1, { width: 1 });
for (let k = 0; k < 12; k++) {
  const a = rad(k * 30);
  line(0, 0, Math.cos(a), Math.sin(a), { stroke: "#1f77b4" });
}
label("$theta = pi/6$", 1.1, 0.6, { anchor: "west" });
```)
#v(4mm)
#let misure = (valori: (3.1, 4.6, 8.9), colore: rgb("#2a9d8f"), larghezza: 8mm)
#jsdraw(data: misure, ```js
input.valori.forEach((v, i) => rect(i, 0, 0.8, v / 3, { fill: input.colore }));
```)
#v(4mm)
#set text(font: "New Computer Modern")
#show: jsdraw-show                    // oppure jsdraw-show.with(unit: 5mm, render: "svg")

```jsdraw
circle(0, 0, 1, { fill: "gold" });
label("$pi r^2$", 0, 0);
```
#v(4mm)
