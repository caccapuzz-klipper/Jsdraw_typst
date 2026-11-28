#import "../../lib.typ": jsdraw
#set page(width: 12cm, height: auto, margin: 0pt)

// Segnaposto per gli editor: un metadata invisibile sul punto (bbox.x0, bbox.y0) della figura,
// con il codice e i dati per rivalutarla. Stessa posizione con i due backend.
#let code = ```js
rect(0, 0, 2, 1, { fill: "#1f77b4", stroke: null });
label("$alpha$ lungo", -1, 0.5);
```
#block(jsdraw(code, render: "cetz", unit: 1cm, data: (k: 2)))
#block(jsdraw(code, render: "svg", unit: 1cm, data: (k: 2)))
#block(jsdraw("label(\"solo etichetta\", 0, 0);"))

#context {
  let ms = query(metadata).filter(m => type(m.value) == dictionary and "jsdraw" in m.value)
  // la figura con sole etichette non ha bbox: nessun segnaposto
  assert.eq(ms.len(), 2)
  let (a, b) = ms.map(m => m.location().position())
  assert.eq(a.x, b.x)
  let v = ms.first().value
  assert.eq(v.jsdraw, "0.2.0")
  assert.eq(v.src, code.text)
  assert.eq(v.data, (k: 2))
  assert.eq(v.bbox, (0, 0, 2, 1))
  assert(calc.abs(v.unit-pt - 28.3465) < 0.01)
  // il codice è il blocco raw del documento (gli editor ne leggono la posizione)
  assert.eq(v.code.func(), raw)
  [Segnaposto: #a.x, #a.y e #b.y]
}
