#import "../../lib.typ": jsdraw, jsdraw-eval
#set page(width: 16cm, height: auto, margin: 1cm)

= Righe del codice e modo «pick»

#let code = ```js
function box(x) {
  rect(x, 0, 1, 1, { fill: "#1f77b4" });
}
box(0);
box(2);
for (let k = 0; k < 2; k++) {
  circle(5 + 1.5 * k, 0.5, 0.5, { fill: "#d62728" });
}
label("$A$", 0.5, 1.4);
const p = path({ stroke: "green" });
p.moveTo(0, -1).lineTo(8, -1);
```

// righe: "outer" = la chiamata nel codice principale, "inner" = la riga dentro la funzione
#let outer = jsdraw-eval(code, lines: "outer")
#let inner = jsdraw-eval(code, lines: "inner")
#assert.eq(outer.lines, (4, 5, 7, 7, 10))
#assert.eq(inner.lines, (2, 2, 7, 7, 10))
#assert.eq(outer.label_lines, (9,))
// senza `lines` l'uscita non cambia
#assert.eq(jsdraw-eval(code).at("lines", default: none), none)
#assert.eq(jsdraw-eval(code).cmds, outer.cmds)

// stessa misura in tutti i casi: gli elementi nascosti tengono il loro posto
#let size(body) = context measure(body)
#let full = jsdraw(code, render: "cetz")
#let parts = (
  jsdraw(code, pick: (from: 0, to: 1000)),
  jsdraw(code, pick: (from: 4, to: 4)),
  jsdraw(code, pick: (from: 7, to: 7)),
  jsdraw(code, pick: (from: 9, to: 9)),
  jsdraw(code, pick: (from: 2, to: 2, depth: "inner")),
  jsdraw(code, pick: (from: 50, to: 60)),
)
#context {
  let m = measure(full)
  for p in parts { assert.eq(measure(p), m) }
}

Intero: #full

Solo riga 4: #parts.at(1)

Solo riga 7 (cerchi): #parts.at(2)

Solo riga 9 (etichetta): #parts.at(3)

Riga 2 «inner» (tutti e due i quadrati): #parts.at(4)

Nessuna riga: #parts.at(5)
