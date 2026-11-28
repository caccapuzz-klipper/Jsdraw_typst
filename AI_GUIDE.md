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
label(typstMarkup, x, y, { anchor?, size?, color?, angle? })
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
- Transforms move the label position but do not rotate it; use `angle`. Labels are always drawn above the geometry.
- No padding is added: offset the point yourself (e.g. `label("$x$", x, y + 0.15, { anchor: "south" })`).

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

## Rules of thumb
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
