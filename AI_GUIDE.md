# jsdraw — figure API for AI authors

Paste this into the prompt of a model that must write figures for the Typst package **jsdraw**.

You write plain JavaScript (ES2023, QuickJS). The code runs inside Typst, sandboxed: **no DOM, no canvas,
no I/O, no `require`/`import`, no `fetch`, no `Date`** (throws), no timers. `Math.random()` is seeded and
deterministic. The script just calls the drawing functions below; it does not return anything.

## Coordinates and units
- Abstract units; 1 unit = `unit` in Typst (default 1cm). **The y axis points UP** (math convention).
- Angles are in **degrees**, counter-clockwise from the +x axis.
- `width` (stroke thickness) and `dash` lengths are in **points (pt)** and are not affected by `scale()`.
- The figure is cropped to the bounding box of what you draw (plus labels). No need to set a viewport.

## Primitives
```js
line(x1, y1, x2, y2, opts?)
polyline([[x, y], ...], opts?)             // open; points may also be {x, y}
polygon([[x, y], ...], opts?)              // closed
rect(x, y, w, h, opts?)                    // (x, y) = BOTTOM-LEFT corner
circle(cx, cy, r, opts?)
ellipse(cx, cy, rx, ry, opts?)
arc(cx, cy, r, startDeg, endDeg, opts?)    // opts.mode: "open" (default) | "pie" | "chord"; endDeg < startDeg = clockwise
bezier(x0, y0, cx, cy, x1, y1, opts?)                  // quadratic
bezier(x0, y0, c1x, c1y, c2x, c2y, x1, y1, opts?)      // cubic
const p = path(opts?);                     // path builder, chainable
p.moveTo(x, y).lineTo(x, y).quadTo(cx, cy, x, y).curveTo(c1x, c1y, c2x, c2y, x, y).arc(cx, cy, r, startDeg, endDeg).close();
// several moveTo = several subpaths (use fillRule: "evenodd" for holes)
```
Point forms also work: `line(p1, p2, opts?)`, `rect([x, y], w, h, opts?)`, `circle([cx, cy], r, opts?)`,
`ellipse([cx, cy], rx, ry, opts?)`, `label(text, [x, y], opts?)`.

## Shapes return their geometry — use it instead of computing coordinates
Every primitive, `group()` and the helpers below return the **bounding box with anchors** (in the same
coordinate frame as the call's arguments; for `path()` the builder itself carries them):
```js
const a = rect(0, 0, 2.5, 1.5);
a.x, a.y, a.w, a.h          // bottom-left corner, width, height   (a.x0, a.y0, a.x1, a.y1 = min/max)
a.center, a.north, a.south, a.east, a.west, a.ne, a.nw, a.se, a.sw   // [x, y] points
a.n, a.s, a.e               // short aliases (a.w is the WIDTH: write a.west for the west anchor)
const g = group(() => { rect(0, 0, 1, 1); circle(3, 0.5, 0.5); });   // g = box of everything inside
```
A shape is not a point: write `arrow(a.east, b.west)`, never `arrow(a, b)` (that is an error).

## Style (`opts` of any primitive, or `style(opts)` to set the default)
| key | value | default |
|---|---|---|
| `stroke` | color or `null` (no outline) | `"black"` |
| `width` | stroke width in pt | `1` |
| `fill` | color or `null` | `null` |
| `dash` | `"solid"`, `"dotted"`, `"densely-dotted"`, `"loosely-dotted"`, `"dashed"`, `"densely-dashed"`, `"loosely-dashed"`, `"dash-dotted"`, `"densely-dash-dotted"`, `"loosely-dash-dotted"`, or an array of pt lengths `[4, 2]` | solid |
| `opacity`, `strokeOpacity`, `fillOpacity` | 0…1 | 1 |
| `cap` | `"butt"`, `"round"`, `"square"` | butt |
| `join` | `"miter"`, `"round"`, `"bevel"` | miter |
| `fillRule` | `"nonzero"`, `"evenodd"` | nonzero |

Colors: `"#rgb"`, `"#rrggbb"`, `"#rrggbbaa"`, CSS names (`"steelblue"`; these are CSS colors, not Typst's),
`"rgb(255, 0, 0)"`, `"rgba(0,0,255,0.5)"`, `"hsl(200, 70%, 50%)"`, `[r, g, b]` or `[r, g, b, a]` (0–255, a 0–1).
Unknown option names are errors.

## Gradients (usable wherever a color is accepted for `fill` or `stroke`)
```js
linearGradient(stops, { angle })                  // angle in degrees: 0 = left→right, 90 = bottom→top
radialGradient(stops, { center: [cx, cy], radius }) // defaults: center [0.5, 0.5], radius 0.5
// stops: ["red", "white", "blue"] (evenly spaced) or [["red", 0], ["white", 0.3], ["blue", 1]]
rect(0, 0, 4, 1, { fill: linearGradient(["#7c4732", "#f0bfa6", "#693926"]) });          // metallic tube
circle(0, 0, 1, { fill: radialGradient(["white", "navy"], { center: [0.3, 0.7] }) });    // shaded ball
```
Positions are relative to each shape's own bounding box (0…1, y up), in figure orientation: rotating a
shape does not rotate its gradient. Typst's `gradient.linear(..., angle: 90deg)` (top→bottom) is
`linearGradient(..., { angle: -90 })` here. `opacity` applies to gradients too.

## Transforms (stack)
```js
push(); translate(x, y); rotate(deg); rotate(deg, cx, cy); scale(s); scale(sx, sy); pop();
group(() => { translate(2, 0); rotate(30); /* ... */ });   // push/pop around a function
```
Transforms and `style()` are saved by `push()` and restored by `pop()`.

## Labels (Typst content, rendered by Typst with the document's fonts)
```js
label(typstMarkup, x, y, { anchor?, size?, color?, angle?, dx?, dy?, opacity? })
label(typstMarkup, [x, y], opts?)          // e.g. label("$F$", box1.east, { anchor: "west", dx: 0.1 })
```
- The text is **Typst markup**, not LaTeX and not HTML: math goes between `$...$` using **Typst math syntax**:
  `"$theta_1$"`, `"$x^2 + y^2 = r^2$"`, `"$sqrt(2)/2$"`, `"$(2pi)/3$"`, `"$integral_0^1 f(x) dif x$"`,
  `"$alpha, beta, Delta$"`, `"$e^(-x slash 5)$"`, `"$plus.minus$"`, `"$arrow(v)$"`, `"$hat(x)$"`.
  No backslashes for symbols (`alpha`, not `\alpha`); fractions with `/`; groups with `( )`, not `{ }`.
  Text markup works too: `"*bold*"`, `"_italic_"`, `"A#sub[1]"`. A literal `$` is `\\$` in a JS string.
- `anchor`: which point of the label sits at (x, y). Placement words are easiest:
  `"above"`, `"below"`, `"left"`, `"right"`, `"above-left"`, `"above-right"`, `"below-left"`, `"below-right"`;
  or box anchors `"center"` (default), `"north"`, `"south"`, `"east"`, `"west"`, `"north-east"`, …, short `"n"`, `"se"`, …;
  `"base"`/`"mid"` align on the text baseline.
- `size` in pt (default: document size), `color` any color above, `angle` in degrees.
- `opacity` 0…1 (with no `color`, the text becomes black at that opacity).
- Transforms move the label position but do not rotate it; use `angle`. Labels are always drawn above the geometry.
- No padding is added: use `dx`/`dy` (units, added before transforms) with a placement word, e.g.
  `label("$x$", p, { anchor: "above", dy: 0.1 })`, or `perp()` for a point beside an oblique segment.

## Vectors (points are `[x, y]`)
```js
polar(r, deg, origin?)     // [x, y] at angle deg (CCW) and distance r from origin (default [0, 0])
mid(p1, p2, t?)            // point at fraction t (default 0.5) of p1 → p2
perp(p1, p2, dist, t?)     // point at fraction t of p1 → p2, moved dist along the LEFT normal
                           // (left of the direction p1 → p2; negative dist = right side)
vadd(a, b), vsub(a, b), vmul(v, s), vlen(v), vnorm(v), vdist(a, b)
```

## High-level helpers (all return geometry; style opts: stroke, width, dash, opacity, …)
```js
arrow(x1, y1, x2, y2, opts?)  |  arrow(p1, p2, opts?)
  // filled head(s) oriented automatically. head: "end" (default) | "start" | "both" | "none",
  // head shape: headSize: 0.18 (units, head length) + headAngle: 25 (half-angle, degrees),
  //   OR headLen (units, head length) + headW (units, HALF-width: how far it sticks out on each side)
drawVector(p1, p2, opts?)  |  drawVector(x1, y1, x2, y2, opts?)
  // = arrow() with headLen: 0.25, headW: 0.08 by default. Forces, velocities, fields:
  // drawVector(pO, pZ, { width: 1.5, headLen: 0.25, headW: 0.08, opacity: 0.4 })
arcArrow(cx, cy, r, startDeg, endDeg, opts?)
  // arc with a head along the direction of travel: endDeg > startDeg = CCW, endDeg < startDeg = CW.
  // Angles θ, torques, rotations. Same head options (headSize/headAngle or headLen/headW).
axes(xMin, xMax, yMin, yMax, opts?)
  // x/y axes with arrows at the positive ends, crossing at 0 (or at the nearest end of the range).
  // xStep, yStep: tick spacing (default automatic; false = no ticks), tickSize: 0.08,
  // tickLabels: false (true = numeric labels), labelSize: 8 (pt), grid: false | true | {stroke, width, dash},
  // xLabel, yLabel: Typst markup at the arrow tips ("$x$", "$t$ (s)"), headSize: 0.15
dimension(p1, p2, typstMarkup, opts?)
  // technical dimension line: extension lines, double arrow, centred label.
  // offset: 0.4 (signed distance on the LEFT of p1 → p2; negative = right), extension: 0.12, gap: 0.05,
  // headSize: 0.12, labelOpts: { ...label options }
plot(x => f(x), xMin, xMax, opts?)
  // samples: 200, yMinClip / yMaxClip: cut the curve outside [yMinClip, yMaxClip].
  // NaN, ±Infinity, null, undefined → gap (asymptotes of tan(x), 1/x are fine). Use the clip options
  // whenever f grows without bound, otherwise the figure becomes huge.
parametric(t => [x(t), y(t)], tMin, tMax, opts?)
  // samples: 200, closed: false (true + no gaps = closed polygon, can be filled)
box(typstMarkup, x, y, opts?)  |  box(typstMarkup, [x, y], opts?)
  // rectangle (x, y = bottom-left) with a centred label. w: 2, h: 1, labelOpts, rect style
placeRightOf(shape, w?, h?, opts?), placeLeftOf(...), placeAbove(...), placeBelow(...)
  // bottom-left [x, y] for a new w × h block next to `shape` (w, h default 2 × 1, the box() default).
  // opts: gap: 0.5, align: "center" | "start" (left/bottom edges aligned) | "end" (right/top edges)
```
Block diagram:
```js
const a = box("Sensor", 0, 0);
const b = box("Filter", placeRightOf(a, { gap: 1.5 }));
const c = box("MCU", placeBelow(b, 2.4, 1, { gap: 1 }), { w: 2.4, fill: "#eef" }); // same w, h in both calls
arrow(a.east, b.west); arrow(b.south, c.north);
label("$v(t)$", mid(a.east, b.west), { anchor: "above", dy: 0.05 });
```

## Helpers and data
```js
rad(deg), deg(rad), lerp(a, b, t), clamp(v, lo, hi)
range(n), range(a, b, step?)       // [a, a+step, ...) like Python
linspace(a, b, n)                  // n evenly spaced values, ends included
random(), random(max), random(min, max)   // seeded; Math.random() is seeded too
console.log(...)                   // shown under the figure when Typst passes debug: true
input                              // the Typst `data:` argument (numbers, strings, arrays, objects;
                                   // Typst lengths arrive in pt, angles in degrees, colors as "#rrggbb")
```

## Opacity
`opacity` (0…1) works on every primitive and helper and fades the whole object uniformly: an arrow's
shaft and head (no darker overlap), the label of `box`/`dimension`, the ticks, labels and grid of `axes`.
`strokeOpacity`/`fillOpacity` fade only the outline/fill; a color with alpha (`"#1f77b480"`) works too.

## Rules of thumb
- **Never add coordinates by hand when an anchor exists**: keep the returned shapes and connect
  `a.east`, `b.north`, …; place new blocks with `placeRightOf`/`placeBelow`. If a size changes, everything follows.
- **Never build arrow heads, axes, ticks, curves or dimension lines from `Math.sin/cos/atan2`**: use
  `arrow`, `drawVector`, `arcArrow`, `axes`, `plot`, `parametric`, `dimension`, `polar`.
- For secondary, overlapping or background elements (construction lines, vector fields, previous
  positions) use `opacity: 0.3`–`0.5` instead of hand-made pale colors.
- Head sizes are in units but stroke widths in pt: with thick strokes (`width` ≥ 3) make `headW`
  (or `headSize`) larger, or the head will be narrower than the shaft.
- Label sizes are only known to Typst, not to your code: always give a direction (`"above"`, `"below"`,
  `"left"`, `"right"`, …) plus a small margin (`dx`/`dy` ≈ 0.05–0.15, or `perp(p1, p2, 0.15)` for oblique
  segments). Never centre a label on a line, a crossing or an arrow tip.
- Plan the coordinate system first (e.g. data → units with a scale function), then draw axes, then data, then labels.
- Put shared style in `style({...})` instead of repeating an options object on every primitive: it is faster.
- Thousands of primitives are fine (above 200 jsdraw switches to a faster SVG backend automatically).
- Errors (wrong argument types, unknown colors/options, unbalanced `$`) stop compilation with a message and
  the line of your code; fix that line.

## Example
```js
// unit circle with an angle
style({ width: 0.6, stroke: "#555" });
line(-1.3, 0, 1.3, 0); line(0, -1.3, 0, 1.3);
circle(0, 0, 1, { width: 1, stroke: "black" });
const t = 50, x = Math.cos(rad(t)), y = Math.sin(rad(t));
line(0, 0, x, y, { stroke: "#1f77b4", width: 1.2 });
arc(0, 0, 0.3, 0, t, { mode: "pie", fill: "#ff7f0e44", stroke: "#ff7f0e" });
circle(x, y, 0.03, { fill: "#1f77b4", stroke: null });
label("$theta$", 0.4 * Math.cos(rad(t / 2)), 0.4 * Math.sin(rad(t / 2)));
label("$(cos theta, sin theta)$", x + 0.05, y + 0.05, { anchor: "above-right", size: 9 });
label("$x$", 1.3, 0, { anchor: "below-left" });
label("$y$", 0, 1.3, { anchor: "below-right" });
```
In Typst: `#jsdraw(unit: 2cm, ```js ... ```)`, or a ```` ```jsdraw ```` block when the document uses `#show: jsdraw-show`.
