// Shared helpers for both backends: style conversion, labels, input conversion.

/// Convert a Typst value to something JSON-encodable for the JS `input` global.
#let to-js(v, path: "data") = {
  let t = type(v)
  if v == none or t in (bool, int, float, str) { return v }
  if t == array { return v.enumerate().map(((i, x)) => to-js(x, path: path + ".at(" + str(i) + ")")) }
  if t == dictionary {
    let out = (:)
    for (k, x) in v { out.insert(k, to-js(x, path: path + "." + k)) }
    return out
  }
  if t == length {
    assert(v.em == 0, message: "jsdraw: " + path + " is a length relative to the font (em); use an absolute length")
    return v.abs.pt()
  }
  if t == angle { return v.deg() }
  if t == ratio { return v / 100% }
  if t == decimal { return float(v) }
  if t == color { return v.to-hex() }
  panic("jsdraw: " + path + " has type " + str(t) + ", which cannot be passed to JavaScript (use numbers, strings, booleans, arrays, dictionaries, lengths, angles or colors)")
}

/// Typst stroke dictionary for a jsdraw style, or none.
#let stroke-of(s) = {
  if s.stroke == none { return none }
  let dash = if s.dash == none { "solid" } else if type(s.dash) == str { s.dash } else {
    (array: s.dash.map(d => d * 1pt), phase: 0pt)
  }
  (paint: rgb(s.stroke), thickness: s.width * 1pt, dash: dash, cap: s.cap, join: s.join)
}

#let fill-of(s) = if s.fill == none { none } else { rgb(s.fill) }

/// Evaluated label body: Typst markup → content, with size and color applied.
/// `l` = (text, x, y, anchor, size, color, angle)
#let label-body(l, scope) = {
  let (txt, _, _, _, size, color, _) = l
  let body = eval(txt, mode: "markup", scope: scope)
  let args = (:)
  if size != none { args.insert("size", size * 1pt) }
  if color != none { args.insert("fill", rgb(color)) }
  if args.len() > 0 { text(..args, body) } else { body }
}

/// Draw all labels with CeTZ `content` (shared by both backends so they match exactly).
#let draw-labels(cetz, labels, scope) = {
  for l in labels {
    cetz.draw.content((l.at(1), l.at(2)), label-body(l, scope), anchor: l.at(3), angle: l.at(6) * 1deg)
  }
}
