// jsdraw shim — the drawing API available to figure code.
// Evaluated before the user's code (as "jsdraw-shim.js"). Produces, through __jsdraw_finish,
// a JSON object with world-space geometry that both Typst backends (CeTZ, SVG) render identically.
//
// Conventions
//   * coordinates: abstract units (multiplied by `unit` in Typst), y axis points UP
//   * angles: degrees, counter-clockwise
//   * stroke width: points (pt); NOT affected by scale()
//   * transforms are applied here, so the output is already in world coordinates
//
// Output (v = 2). Commands and labels are flat arrays (much cheaper to transfer than objects):
//   { v, styles: [style], cmds: [cmd], labels: [label], bbox: [x0,y0,x1,y1] | null, count, logs }
//   style = { stroke: "#rrggbbaa"|null, width, dash: null|string|[pt..], cap, join, fill: "#rrggbbaa"|null, rule }
//   cmd   = ["L", s, close(0|1), x1, y1, x2, y2, ...]             polyline / polygon / line
//         | ["R", s, x0, y0, x1, y1]                               axis-aligned rectangle
//         | ["E", s, cx, cy, rx, ry]                               axis-aligned ellipse / circle
//         | ["A", s, cx, cy, r, startDeg, deltaDeg, mode]          circular arc, mode: open | pie | chord
//         | ["B", s, x0, y0, cx, cy, x1, y1]                       quadratic bezier (6 numbers)
//         | ["B", s, x0, y0, c1x, c1y, c2x, c2y, x1, y1]           cubic bezier (8 numbers)
//         | ["P", s, [sub, ...]]   sub = [closed(0|1), sx, sy, "L", x, y, "Q", cx, cy, x, y, "C", c1x, c1y, c2x, c2y, x, y, ...]
//   label = [text, x, y, anchor, size(pt)|null, color "#rrggbbaa"|null, angleDeg]
"use strict";
(function (G) {
  const OPTS = G.__jsdraw_opts || {};
  const API = {};   // everything exported to the figure code (copied to globalThis at the end)

  // ---------------------------------------------------------------- errors
  function fail(fn, msg) { throw new TypeError(fn + ": " + msg); }
  function show(v) {
    if (typeof v === "string") return JSON.stringify(v);
    if (typeof v === "number" || typeof v === "function") return typeof v === "function" ? "a function" : String(v);
    if (v === undefined) return "undefined";
    try { const s = JSON.stringify(v); return s === undefined ? String(v) : s; } catch (e) { return String(v); }
  }
  function num(fn, name, v) {
    if (typeof v !== "number" || !isFinite(v)) fail(fn, "'" + name + "' must be a finite number, got " + show(v));
    return v;
  }
  const isNum = (v) => typeof v === "number" && isFinite(v);
  // Slow path: only called when a fast check failed, to build the error message.
  function badNums(fn, names, vals) { for (let i = 0; i < vals.length; i++) num(fn, names[i], vals[i]); }
  function pos(fn, name, v) {
    num(fn, name, v);
    if (v < 0) fail(fn, "'" + name + "' must be >= 0, got " + v);
    return v;
  }
  function optsObj(fn, o) {
    if (o === undefined || o === null) return {};
    if (typeof o !== "object" || Array.isArray(o)) fail(fn, "last argument must be an options object like {stroke: 'red'}, got " + show(o));
    return o;
  }
  function point(fn, name, p) {
    if (Array.isArray(p) && p.length === 2) return [num(fn, name + "[0]", p[0]), num(fn, name + "[1]", p[1])];
    if (p && typeof p === "object" && "x" in p && "y" in p) return [num(fn, name + ".x", p.x), num(fn, name + ".y", p.y)];
    fail(fn, "'" + name + "' must be a point [x, y] or {x, y}, got " + show(p));
  }
  function points(fn, pts, min) {
    if (!Array.isArray(pts)) fail(fn, "expected an array of points [[x, y], ...], got " + show(pts));
    if (pts.length < min) fail(fn, "needs at least " + min + " points, got " + pts.length);
    const out = new Array(pts.length);
    for (let i = 0; i < pts.length; i++) {
      const p = pts[i];
      out[i] = (Array.isArray(p) && p.length === 2 && isNum(p[0]) && isNum(p[1])) ? p : point(fn, "points[" + i + "]", p);
    }
    return out;
  }
  function argCount(fn, args, n, sig) {
    if (args.length < n) fail(fn, "expected " + sig + ", got " + args.length + " argument(s)");
  }

  // ---------------------------------------------------------------- colors
  const NAMED = {
    black: "000000", white: "ffffff", gray: "808080", grey: "808080", silver: "c0c0c0", darkgray: "a9a9a9",
    darkgrey: "a9a9a9", lightgray: "d3d3d3", lightgrey: "d3d3d3", dimgray: "696969", gainsboro: "dcdcdc",
    whitesmoke: "f5f5f5", red: "ff0000", darkred: "8b0000", crimson: "dc143c", firebrick: "b22222",
    tomato: "ff6347", coral: "ff7f50", salmon: "fa8072", lightcoral: "f08080", orangered: "ff4500",
    orange: "ffa500", darkorange: "ff8c00", gold: "ffd700", yellow: "ffff00", khaki: "f0e68c",
    olive: "808000", yellowgreen: "9acd32", lime: "00ff00", limegreen: "32cd32", green: "008000",
    darkgreen: "006400", forestgreen: "228b22", seagreen: "2e8b57", mediumseagreen: "3cb371",
    lightgreen: "90ee90", palegreen: "98fb98", springgreen: "00ff7f", teal: "008080", darkcyan: "008b8b",
    cyan: "00ffff", aqua: "00ffff", turquoise: "40e0d0", lightblue: "add8e6", skyblue: "87ceeb",
    lightskyblue: "87cefa", deepskyblue: "00bfff", steelblue: "4682b4", dodgerblue: "1e90ff",
    cornflowerblue: "6495ed", royalblue: "4169e1", blue: "0000ff", mediumblue: "0000cd", darkblue: "00008b",
    navy: "000080", midnightblue: "191970", slateblue: "6a5acd", indigo: "4b0082", purple: "800080",
    darkviolet: "9400d3", blueviolet: "8a2be2", mediumpurple: "9370db", violet: "ee82ee", orchid: "da70d6",
    magenta: "ff00ff", fuchsia: "ff00ff", plum: "dda0dd", pink: "ffc0cb", hotpink: "ff69b4",
    deeppink: "ff1493", brown: "a52a2a", maroon: "800000", sienna: "a0522d", chocolate: "d2691e",
    peru: "cd853f", tan: "d2b48c", wheat: "f5deb3", beige: "f5f5dc", ivory: "fffff0", lavender: "e6e6fa",
    slategray: "708090", slategrey: "708090", lightslategray: "778899", darkslategray: "2f4f4f",
    darkslategrey: "2f4f4f", cadetblue: "5f9ea0", darkolivegreen: "556b2f", olivedrab: "6b8e23",
    goldenrod: "daa520", darkgoldenrod: "b8860b", rosybrown: "bc8f8f", indianred: "cd5c5c",
    mintcream: "f5fffa", aliceblue: "f0f8ff", honeydew: "f0fff0", linen: "faf0e6", snow: "fffafa",
  };
  const HEX = []; for (let i = 0; i < 256; i++) HEX.push((i < 16 ? "0" : "") + i.toString(16));
  const hex2 = (v) => HEX[v <= 0 ? 0 : v >= 255 ? 255 : Math.round(v)];
  const RE_HEX34 = /^#([0-9a-f]{3,4})$/, RE_HEX68 = /^#([0-9a-f]{6})([0-9a-f]{2})?$/;
  const colorCache = new Map();
  function hsl2rgb(h, s, l) {
    h = ((h % 360) + 360) % 360; s /= 100; l /= 100;
    const k = (n) => (n + h / 30) % 12, a = s * Math.min(l, 1 - l);
    const f = (n) => l - a * Math.max(-1, Math.min(k(n) - 3, Math.min(9 - k(n), 1)));
    return [255 * f(0), 255 * f(8), 255 * f(4)];
  }
  // "rgb(1, 2, 3)", "rgba(1,2,3,0.5)", "rgb(1 2 3 / 50%)", "hsl(200deg 50% 40%)", ... → [r,g,b,a] or null
  function fnColor(s) {
    const isRgb = s.startsWith("rgb"), isHsl = s.startsWith("hsl");
    if (!(isRgb || isHsl) || s.charCodeAt(s.length - 1) !== 41 /* ) */) return null;
    const open = s.indexOf("(");
    if (open !== 3 && !(open === 4 && s.charCodeAt(3) === 97 /* a */)) return null;
    const vals = [], pct = [];
    let i = open + 1, n = s.length - 1;
    while (i < n) {
      let c = s.charCodeAt(i);
      if (c === 32 || c === 44 || c === 47 || c === 9) { i++; continue; } // space , / tab
      let j = i;
      while (j < n) { c = s.charCodeAt(j); if (c === 32 || c === 44 || c === 47 || c === 9) break; j++; }
      let tok = s.slice(i, j), p = false;
      if (tok.endsWith("%")) { p = true; tok = tok.slice(0, -1); }
      else if (tok.endsWith("deg")) tok = tok.slice(0, -3);
      const v = Number(tok);
      if (tok === "" || !isFinite(v)) return null;
      vals.push(v); pct.push(p); i = j;
    }
    if (vals.length !== 3 && vals.length !== 4) return null;
    const a = vals.length === 4 ? (pct[3] ? vals[3] / 100 : vals[3]) : 1;
    if (isRgb) {
      const ch = (k) => (pct[k] ? vals[k] * 2.55 : vals[k]);
      return [ch(0), ch(1), ch(2), a];
    }
    const rgb = hsl2rgb(vals[0], vals[1], vals[2]);
    return [rgb[0], rgb[1], rgb[2], a];
  }
  // Returns [r, g, b, a] with r,g,b in 0..255 and a in 0..1, or null for "none".
  function parseColor(fn, name, c) {
    if (typeof c === "string") {
      let hit = colorCache.get(c);
      if (hit === undefined) { hit = parseColorRaw(fn, name, c); colorCache.set(c, hit); }
      return hit;
    }
    return parseColorRaw(fn, name, c);
  }
  function parseColorRaw(fn, name, c) {
    if (c === null || c === undefined || c === false || c === "none" || c === "transparent") return null;
    if (Array.isArray(c) && (c.length === 3 || c.length === 4)) {
      c.forEach((v, i) => num(fn, name + "[" + i + "]", v));
      return [c[0], c[1], c[2], c.length === 4 ? c[3] : 1];
    }
    if (typeof c !== "string") fail(fn, "'" + name + "' must be a color string like '#1f77b4', 'red', 'rgb(0,0,255)', 'hsl(200,80%,50%)' or null, got " + show(c));
    const s = c.trim().toLowerCase();
    let m;
    if (NAMED[s]) return parseColorRaw(fn, name, "#" + NAMED[s]);
    if ((m = RE_HEX34.exec(s))) {
      const h = m[1].split("").map((d) => parseInt(d + d, 16));
      return [h[0], h[1], h[2], h.length === 4 ? h[3] / 255 : 1];
    }
    if ((m = RE_HEX68.exec(s))) {
      const v = m[1];
      return [parseInt(v.slice(0, 2), 16), parseInt(v.slice(2, 4), 16), parseInt(v.slice(4, 6), 16), m[2] ? parseInt(m[2], 16) / 255 : 1];
    }
    // rgb()/hsl(): hand-written parser (regexes are slow in the wasm-hosted engine)
    const fc = fnColor(s);
    if (fc) return fc;
    fail(fn,"unknown color " + show(c) + " for '" + name + "' (use '#rrggbb', a CSS name, rgb(...), hsl(...) or null)");
  }
  function colorHex(rgba, opacity) {
    if (!rgba) return null;
    if (opacity === 1) {
      // parsed colors are cached and shared, so memoize the opaque hex on the array itself
      if (rgba._h === undefined) rgba._h = colorHexRaw(rgba, 1);
      return rgba._h;
    }
    return colorHexRaw(rgba, opacity);
  }
  function colorHexRaw(rgba, opacity) {
    const a = Math.max(0, Math.min(1, rgba[3] * opacity));
    if (a === 0) return null;
    return "#" + hex2(rgba[0]) + hex2(rgba[1]) + hex2(rgba[2]) + hex2(a * 255);
  }

  // ---------------------------------------------------------------- gradients
  // A gradient is an opaque, frozen object made by linearGradient()/radialGradient(); it can be used
  // wherever a color is accepted for `fill` or `stroke`. Positions are relative to the bounding box of
  // the shape (0..1, y up), like Typst gradients on shapes.
  const GRAD = "__jsdrawGradient";
  function gradStops(fn, stops) {
    if (!Array.isArray(stops) || stops.length < 2)
      fail(fn, "expected an array of at least 2 colors, e.g. [\"red\", \"blue\"] or [[\"red\", 0], [\"blue\", 1]], got " + show(stops));
    const isPair = (v) => Array.isArray(v) && v.length === 2 && typeof v[1] === "number";
    const pairs = stops.every(isPair);
    if (!pairs && stops.some(isPair)) fail(fn, "give either only colors or only [color, offset] pairs, not a mix");
    const out = stops.map((st, i) => {
      const c = parseColor(fn, "stops[" + i + "]", pairs ? st[0] : st);
      if (!c) fail(fn, "stops[" + i + "] must be a color, got " + show(pairs ? st[0] : st));
      const t = pairs ? st[1] : i / (stops.length - 1);
      if (!isFinite(t) || t < 0 || t > 1) fail(fn, "stop offsets must be between 0 and 1, got " + show(t));
      return [c, t];
    });
    for (let i = 1; i < out.length; i++)
      if (out[i][1] < out[i - 1][1]) fail(fn, "stop offsets must be increasing, got " + out[i - 1][1] + " then " + out[i][1]);
    return out;
  }
  API.linearGradient = function linearGradient(stops, o) {
    o = optsObj("linearGradient", o);
    for (const k in o) if (k !== "angle") fail("linearGradient", "unknown option " + show(k) + "; valid options: angle");
    const angle = o.angle === undefined ? 0 : num("linearGradient", "angle", o.angle);
    return Object.freeze({ [GRAD]: true, type: "linear", stops: gradStops("linearGradient", stops), angle });
  };
  API.radialGradient = function radialGradient(stops, o) {
    o = optsObj("radialGradient", o);
    for (const k in o) if (k !== "center" && k !== "radius") fail("radialGradient", "unknown option " + show(k) + "; valid options: center, radius");
    const c = o.center === undefined ? [0.5, 0.5] : point("radialGradient", "center", o.center);
    const rad = o.radius === undefined ? 0.5 : pos("radialGradient", "radius", o.radius);
    if (rad === 0) fail("radialGradient", "radius must be > 0");
    return Object.freeze({ [GRAD]: true, type: "radial", stops: gradStops("radialGradient", stops), cx: c[0], cy: c[1], r: rad });
  };
  function parsePaint(fn, name, v) {
    if (v !== null && typeof v === "object" && v[GRAD] === true) return v;
    return parseColor(fn, name, v);
  }
  // Output form: "#rrggbbaa" | null | { type: "linear", stops: [["#rrggbbaa", t]..], angle }
  //                                   | { type: "radial", stops, cx, cy, r }
  function paintOut(p, opacity) {
    if (!p) return null;
    if (p[GRAD] !== true) return colorHex(p, opacity);
    const stops = p.stops.map(([c, t]) => [colorHexRaw(c, opacity) || "#" + hex2(c[0]) + hex2(c[1]) + hex2(c[2]) + "00", R(t)]);
    return p.type === "linear" ? { type: "linear", stops, angle: R(p.angle) }
      : { type: "radial", stops, cx: R(p.cx), cy: R(p.cy), r: R(p.r) };
  }

  // ---------------------------------------------------------------- style
  const DASHES = ["solid", "dotted", "densely-dotted", "loosely-dotted", "dashed", "densely-dashed",
    "loosely-dashed", "dash-dotted", "densely-dash-dotted", "loosely-dash-dotted"];
  const STYLE_KEYS = ["stroke", "width", "fill", "dash", "opacity", "strokeOpacity", "fillOpacity", "cap", "join", "fillRule"];
  // Raw (unresolved) style values; colors are kept parsed.
  function checkStyle(fn, o, base, extra) {
    const st = { stroke: base.stroke, width: base.width, fill: base.fill, dash: base.dash, opacity: base.opacity,
      strokeOpacity: base.strokeOpacity, fillOpacity: base.fillOpacity, cap: base.cap, join: base.join, fillRule: base.fillRule };
    for (const k in o) {
      const v = o[k];
      switch (k) {
        case "stroke": st.stroke = parsePaint(fn, "stroke", v); break;
        case "fill": st.fill = parsePaint(fn, "fill", v); break;
        case "width": st.width = pos(fn, "width", v); break;
        case "opacity": case "strokeOpacity": case "fillOpacity":
          num(fn, k, v); if (v < 0 || v > 1) fail(fn, "'" + k + "' must be between 0 and 1, got " + v);
          st[k] = v; break;
        case "dash":
          if (v === null || v === undefined || v === false || v === "solid") st.dash = null;
          else if (typeof v === "string") {
            if (DASHES.indexOf(v) < 0) fail(fn, "unknown dash " + show(v) + "; use one of " + DASHES.join(", ") + " or an array of lengths in pt like [4, 2]");
            st.dash = v;
          } else if (Array.isArray(v) && v.length > 0) { v.forEach((d, i) => pos(fn, "dash[" + i + "]", d)); st.dash = v.slice(); }
          else fail(fn, "'dash' must be a name like 'dashed' or an array like [4, 2], got " + show(v));
          break;
        case "cap":
          if (["butt", "round", "square"].indexOf(v) < 0) fail(fn, "'cap' must be 'butt', 'round' or 'square', got " + show(v));
          st.cap = v; break;
        case "join":
          if (["miter", "round", "bevel"].indexOf(v) < 0) fail(fn, "'join' must be 'miter', 'round' or 'bevel', got " + show(v));
          st.join = v; break;
        case "fillRule":
          if (["nonzero", "evenodd"].indexOf(v) < 0) fail(fn, "'fillRule' must be 'nonzero' or 'evenodd', got " + show(v));
          st.fillRule = v; break;
        default:
          if (!(extra && extra.indexOf(k) >= 0))
            fail(fn, "unknown option " + show(k) + "; valid options: " + STYLE_KEYS.concat(extra || []).join(", "));
      }
    }
    return st;
  }
  const DEFAULT_STYLE = { stroke: [0, 0, 0, 1], width: 1, fill: null, dash: null, opacity: 1,
    strokeOpacity: 1, fillOpacity: 1, cap: "butt", join: "miter", fillRule: "nonzero" };
  const styleTable = [], styleIndex = new Map();
  function styleRef(st) {
    const out = {
      stroke: paintOut(st.stroke, st.opacity * st.strokeOpacity),
      width: st.width,
      dash: st.dash,
      cap: st.cap,
      join: st.join,
      fill: paintOut(st.fill, st.opacity * st.fillOpacity),
      rule: st.fillRule,
    };
    if (out.width === 0) out.stroke = null;
    const pk = (v) => (v !== null && typeof v === "object" ? JSON.stringify(v) : v);
    const key = pk(out.stroke) + "|" + out.width + "|" + (Array.isArray(out.dash) ? out.dash.join(",") : out.dash) + "|" + out.cap + "|" + out.join + "|" + pk(out.fill) + "|" + out.rule;
    let i = styleIndex.get(key);
    if (i === undefined) { i = styleTable.length; styleTable.push(out); styleIndex.set(key, i); }
    return i;
  }

  // ---------------------------------------------------------------- state & transforms
  // matrix [a, b, c, d, e, f]: x' = a x + c y + e, y' = b x + d y + f
  let state = { m: [1, 0, 0, 1, 0, 0], style: Object.assign({}, DEFAULT_STYLE) };
  const stack = [];
  const mul = (m, n) => [
    m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1],
    m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
    m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5],
  ];
  const EPS = 1e-9;
  const R = (v) => { const r = Math.round(v * 1e5) / 1e5; return r === 0 ? 0 : r; };
  function tx(x, y) { const m = state.m; return [m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]]; }
  const isAxisAligned = (m) => Math.abs(m[1]) < EPS && Math.abs(m[2]) < EPS;
  const isSimilarity = (m) => Math.abs(m[0] - m[3]) < EPS && Math.abs(m[1] + m[2]) < EPS && (Math.abs(m[0]) + Math.abs(m[1])) > EPS;

  // ---------------------------------------------------------------- bbox
  let bx0 = Infinity, by0 = Infinity, bx1 = -Infinity, by1 = -Infinity;
  function grow(x, y) { if (x < bx0) bx0 = x; if (x > bx1) bx1 = x; if (y < by0) by0 = y; if (y > by1) by1 = y; }
  function growCubic(p0, p1, p2, p3) {
    grow(p0[0], p0[1]); grow(p3[0], p3[1]);
    for (let k = 0; k < 2; k++) {
      const a = -p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k], b = 2 * (p0[k] - 2 * p1[k] + p2[k]), c = p1[k] - p0[k];
      const ts = [];
      if (Math.abs(a) < 1e-12) { if (Math.abs(b) > 1e-12) ts.push(-c / b); }
      else { const d = b * b - 4 * a * c; if (d >= 0) { const q = Math.sqrt(d); ts.push((-b + q) / (2 * a), (-b - q) / (2 * a)); } }
      for (const t of ts) if (t > 0 && t < 1) {
        const u = 1 - t;
        grow(u * u * u * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t * t * t * p3[0],
          u * u * u * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t * t * t * p3[1]);
      }
    }
  }
  const q2c = (p0, c, p1) => [p0, [p0[0] + (2 / 3) * (c[0] - p0[0]), p0[1] + (2 / 3) * (c[1] - p0[1])],
    [p1[0] + (2 / 3) * (c[0] - p1[0]), p1[1] + (2 / 3) * (c[1] - p1[1])], p1];

  // ---------------------------------------------------------------- output
  const cmds = [], labels = [], logs = [];
  // Source lines (opt-in, for editors that jump from a shape to its code): for every command and
  // label, the line of figure.js that drew it. "outer" = the outermost call in the figure code
  // (e.g. the call of a helper function), "inner" = the innermost one (inside the helper).
  const LINES = OPTS.lines === "outer" || OPTS.lines === "inner" ? OPTS.lines : null;
  const cmdLines = [], labelLines = [];
  function srcLine() {
    const st = String(new Error().stack || "");
    let first = 0, last = 0, i = 0;
    for (;;) {
      i = st.indexOf("figure.js:", i);
      if (i < 0) break;
      i += 10;
      let j = i, n = 0;
      while (j < st.length) { const c = st.charCodeAt(j); if (c < 48 || c > 57) break; n = n * 10 + (c - 48); j++; }
      if (j > i) { if (!first) first = n; last = n; }
      i = j;
    }
    return LINES === "inner" ? first : last;
  }
  function emit(cmd) { cmds.push(cmd); if (LINES) cmdLines.push(srcLine()); return cmd; }
  let baseStyleIdx = -1; // cached style index of state.style (reset when the style state changes)
  function currentStyle(fn, o, extra) {
    for (const k in o) return styleRef(checkStyle(fn, o, state.style, extra));
    if (baseStyleIdx < 0) baseStyleIdx = styleRef(state.style);
    return baseStyleIdx;
  }
  const RP = (p) => [R(p[0]), R(p[1])];

  // Unit-space arc → array of cubic segments (each [p0, c1, c2, p3]) in local coords.
  function arcCubics(cx, cy, rx, ry, a0, a1) {
    const out = [], total = a1 - a0, n = Math.max(1, Math.ceil(Math.abs(total) / 90 - 1e-9));
    const step = (total / n) * Math.PI / 180, k = (4 / 3) * Math.tan(step / 4);
    let t = a0 * Math.PI / 180;
    for (let i = 0; i < n; i++, t += step) {
      const c0 = Math.cos(t), s0 = Math.sin(t), c1 = Math.cos(t + step), s1 = Math.sin(t + step);
      out.push([[cx + rx * c0, cy + ry * s0], [cx + rx * (c0 - k * s0), cy + ry * (s0 + k * c0)],
        [cx + rx * (c1 + k * s1), cy + ry * (s1 - k * c1)], [cx + rx * c1, cy + ry * s1]]);
    }
    return out;
  }
  function cubicsToPath(s, cubics, closed, extraStart, extraEnd) {
    // cubics in WORLD coords; optional straight segments before/after (for pie)
    const start = extraStart || cubics[0][0];
    const sub = [closed ? 1 : 0, R(start[0]), R(start[1])];
    if (extraStart) { sub.push("L", R(cubics[0][0][0]), R(cubics[0][0][1])); grow(extraStart[0], extraStart[1]); }
    for (const c of cubics) { sub.push("C", R(c[1][0]), R(c[1][1]), R(c[2][0]), R(c[2][1]), R(c[3][0]), R(c[3][1])); growCubic(c[0], c[1], c[2], c[3]); }
    if (extraEnd) sub.push("L", R(extraEnd[0]), R(extraEnd[1]));
    return emit(["P", s, [sub]]);
  }
  const worldCubics = (cs) => cs.map((c) => c.map((p) => tx(p[0], p[1])));

  // ---------------------------------------------------------------- primitives

  API.line = function line(x1, y1, x2, y2, o) {
    argCount("line", arguments, 4, "line(x1, y1, x2, y2, opts?)");
    if (!(isNum(x1) && isNum(y1) && isNum(x2) && isNum(y2))) badNums("line", ["x1", "y1", "x2", "y2"], [x1, y1, x2, y2]);
    const s = currentStyle("line", optsObj("line", o));
    const a = tx(x1, y1), b = tx(x2, y2); grow(a[0], a[1]); grow(b[0], b[1]);
    emit(["L", s, 0, R(a[0]), R(a[1]), R(b[0]), R(b[1])]);
  };
  function poly(fn, pts, o, close) {
    const p = points(fn, pts, 2), n = p.length;
    const s = currentStyle(fn, optsObj(fn, o));
    const w = ["L", s, close ? 1 : 0];
    for (let i = 0; i < n; i++) { const q = tx(p[i][0], p[i][1]); grow(q[0], q[1]); w.push(R(q[0]), R(q[1])); }
    emit(w);
  }
  API.polyline = function polyline(pts, o) { poly("polyline", pts, o, false); };
  API.polygon = function polygon(pts, o) { poly("polygon", pts, o, true); };

  API.rect = function rect(x, y, w, h, o) {
    argCount("rect", arguments, 4, "rect(x, y, width, height, opts?) with (x, y) the bottom-left corner");
    num("rect", "x", x); num("rect", "y", y); num("rect", "width", w); num("rect", "height", h);
    const s = currentStyle("rect", optsObj("rect", o));
    const c = [tx(x, y), tx(x + w, y), tx(x + w, y + h), tx(x, y + h)];
    for (let i = 0; i < 4; i++) grow(c[i][0], c[i][1]);
    if (isAxisAligned(state.m)) {
      emit(["R", s, R(Math.min(c[0][0], c[2][0])), R(Math.min(c[0][1], c[2][1])), R(Math.max(c[0][0], c[2][0])), R(Math.max(c[0][1], c[2][1]))]);
    } else emit(["L", s, 1, R(c[0][0]), R(c[0][1]), R(c[1][0]), R(c[1][1]), R(c[2][0]), R(c[2][1]), R(c[3][0]), R(c[3][1])]);
  };

  function ellipseImpl(fn, cx, cy, rx, ry, o) {
    const s = currentStyle(fn, optsObj(fn, o));
    const m = state.m;
    if (isAxisAligned(m)) {
      const c = tx(cx, cy), wx = Math.abs(rx * m[0]), wy = Math.abs(ry * m[3]);
      grow(c[0] - wx, c[1] - wy); grow(c[0] + wx, c[1] + wy);
      return emit(["E", s, R(c[0]), R(c[1]), R(wx), R(wy)]);
    }
    if (rx === ry && isSimilarity(m)) {
      const c = tx(cx, cy), r = rx * Math.hypot(m[0], m[1]);
      grow(c[0] - r, c[1] - r); grow(c[0] + r, c[1] + r);
      return emit(["E", s, R(c[0]), R(c[1]), R(r), R(r)]);
    }
    const cs = worldCubics(arcCubics(cx, cy, rx, ry, 0, 360));
    return cubicsToPath(s, cs, true);
  }
  API.circle = function circle(cx, cy, r, o) {
    argCount("circle", arguments, 3, "circle(cx, cy, r, opts?)");
    num("circle", "cx", cx); num("circle", "cy", cy); pos("circle", "r", r);
    ellipseImpl("circle", cx, cy, r, r, o);
  };
  API.ellipse = function ellipse(cx, cy, rx, ry, o) {
    argCount("ellipse", arguments, 4, "ellipse(cx, cy, rx, ry, opts?)");
    num("ellipse", "cx", cx); num("ellipse", "cy", cy); pos("ellipse", "rx", rx); pos("ellipse", "ry", ry);
    ellipseImpl("ellipse", cx, cy, rx, ry, o);
  };

  API.arc = function arc(cx, cy, r, start, end, o) {
    argCount("arc", arguments, 5, "arc(cx, cy, r, startDeg, endDeg, opts?)");
    num("arc", "cx", cx); num("arc", "cy", cy); pos("arc", "r", r); num("arc", "startDeg", start); num("arc", "endDeg", end);
    o = optsObj("arc", o);
    const mode = o.mode === undefined ? "open" : o.mode;
    if (["open", "pie", "chord"].indexOf(mode) < 0) fail("arc", "'mode' must be 'open', 'pie' or 'chord', got " + show(mode));
    if (end === start) fail("arc", "startDeg and endDeg are equal (" + start + "): the arc would be empty");
    if (Math.abs(end - start) > 360) fail("arc", "the arc spans more than 360 degrees (" + start + " to " + end + ")");
    const s = currentStyle("arc", o, ["mode"]);
    const m = state.m;
    const cs = worldCubics(arcCubics(cx, cy, r, r, start, end));
    if (isSimilarity(m)) {
      const rot = Math.atan2(m[1], m[0]) * 180 / Math.PI, k = Math.hypot(m[0], m[1]), c = tx(cx, cy);
      cs.forEach((q) => growCubic(q[0], q[1], q[2], q[3]));
      if (mode === "pie") grow(c[0], c[1]);
      return emit(["A", s, R(c[0]), R(c[1]), R(r * k), R(start + rot), R(end - start), mode]);
    }
    const c = tx(cx, cy);
    if (mode === "pie") return cubicsToPath(s, cs, true, c, null);
    return cubicsToPath(s, cs, mode === "chord");
  };

  API.bezier = function bezier() {
    const a = Array.prototype.slice.call(arguments);
    let o;
    if (a.length === 7 || a.length === 9) o = a.pop();
    if (a.length !== 6 && a.length !== 8)
      fail("bezier", "expected bezier(x0,y0, cx,cy, x1,y1, opts?) (quadratic) or bezier(x0,y0, c1x,c1y, c2x,c2y, x1,y1, opts?) (cubic), got " + arguments.length + " argument(s)");
    for (let i = 0; i < a.length; i++) if (!isNum(a[i])) num("bezier", "argument " + (i + 1), a[i]);
    const s = currentStyle("bezier", optsObj("bezier", o));
    const p = []; for (let i = 0; i < a.length; i += 2) p.push(tx(a[i], a[i + 1]));
    if (p.length === 3) { const c = q2c(p[0], p[1], p[2]); growCubic(c[0], c[1], c[2], c[3]); }
    else growCubic(p[0], p[1], p[2], p[3]);
    const w = ["B", s]; for (let i = 0; i < p.length; i++) w.push(R(p[i][0]), R(p[i][1]));
    emit(w);
  };

  API.path = function path(o) {
    const s = currentStyle("path", optsObj("path", o));
    const subs = [];
    emit(["P", s, subs]);
    let cur = null, sub = null, startPt = null;
    const need = (fn) => { if (!cur) fail("path." + fn, "call moveTo(x, y) first"); };
    const b = {
      moveTo(x, y) {
        num("path.moveTo", "x", x); num("path.moveTo", "y", y);
        cur = tx(x, y); startPt = cur; grow(cur[0], cur[1]);
        sub = [0, R(cur[0]), R(cur[1])]; subs.push(sub); return b;
      },
      lineTo(x, y) {
        need("lineTo"); num("path.lineTo", "x", x); num("path.lineTo", "y", y);
        cur = tx(x, y); grow(cur[0], cur[1]); sub.push("L", R(cur[0]), R(cur[1])); return b;
      },
      quadTo(cx, cy, x, y) {
        need("quadTo"); if (!(isNum(cx) && isNum(cy) && isNum(x) && isNum(y))) badNums("path.quadTo", ["cx", "cy", "x", "y"], [cx, cy, x, y]);
        const c = tx(cx, cy), p = tx(x, y), q = q2c(cur, c, p); growCubic(q[0], q[1], q[2], q[3]);
        sub.push("Q", R(c[0]), R(c[1]), R(p[0]), R(p[1])); cur = p; return b;
      },
      curveTo(c1x, c1y, c2x, c2y, x, y) {
        need("curveTo"); if (!(isNum(c1x) && isNum(c1y) && isNum(c2x) && isNum(c2y) && isNum(x) && isNum(y))) badNums("path.curveTo", ["c1x", "c1y", "c2x", "c2y", "x", "y"], [c1x, c1y, c2x, c2y, x, y]);
        const c1 = tx(c1x, c1y), c2 = tx(c2x, c2y), p = tx(x, y); growCubic(cur, c1, c2, p);
        sub.push("C", R(c1[0]), R(c1[1]), R(c2[0]), R(c2[1]), R(p[0]), R(p[1])); cur = p; return b;
      },
      arc(cx, cy, r, start, end) {
        if (!(isNum(cx) && isNum(cy) && isNum(start) && isNum(end))) badNums("path.arc", ["cx", "cy", "startDeg", "endDeg"], [cx, cy, start, end]); pos("path.arc", "r", r);
        const cs = worldCubics(arcCubics(cx, cy, r, r, start, end));
        if (!cur) b.moveTo(cx + r * Math.cos(start * Math.PI / 180), cy + r * Math.sin(start * Math.PI / 180));
        else { cur = cs[0][0]; grow(cur[0], cur[1]); sub.push("L", R(cur[0]), R(cur[1])); }
        for (const c of cs) { growCubic(c[0], c[1], c[2], c[3]); sub.push("C", R(c[1][0]), R(c[1][1]), R(c[2][0]), R(c[2][1]), R(c[3][0]), R(c[3][1])); }
        cur = cs[cs.length - 1][3]; return b;
      },
      close() {
        need("close"); sub[0] = 1; cur = startPt; return b;
      },
    };
    return b;
  };

  // ---------------------------------------------------------------- labels
  const ANCHORS = { center: "center", c: "center", north: "north", n: "north", south: "south", s: "south",
    east: "east", e: "east", west: "west", w: "west", "north-east": "north-east", ne: "north-east",
    "north-west": "north-west", nw: "north-west", "south-east": "south-east", se: "south-east",
    "south-west": "south-west", sw: "south-west", base: "base", mid: "mid",
    // placement words (where the label goes relative to the point)
    above: "south", below: "north", left: "east", right: "west",
    "above-left": "south-east", "above-right": "south-west", "below-left": "north-east", "below-right": "north-west" };
  const LABEL_KEYS = ["anchor", "size", "color", "angle"];
  // Catch the most common markup mistakes here, so the error points at the user's JS line
  // (Typst's own eval errors cannot be caught and would point inside jsdraw).
  function checkMarkup(t) {
    let dollars = 0, depth = 0;
    for (let i = 0; i < t.length; i++) {
      const c = t.charCodeAt(i);
      if (c === 92 /* \ */) { i++; continue; }
      if (c === 36 /* $ */) dollars++;
      else if (dollars % 2 === 1) {   // inside math: (), [], {} must balance
        if (c === 40 || c === 91 || c === 123) depth++;
        else if (c === 41 || c === 93 || c === 125) depth--;
        if (depth < 0) fail("label", "unbalanced bracket in the math of " + show(t));
      }
    }
    if (dollars % 2 === 1) fail("label", "unbalanced $ in " + show(t) + " (math must be written as $...$; use \\\\$ for a literal dollar)");
    if (depth !== 0) fail("label", "unbalanced bracket in the math of " + show(t));
  }
  API.label = function label(text, x, y, o) {
    argCount("label", arguments, 3, "label(typstMarkup, x, y, opts?)");
    if (typeof text === "number") text = String(text);
    if (typeof text !== "string") fail("label", "the first argument must be a string of Typst markup like '$theta_1$', got " + show(text));
    checkMarkup(text);
    num("label", "x", x); num("label", "y", y);
    o = optsObj("label", o);
    for (const k in o) if (LABEL_KEYS.indexOf(k) < 0) fail("label", "unknown option " + show(k) + "; valid options: " + LABEL_KEYS.join(", "));
    const an = o.anchor === undefined ? "center" : o.anchor;
    if (!ANCHORS[an]) fail("label", "unknown anchor " + show(an) + "; use one of " + Object.keys(ANCHORS).join(", "));
    let size = null;
    if (o.size !== undefined && o.size !== null) size = pos("label", "size", o.size);
    const col = o.color === undefined ? null : parseColor("label", "color", o.color);
    const angle = o.angle === undefined ? 0 : num("label", "angle", o.angle);
    const p = tx(x, y);
    labels.push([text, R(p[0]), R(p[1]), ANCHORS[an], size, colorHex(col, 1), R(angle)]);
    if (LINES) labelLines.push(srcLine());
  };

  // ---------------------------------------------------------------- state API
  // state.m and state.style are never mutated in place (always replaced), so push stores references.
  API.push = function push() { stack.push({ m: state.m, style: state.style, idx: baseStyleIdx }); };
  API.pop = function pop() {
    if (stack.length === 0) fail("pop", "pop() without a matching push()");
    const top = stack.pop();
    state = { m: top.m, style: top.style }; baseStyleIdx = top.idx;
  };
  API.group = function group(fn) {
    if (typeof fn !== "function") fail("group", "expected a function, e.g. group(() => { rotate(30); ... })");
    API.push(); try { fn(); } finally { API.pop(); }
  };
  API.translate = function translate(x, y) {
    num("translate", "x", x); num("translate", "y", y === undefined ? 0 : y);
    state.m = mul(state.m, [1, 0, 0, 1, x, y || 0]);
  };
  API.rotate = function rotate(deg, cx, cy) {
    num("rotate", "degrees", deg);
    const t = deg * Math.PI / 180, c = Math.cos(t), s = Math.sin(t);
    if (cx !== undefined) { num("rotate", "cx", cx); num("rotate", "cy", cy); state.m = mul(state.m, [1, 0, 0, 1, cx, cy]); }
    state.m = mul(state.m, [c, s, -s, c, 0, 0]);
    if (cx !== undefined) state.m = mul(state.m, [1, 0, 0, 1, -cx, -cy]);
  };
  API.scale = function scale(sx, sy) {
    num("scale", "sx", sx); if (sy !== undefined) num("scale", "sy", sy); else sy = sx;
    if (sx === 0 || sy === 0) fail("scale", "scale factors must be non-zero");
    state.m = mul(state.m, [sx, 0, 0, sy, 0, 0]);
  };
  API.style = function style(o) {
    if (o === null || typeof o !== "object" || Array.isArray(o)) fail("style", "expected an options object like {stroke: 'blue', width: 0.5}, got " + show(o));
    for (const k of Object.keys(o)) if (STYLE_KEYS.indexOf(k) < 0) fail("style", "unknown style key " + show(k) + "; valid keys: " + STYLE_KEYS.join(", "));
    state.style = checkStyle("style", o, state.style); baseStyleIdx = -1;
  };

  // ---------------------------------------------------------------- helpers
  API.rad = (d) => d * Math.PI / 180;
  API.deg = (r) => r * 180 / Math.PI;
  API.lerp = (a, b, t) => a + (b - a) * t;
  API.clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
  API.range = function range(a, b, step) {
    if (b === undefined) { b = a; a = 0; }
    step = step === undefined ? 1 : step;
    num("range", "start", a); num("range", "end", b); num("range", "step", step);
    if (step === 0) fail("range", "step must be non-zero");
    const out = []; for (let v = a; step > 0 ? v < b - 1e-12 : v > b + 1e-12; v += step) out.push(v); return out;
  };
  API.linspace = function linspace(a, b, n) {
    num("linspace", "start", a); num("linspace", "end", b); num("linspace", "n", n);
    if (n < 2 || n !== Math.floor(n)) fail("linspace", "n must be an integer >= 2, got " + n);
    const out = []; for (let i = 0; i < n; i++) out.push(a + (b - a) * i / (n - 1)); return out;
  };

  // ---------------------------------------------------------------- determinism
  function hashSeed(v) {
    if (typeof v === "number" && isFinite(v)) return (Math.floor(v) >>> 0) ^ 0x9e3779b9;
    const s = String(v); let h = 2166136261;
    for (let i = 0; i < s.length; i++) { h ^= s.charCodeAt(i); h = Math.imul(h, 16777619); }
    return h >>> 0;
  }
  let rs = hashSeed(OPTS.seed === undefined || OPTS.seed === null ? 1 : OPTS.seed);
  function mulberry32() {
    rs = (rs + 0x6d2b79f5) | 0;
    let t = Math.imul(rs ^ (rs >>> 15), 1 | rs);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  Math.random = mulberry32;
  API.random = function random(a, b) {
    if (a === undefined) return mulberry32();
    if (b === undefined) { b = a; a = 0; }
    return a + (b - a) * mulberry32();
  };
  const noTime = function () { throw new Error("Date is not available in jsdraw: figures must be deterministic (no real time)"); };
  noTime.now = noTime; noTime.UTC = noTime; noTime.parse = noTime;
  G.Date = noTime;
  try { delete G.performance; } catch (e) { /* ignore */ }

  API.console = {
    log() { logs.push(Array.prototype.map.call(arguments, (v) => (typeof v === "string" ? v : show(v))).join(" ")); },
  };
  API.console.warn = API.console.log; API.console.error = API.console.log; API.console.info = API.console.log;

  for (const k of Object.keys(API)) G[k] = API[k];

  // ---------------------------------------------------------------- finish
  G.__jsdraw_finish = function () {
    const out = [], outLines = [];
    for (let k = 0; k < cmds.length; k++) {
      const c = cmds[k];
      if (c[0] === "P") {
        c[2] = c[2].filter((sb) => sb.length > 3);
        if (c[2].length === 0) continue;
      }
      out.push(c);
      if (LINES) outLines.push(cmdLines[k]);
    }
    const has = bx0 <= bx1;
    const res = { v: 2, styles: styleTable, cmds: out, labels, bbox: has ? [R(bx0), R(by0), R(bx1), R(by1)] : null,
      count: out.length + labels.length, logs };
    if (LINES) { res.lines = outLines; res.label_lines = labelLines; }
    return res;
  };
})(globalThis);
