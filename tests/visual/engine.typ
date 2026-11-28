#import "../../lib.typ": run-js
#set page(width: 16cm, height: auto, margin: 1cm)

= Milestone 1 — motore JS in Typst

*1. Espressione semplice:* #run-js("1 + 2 * 3")

*2. Array di comandi restituito al documento:*
#let cmds = run-js(```js
const out = [];
for (let i = 0; i < 5; i++) {
  out.push({ op: "line", pts: [[0, 0], [Math.cos(i), Math.sin(i)]] });
}
out
```)
#cmds.len() comandi; primo: #repr(cmds.at(0))

*3. Variabile globale `input` da `data`:*
#run-js("input.values.map(v => v * input.k)", data: (values: (1, 2, 3), k: 10))

*4. Prelude + `__jsdraw_finish`:*
#run-js(
  "add(['circle', 0, 0, 1]); add(['rect', 1, 1, 2, 2]);",
  prelude: "const __cmds = []; function add(c) { __cmds.push(c); } function __jsdraw_finish(v) { return { n: __cmds.length, cmds: __cmds }; }",
)

*5. Opzioni visibili al JS:* #run-js("__jsdraw_opts.seed", opts: (seed: 42))

*6. 10 000 elementi:* #run-js("let a=[]; for (let i=0;i<10000;i++) a.push(['line',i,Math.sin(i)]); a").len()

*7. Determinismo (nessun I/O):* `typeof require` = #run-js("typeof require"), `typeof std` = #run-js("typeof std")
