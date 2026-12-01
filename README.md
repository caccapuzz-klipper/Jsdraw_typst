# jsdraw

Figure scritte in **JavaScript** direttamente dentro un documento **Typst**, disegnate con **CeTZ** o come
**SVG** (per le figure pesanti), con etichette in **Typst nativo** (font del documento e matematica).

L'idea: far scrivere le figure a un'IA in JS, dove è molto più affidabile che in CeTZ, e lasciare a Typst
la tipografia. [`AI_GUIDE.md`](AI_GUIDE.md) è la specifica da incollare nel prompt.

````typ
#import "@local/jsdraw:0.3.0": jsdraw

#jsdraw(unit: 2cm, ```js
circle(0, 0, 1, { width: 1 });
for (let k = 0; k < 12; k++) {
  const a = rad(k * 30);
  line(0, 0, Math.cos(a), Math.sin(a), { stroke: "#1f77b4" });
}
label("$theta = pi/6$", 1.1, 0.6, { anchor: "west" });
```)
````

- **Un solo pacchetto**: il motore JS (QuickJS-ng, compilato in WebAssembly) è dentro il pacchetto
  (`plugin/jsdraw.wasm`, 1,1 MB). Unica dipendenza esterna: CeTZ 0.5.3, scaricato da Typst in automatico.
- **Deterministico**: niente I/O, niente tempo reale, `Math.random` con seed → compilazioni riproducibili
  e memoizzazione di Typst efficace.
- **Due backend equivalenti**: CeTZ (primitive CeTZ native) e SVG (un'unica immagine vettoriale, 4–9×
  più veloce su migliaia di primitive). `render: "auto"` sceglie da solo. I due backend sono verificati al pixel.
- **Errori leggibili**: eccezioni JS e argomenti non validi diventano errori Typst con messaggio, riga e
  colonna del codice della figura.

Requisiti: Typst ≥ 0.15.0. Testato con Typst 0.15.1 e CeTZ 0.5.3 su Windows 11.

---

## Installazione locale

Da PowerShell, nella cartella del progetto:

```powershell
powershell -ExecutionPolicy Bypass -File install-local.ps1
```

Copia il pacchetto in `%APPDATA%\typst\packages\local\jsdraw\0.3.0` (la cartella dei pacchetti locali di
Typst su Windows; su Linux è `~/.local/share/typst/packages/local`, su macOS
`~/Library/Application Support/typst/packages/local`). Poi in qualsiasi documento:

```typ
#import "@local/jsdraw:0.3.0": jsdraw, jsdraw-show
```

Con `-PackagePath <cartella>` lo script installa altrove; in quel caso si compila con
`typst compile --package-path <cartella> ...`. In alternativa si può importare direttamente il file:
`#import "percorso/di/jsdraw/lib.typ": jsdraw` (serve `--root` che includa la cartella).

Il file `.wasm` è già compilato: per usare il pacchetto non serve nessun altro strumento.

---

## API lato Typst

### `jsdraw(code, ..opzioni)`

| parametro | tipo | default | significato |
|---|---|---|---|
| `code` | `str` o blocco raw | — | il codice JS della figura |
| `data` | qualsiasi | `none` | valori Typst disponibili in JS come variabile globale `input` |
| `render` | `"auto"` `"cetz"` `"svg"` | `"auto"` | backend; `auto` = SVG sopra `threshold` primitive |
| `unit` | lunghezza | `1cm` | lunghezza di un'unità astratta (anche relativa, es. `1.5em`) |
| `seed` | int o str | `1` | seed di `Math.random` / `random()` |
| `scope` | dizionario | `(:)` | nomi aggiuntivi disponibili nel markup delle etichette |
| `threshold` | int | `200` | soglia di primitive per `auto` |
| `max-steps` | int | `5000` | limite di esecuzione (1 passo ≈ 10.000 operazioni JS, ≈ 2 ms) contro i cicli infiniti |
| `memory-mb` | int | `512` | limite di memoria del motore JS |
| `debug` | bool | `false` | mostra sotto la figura statistiche, backend usato e output di `console.log` |

`data` accetta numeri, stringhe, booleani, array e dizionari; inoltre le lunghezze assolute arrivano in pt,
gli angoli in gradi, i rapporti come numeri (`50%` → `0.5`) e i colori come stringhe `"#rrggbb"`.
Contenuto e funzioni danno un errore chiaro.

````typ
#let misure = (valori: (3.1, 4.6, 8.9), colore: rgb("#2a9d8f"), larghezza: 8mm)
#jsdraw(data: misure, ```js
input.valori.forEach((v, i) => rect(i, 0, 0.8, v / 3, { fill: input.colore }));
```)
````

### Blocchi ```` ```jsdraw ```` con show rule

````typ
#set text(font: "New Computer Modern")
#show: jsdraw-show                    // oppure jsdraw-show.with(unit: 5mm, render: "svg")

```jsdraw
circle(0, 0, 1, { fill: "gold" });
label("$pi r^2$", 0, 0);
```
````

Accetta le stesse opzioni di `jsdraw` (tranne `code`). I blocchi raw usano un font monospaziato:
`jsdraw-show` ripristina per le etichette il font e la dimensione attivi nel punto in cui viene attivato
(mettilo dopo i tuoi `set text`), oppure passali esplicitamente con `font:` e `size:`.

### Funzioni di più basso livello

- `jsdraw-eval(code, data:, seed:, max-steps:, memory-mb:, lines:)` → la figura decodificata
  (`styles`, `cmds`, `labels`, `bbox`, `count`, `logs`) senza disegnarla. Utile per test e debug.
  Con `lines: "outer"` (o `"inner"`) restituisce anche `lines` e `label_lines`: per ogni comando ed
  etichetta, la riga del codice della figura che l'ha disegnato («outer»: la chiamata più esterna,
  per esempio quella di una funzione d'aiuto; «inner»: la riga dentro la funzione).
- `jsdraw(..., pick: (from: a, to: b, depth: "outer"))` → per gli editor (clic su una forma → riga
  del codice): disegna con CeTZ e nasconde, tenendo il loro posto, le forme e le etichette non
  disegnate dalle righe `a..=b`. La figura ha sempre la stessa misura, quindi un editor può trovare
  la riga di una forma dimezzando l'intervallo. Senza `pick` non cambia niente.
- Segnaposto per gli editor: ogni figura con geometria contiene un `metadata` invisibile, posto
  esattamente sul punto `(bbox.x0, bbox.y0)`, con `jsdraw`, `code`, `src`, `data`, `seed`,
  `max-steps`, `memory-mb`, `unit-pt` e `bbox`. Un editor (LocalTypst) lo usa per passare dal clic
  su una forma alla sua riga di codice senza ricompilare il documento. Non cambia nulla del disegno;
  `--input jsdraw-marker=0` lo toglie.
- `run-js(code, data:, prelude:, opts:)` → esegue JS qualsiasi e restituisce il valore dell'ultima
  espressione convertito in valori Typst (motore puro, senza shim di disegno).

---

## API lato JS

Coordinate in unità astratte (× `unit`), **asse y verso l'alto**, angoli in **gradi** in senso antiorario.
Spessori e tratteggi in **pt**, non influenzati da `scale()`. La figura viene ritagliata sul riquadro
di ciò che si disegna (etichette comprese).

### Primitive

| funzione | note |
|---|---|
| `line(x1, y1, x2, y2, opts?)` | |
| `polyline(punti, opts?)` / `polygon(punti, opts?)` | `punti` = `[[x, y], ...]` o `[{x, y}, ...]`; polygon è chiuso |
| `rect(x, y, w, h, opts?)` | `(x, y)` = angolo in **basso a sinistra** |
| `circle(cx, cy, r, opts?)` | |
| `ellipse(cx, cy, rx, ry, opts?)` | |
| `arc(cx, cy, r, inizio, fine, opts?)` | gradi; `fine < inizio` = senso orario; `opts.mode`: `"open"` (default), `"pie"` (spicchio), `"chord"` (corda) |
| `bezier(x0, y0, cx, cy, x1, y1, opts?)` | quadratica |
| `bezier(x0, y0, c1x, c1y, c2x, c2y, x1, y1, opts?)` | cubica |
| `path(opts?)` | builder concatenabile: `.moveTo(x, y)`, `.lineTo(x, y)`, `.quadTo(cx, cy, x, y)`, `.curveTo(c1x, c1y, c2x, c2y, x, y)`, `.arc(cx, cy, r, inizio, fine)`, `.close()`; più `moveTo` = più sottopercorsi |

Forme con punti: `line(p1, p2, opts?)`, `rect([x, y], w, h, opts?)`, `circle([cx, cy], r, opts?)`,
`ellipse([cx, cy], rx, ry, opts?)`, `label(testo, [x, y], opts?)`.

Ogni primitiva (e `group()`) **restituisce la propria geometria**: il riquadro di ciò che ha disegnato,
nello stesso sistema di coordinate dei suoi argomenti (dentro `translate`/`rotate` resta coerente con le
chiamate successive), con le ancore come punti `[x, y]`:

```js
const a = rect(0, 0, 2.5, 1.5);
a.x, a.y, a.w, a.h, a.x0, a.y0, a.x1, a.y1, a.cx, a.cy
a.center, a.north, a.south, a.east, a.west, a.ne, a.nw, a.se, a.sw, a.n, a.s, a.e
```

`a.w` è la larghezza, quindi l'ancora ovest si scrive solo `a.west`. Il builder di `path()` espone le
stesse proprietà (aggiornate man mano che il percorso cresce). Una forma passata dove serve un punto
(`arrow(a, b)`) è un errore che suggerisce l'ancora da usare.

### Stile

Ogni primitiva accetta un oggetto `opts`; `style(opts)` imposta lo stile di default (salvato da `push`/`pop`).

| chiave | valori | default |
|---|---|---|
| `stroke` | colore o `null` | nero |
| `width` | pt | `1` |
| `fill` | colore o `null` | `null` |
| `dash` | `"solid"`, `"dotted"`, `"densely-dotted"`, `"loosely-dotted"`, `"dashed"`, `"densely-dashed"`, `"loosely-dashed"`, `"dash-dotted"`, `"densely-dash-dotted"`, `"loosely-dash-dotted"` (gli stessi di Typst) o array in pt `[4, 2]` | pieno |
| `opacity`, `strokeOpacity`, `fillOpacity` | 0…1 | 1 |
| `cap` | `"butt"`, `"round"`, `"square"` | `"butt"` |
| `join` | `"miter"`, `"round"`, `"bevel"` | `"miter"` |
| `fillRule` | `"nonzero"`, `"evenodd"` | `"nonzero"` |

Colori: `"#rgb"`, `"#rgba"`, `"#rrggbb"`, `"#rrggbbaa"`, nomi CSS (`"steelblue"`; attenzione: sono i colori
CSS, non quelli di Typst), `"rgb(...)"`, `"rgba(...)"`, `"hsl(...)"`, `"hsla(...)"`, `[r, g, b]`, `[r, g, b, a]`.
Chiavi sconosciute sono un errore.

### Gradienti

Utilizzabili ovunque si accetta un colore per `fill` o `stroke`:

```js
linearGradient(stops, { angle })                    // gradi: 0 = da sinistra a destra, 90 = dal basso in alto
radialGradient(stops, { center: [cx, cy], radius })  // default: center [0.5, 0.5], radius 0.5
// stops: ["red", "white", "blue"] (equidistanti) oppure [["red", 0], ["white", 0.3], ["blue", 1]]
rect(0, 0, 4, 1, { fill: linearGradient(["#7c4732", "#f0bfa6", "#693926"]) });
circle(0, 0, 1, { fill: radialGradient(["white", "navy"], { center: [0.3, 0.7] }) });
```

Come in Typst/CeTZ le posizioni sono relative al riquadro della singola forma (0…1, qui con y verso
l'alto), nell'orientamento della figura: ruotare una forma non ruota il suo gradiente; l'angolo dei
gradienti lineari è corretto per il rapporto d'aspetto della forma, come fa Typst. Conversione da Typst:
`gradient.linear(..., angle: 90deg)` (dall'alto in basso) = `linearGradient(..., { angle: -90 })`.
`opacity` si applica anche ai gradienti. I colori sono interpolati come in Typst (Oklab): nel backend
SVG il gradiente viene campionato da Typst stesso (64 campioni più gli stop esatti).

### Trasformazioni

`push()`, `pop()`, `translate(x, y)`, `rotate(gradi)`, `rotate(gradi, cx, cy)`, `scale(s)`, `scale(sx, sy)`,
`group(() => { ... })` (push/pop attorno a una funzione).

Le trasformazioni sono applicate in JS: i backend ricevono coordinate finali. Rettangoli, cerchi, ellissi
e archi restano primitive native quando la trasformazione lo permette (traslazioni e scale allineate agli
assi; per cerchi e archi anche rotazioni e scale uniformi), altrimenti diventano percorsi di Bézier.

### Etichette

```js
label(markupTypst, x, y, { anchor, size, color, angle })
```

- La stringa è **markup Typst**, valutato da Typst con `eval` (non reso dal JS): `"$theta_1$"`,
  `"*grassetto*"`, `"$integral_0^1 f(x) dif x$"`. I nomi in `scope` sono disponibili nel markup.
- `anchor`: il punto dell'etichetta che sta in `(x, y)`. Ancore di CeTZ (`"center"`, `"north"`, `"south-east"`,
  `"base"`, `"mid"`, ...), abbreviazioni (`"n"`, `"se"`, ...) o parole di posizione (`"above"`, `"below-right"`, ...;
  `"above"` = etichetta sopra il punto = ancora `"south"`).
- `size` in pt (default: dimensione del testo del documento), `color`, `angle` in gradi.
- `dx`, `dy`: piccolo scostamento in unità (applicato prima delle trasformazioni), da combinare con le
  parole di posizione: `label("$F$", b.east, { anchor: "west", dx: 0.1 })`.
- Le trasformazioni spostano l'etichetta ma non la ruotano (si usa `angle`). Le etichette sono sempre
  disegnate sopra la geometria, in entrambi i backend.
- `$` non bilanciati e parentesi non bilanciate nella matematica sono segnalati alla riga JS.

### API di alto livello

Funzioni composte, scritte solo in `js/shim.js` sopra le primitive (quindi stessa resa al pixel nei due
backend, stesso determinismo, nessuna ricompilazione del `.wasm`). Pensate soprattutto per il codice
scritto dalle IA: eliminano l'aritmetica manuale su coordinate, seni e coseni. Restituiscono tutte la
geometria di ciò che disegnano e accettano le opzioni di stile.

| funzione | note |
|---|---|
| `polar(r, gradi, origine?)` | punto a distanza `r` e angolo `gradi` dall'origine (default `[0, 0]`) |
| `mid(p1, p2, t?)` | punto alla frazione `t` (default 0.5) di `p1 → p2` |
| `perp(p1, p2, d, t?)` | come `mid`, spostato di `d` lungo la normale **sinistra** di `p1 → p2` |
| `vadd`, `vsub`, `vmul`, `vlen`, `vnorm`, `vdist` | algebra vettoriale su `[x, y]` |
| `arrow(x1, y1, x2, y2, opts?)` / `arrow(p1, p2, opts?)` | punta piena orientata da sola; `head`: `"end"` (default), `"start"`, `"both"`, `"none"`; `headSize` (unità, 0.18), `headAngle` (semiapertura in gradi, 25). L'asta si ferma dentro la punta, così un tratto spesso non la supera |
| `arcArrow(cx, cy, r, inizio, fine, opts?)` | arco con punta nel verso di percorrenza (`fine > inizio` antiorario); stesse opzioni di `arrow` |
| `axes(xMin, xMax, yMin, yMax, opts?)` | assi con frecce, incrociati in 0 (o all'estremo più vicino); `xStep`/`yStep` (default automatico, `false` = niente tacche), `tickSize`, `tickLabels`, `labelSize`, `grid` (`true` o stile), `xLabel`/`yLabel`, `headSize` |
| `dimension(p1, p2, testo, opts?)` | quota tecnica: linee di estensione, doppia freccia, etichetta centrata; `offset` (con segno, 0.4), `extension`, `gap`, `headSize`, `headAngle`, `labelOpts` |
| `plot(f, xMin, xMax, opts?)` | campiona `f` (`samples`, 200); `NaN`, `±Infinity`, `null`, `undefined` lasciano un buco (asintoti di `tan`, `1/x`); `yMinClip`/`yMaxClip` tagliano la curva interpolando il bordo |
| `parametric(f, tMin, tMax, opts?)` | `f(t)` restituisce `[x, y]`; `samples`, `closed` |
| `box(testo, x, y, opts?)` / `box(testo, [x, y], opts?)` | rettangolo (angolo in basso a sinistra) con etichetta centrata; `w` (2), `h` (1), `labelOpts`, stile del rettangolo |
| `placeRightOf(forma, w?, h?, opts?)`, `placeLeftOf`, `placeAbove`, `placeBelow` | angolo in basso a sinistra `[x, y]` per un blocco `w × h` (default 2 × 1) accanto a `forma`; `gap` (0.5), `align`: `"center"`, `"start"`, `"end"` |

```js
const s = box("Sensore", 0, 0);
const f = box("Filtro", placeRightOf(s, { gap: 1.5 }));
arrow(s.east, f.west);
label("$v(t)$", mid(s.east, f.west), { anchor: "above", dy: 0.05 });
axes(-1, 6, -2, 2, { tickLabels: true, xLabel: "$x$", yLabel: "$y$" });
plot((x) => Math.tan(x), -1, 6, { samples: 400, yMinClip: -2, yMaxClip: 2 });
```

Esempio completo: `tests/visual/alto-livello.typ`.

### Utilità, dati, determinismo

- `rad(g)`, `deg(r)`, `lerp(a, b, t)`, `clamp(v, min, max)`, `range(n)` / `range(a, b, passo)`, `linspace(a, b, n)`.
- `random()`, `random(max)`, `random(min, max)`; anche `Math.random()` usa lo stesso generatore con seed
  (mulberry32, seed da `seed:`).
- `input`: il valore di `data:`.
- `console.log(...)` (anche `warn`, `error`, `info`): visibile con `debug: true`.
- Non disponibili: `Date` (lancia un errore), `performance`, I/O, moduli, timer.

---

## Rendering

- **Backend CeTZ**: ogni comando diventa la primitiva CeTZ equivalente (`line`, `rect`, `circle`, `arc`,
  `bezier`, `merge-path`), etichette con `content`.
- **Backend SVG**: tutta la geometria diventa una sola immagine SVG (`image` da bytes); le etichette restano
  contenuto Typst. Per garantire dimensioni e posizioni identiche al backend CeTZ, immagine ed etichette sono
  impaginate da un canvas CeTZ minimale (un'immagine + N etichette): l'immagine copre esattamente il riquadro
  della geometria, calcolato con la stessa regola di CeTZ (estremi esatti delle curve), e le etichette passano
  dalla stessa chiamata `content` del backend CeTZ. Rettangoli, ellissi e archi sono emessi con lo stesso
  punto di partenza e verso di CeTZ, così coincidono anche i tratteggi.
- **Equivalenza verificata**: `tests/compare_backends.py` compila ogni figura con entrambi i backend e
  confronta i PNG (dopo una sfocatura di 1 px che ignora l'anti-aliasing): differenza 0,000–0,001% su tutti
  i documenti di test; uno spostamento di 1 px vale circa l'1% e viene rilevato.
- In PDF entrambi i backend sono vettoriali.
- Gradienti: nel backend CeTZ sono gradienti Typst nativi; nel backend SVG `<linearGradient>`/`<radialGradient>`
  con gli stessi riquadri e la stessa correzione d'angolo. Differenza misurata: pochi livelli su 255; fino a
  ~10 livelli per gradienti radiali su forme ruotate molto allungate (alone leggermente diverso).

## Errori

Le eccezioni JS diventano errori Typst con tipo, messaggio, riga e colonna nel codice della figura e la riga
sorgente:

```
error: assertion failed: jsdraw: JavaScript TypeError: circle: 'r' must be a finite number, got "a"
  at line 2, column 1:  circle(0, 0, 'a')
```

Sono controllati: tipi e numero degli argomenti, numeri non finiti (NaN, Infinity), colori, gradienti
(stop, posizioni, opzioni), opzioni e ancore sconosciute, `pop()` senza `push()`, `lineTo` prima di `moveTo`, archi vuoti, `$` non bilanciati nelle
etichette, uso di `Date`, cicli infiniti (`max-steps`) e memoria (`memory-mb`), `data` non convertibile.

Limiti noti: il prefisso `assertion failed:` è imposto da Typst (non esiste un modo per sollevare un errore
personalizzato senza prefisso). Per un ciclo infinito QuickJS indica la riga 1 invece della riga del ciclo.
Un errore di sintassi Typst nel markup di un'etichetta che sfugge ai controlli JS (es. `"#foo("`) viene
segnalato dentro `src/common.typ`, non alla riga JS. Le righe sono relative al blocco di codice della figura.

## Prestazioni

Ogni misura è un `typst compile` in un processo nuovo (mediana di 3), PDF, Typst 0.15.1 su Windows 11
(CPU Intel Family 6 Model 186). Dettagli e script: [`bench/`](bench/RESULTS.md).

| documento | tempo |
|---|---:|
| documento vuoto | 50 ms |
| import di CeTZ 0.5.3 | 76 ms |
| import di jsdraw (plugin + CeTZ) | 85 ms |
| motore JS: `run-js("1")` | 99 ms |
| motore JS + shim, figura vuota | 135 ms |

| carico | primitive | solo motore JS | backend cetz | backend svg |
|---|---:|---:|---:|---:|
| linee | 10 | 0,14 s | 0,13 s | 0,15 s |
| linee | 1.000 | 0,20 s | 0,75 s | 0,25 s |
| linee | 10.000 | 0,76 s | 9,17 s | 1,05 s |
| misto (opzioni per primitiva, push/pop) | 10 | 0,14 s | 0,14 s | 0,16 s |
| misto | 1.000 | 0,35 s | 1,01 s | 0,42 s |
| misto | 10.000 | 2,18 s | 12,12 s | 2,69 s |

Il costo fisso del plugin (caricamento del wasm + creazione del motore) è di circa 50 ms, più ~35 ms per lo
shim. Sopra qualche decina di primitive SVG è più veloce, da cui la soglia di default 200 per `auto`.
Consiglio per figure grandi: impostare lo stile con `style()` invece di passare un oggetto di opzioni a ogni
primitiva (≈ 50 µs contro ≈ 130 µs per primitiva nel motore JS).

## Test

```powershell
python tests/run_tests.py
```

(serve Python 3 con Pillow). Tre gruppi:

- `visual`: `tests/visual/*.typ` ed `examples/*.typ` confrontati con i PNG di riferimento in `tests/ref/`
  (`--update` li rigenera);
- `errors`: ogni `tests/errors/*.typ` deve fallire con il messaggio scritto nella prima riga `// expect:`;
- `backends`: equivalenza CeTZ/SVG di tutte le figure.

[tytanic](https://github.com/typst-community/tytanic) 0.4.1 supporta Typst 0.15.1 e si può adottare in
alternativa; la suite Python è stata scelta perché non richiede strumenti aggiuntivi.

Benchmark: `python bench/run_bench.py [--runs 3]` (scrive `bench/RESULTS.md`).

## Ricompilare il motore (WSL)

Serve solo se si modifica `wasm/src/lib.rs`. Lo shim `js/shim.js` viene letto da Typst e non richiede
ricompilazione. La compilazione di QuickJS (C) per WebAssembly usa wasi-sdk, comodo su Linux/WSL:

```powershell
wsl -d Ubuntu-24.04 -- bash -l wasm/setup-wsl.sh
```

```powershell
wsl -d Ubuntu-24.04 -- bash -l wasm/build.sh
```

`setup-wsl.sh` (una volta) installa in `~/.jsdraw-tools` wasi-sdk, binaryen (`wasm-opt`) e `wasi-stub`, e
aggiunge il target Rust `wasm32-wasip1`. `build.sh` compila (rquickjs 0.15, wasm-minimal-protocol 0.2.1),
sostituisce gli import WASI con stub e ottimizza, scrivendo `plugin/jsdraw.wasm`.

## Struttura

```
lib.typ                 API pubblica: jsdraw, jsdraw-show, jsdraw-eval, run-js
src/engine.typ          adattatore al plugin, formattazione degli errori
src/common.typ          conversione di data, stili, etichette
src/backend-cetz.typ    backend CeTZ
src/backend-svg.typ     backend SVG
js/shim.js              API di disegno JS (primitive, stile, trasformazioni, PRNG, etichette, helper di alto livello)
plugin/jsdraw.wasm      motore QuickJS-ng compilato (incluso nel pacchetto)
wasm/                   sorgente Rust del plugin e script di build (WSL)
examples/               raggiera, grafico di funzione, frattale, figura da dati
tests/                  test visivi, di errore, di equivalenza dei backend
bench/                  benchmark
AI_GUIDE.md             specifica dell'API JS per i prompt delle IA
```

## Licenze

jsdraw è MIT. Il plugin include QuickJS-ng e rquickjs (MIT), vedi `LICENSES/`. CeTZ (LGPL-3.0) non è
incluso: è importato da Typst Universe.
