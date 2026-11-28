// SVG backend: the whole geometry becomes ONE SVG image (fast for thousands of primitives);
// labels stay native Typst content.
//
// To guarantee the same size and label placement as the CeTZ backend, the image and the labels
// are laid out by a tiny CeTZ canvas (1 image + N labels): the image is placed exactly on the
// geometry bounding box computed by the shim (same exact-extrema rule CeTZ uses), and labels go
// through the very same `content` call as in the CeTZ backend. Strokes may overflow the bounding
// box (as in CeTZ), so the SVG has a margin and the image is shifted back by it.
#import "@preview/cetz:0.5.3"
#import "common.typ": draw-labels

#let _n(v) = str(calc.round(v, digits: 3)).replace("\u{2212}", "-")  // Typst prints U+2212 for negatives

// Dash pattern of a style as numbers in pt, or none.
#let _dash-pt(s) = {
  if s.dash == none { return none }
  let arr = if type(s.dash) == str { stroke(dash: s.dash).dash.array } else { s.dash.map(v => v * 1pt) }
  arr.map(v => if v == "dot" { s.width } else { v.pt() })
}

// SVG presentation attributes for one jsdraw style.
#let _attrs(s) = {
  let out = ()
  if s.stroke == none {
    out.push("stroke=\"none\"")
  } else {
    let a = rgb(s.stroke).components().at(3) / 100%
    out.push("stroke=\"" + s.stroke.slice(0, 7) + "\"")
    if a < 1 { out.push("stroke-opacity=\"" + _n(a) + "\"") }
    out.push("stroke-width=\"" + _n(s.width) + "\"")
    out.push("stroke-linecap=\"" + s.cap + "\" stroke-linejoin=\"" + s.join + "\" stroke-miterlimit=\"4\"")
    let d = _dash-pt(s)
    if d != none { out.push("stroke-dasharray=\"" + d.map(_n).join(" ") + "\"") }
  }
  if s.fill == none {
    out.push("fill=\"none\"")
  } else {
    let a = rgb(s.fill).components().at(3) / 100%
    out.push("fill=\"" + s.fill.slice(0, 7) + "\"")
    if a < 1 { out.push("fill-opacity=\"" + _n(a) + "\"") }
    out.push("fill-rule=\"" + (if s.rule == "evenodd" { "evenodd" } else { "nonzero" }) + "\"")
  }
  out.join(" ")
}

/// Build the SVG source of the geometry.
/// Returns (svg: str, margin: float (pt), width: float (pt), height: float (pt)).
#let geometry-svg(fig, u) = {
  let (bx0, by0, bx1, by1) = fig.bbox
  // margin for strokes overflowing the bbox (miter joins can reach 4 × half width)
  let m = 1.0
  for s in fig.styles {
    if s.stroke != none { m = calc.max(m, s.width / 2 * (if s.join == "miter" { 4 } else { 1.5 }) + 1) }
  }
  let X(x) = _n((x - bx0) * u + m)
  let Y(y) = _n((by1 - y) * u + m)
  let P(p) = X(p.at(0)) + "," + Y(p.at(1))
  let W = (bx1 - bx0) * u + 2 * m
  let H = (by1 - by0) * u + 2 * m

  let parts = ("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"" + _n(W) + "pt\" height=\"" + _n(H)
    + "pt\" viewBox=\"0 0 " + _n(W) + " " + _n(H) + "\">",)
  let attrs = fig.styles.map(_attrs)
  let cur-style = none
  for c in fig.cmds {
    let k = c.at(0)
    let si = c.at(1)
    if si != cur-style {
      if cur-style != none { parts.push("</g>") }
      parts.push("<g " + attrs.at(si) + ">")
      cur-style = si
    }
    if k == "L" {
      let tag = if c.at(2) == 1 { "polygon" } else { "polyline" }
      parts.push("<" + tag + " points=\"" + c.slice(3).chunks(2).map(P).join(" ") + "\"/>")
    } else if k == "R" {
      // same vertex order as CeTZ (top-left, bottom-left, bottom-right, top-right), so dashes match
      let (_, _, x0, y0, x1, y1) = c
      parts.push("<path d=\"M" + P((x0, y1)) + "L" + P((x0, y0)) + "L" + P((x1, y0)) + "L" + P((x1, y1)) + "Z\"/>")
    } else if k == "E" {
      // same 4 cubic curves as CeTZ's ellipse drawable (start at the top, counter-clockwise)
      let (_, _, x, y, rx, ry) = c
      let (mx, my) = (0.551784 * rx, 0.551784 * ry)
      let (l, r, t, b) = (x - rx, x + rx, y + ry, y - ry)
      parts.push("<path d=\"M" + P((x, t))
        + "C" + P((x - mx, t)) + " " + P((l, y + my)) + " " + P((l, y))
        + "C" + P((l, y - my)) + " " + P((x - mx, b)) + " " + P((x, b))
        + "C" + P((x + mx, b)) + " " + P((r, y - my)) + " " + P((r, y))
        + "C" + P((r, y + my)) + " " + P((x + mx, t)) + " " + P((x, t)) + "Z\"/>")
    } else if k == "A" {
      // same construction as CeTZ's arc drawable: ≤ 90° cubic pieces from the start angle,
      // "pie" adds a line to the center, "pie"/"chord" close the path
      let (_, _, cx, cy, rr, start, delta, mode) = c
      let n = calc.max(1, calc.min(calc.ceil(calc.abs(delta) / 90), 4))
      let d = delta / n
      let kk = 4 / 3 * calc.tan(d * 1deg / 4)
      let pt(a) = (cx + rr * calc.cos(a * 1deg), cy + rr * calc.sin(a * 1deg))
      let path = "M" + P(pt(start))
      for i in range(n) {
        let a0 = (start + d * i) * 1deg
        let a1 = (start + d * (i + 1)) * 1deg
        path += ("C" + P((cx + rr * (calc.cos(a0) - kk * calc.sin(a0)), cy + rr * (calc.sin(a0) + kk * calc.cos(a0))))
          + " " + P((cx + rr * (calc.cos(a1) + kk * calc.sin(a1)), cy + rr * (calc.sin(a1) - kk * calc.cos(a1))))
          + " " + P((cx + rr * calc.cos(a1), cy + rr * calc.sin(a1))))
      }
      if mode == "pie" and calc.abs(delta) < 360 { path += "L" + P((cx, cy)) }
      if mode != "open" { path += "Z" }
      parts.push("<path d=\"" + path + "\"/>")
    } else if k == "B" {
      let p = c.slice(2).chunks(2)
      let d = if p.len() == 3 { "M" + P(p.at(0)) + "Q" + P(p.at(1)) + " " + P(p.at(2)) }
        else { "M" + P(p.at(0)) + "C" + P(p.at(1)) + " " + P(p.at(2)) + " " + P(p.at(3)) }
      parts.push("<path d=\"" + d + "\"/>")
    } else if k == "P" {
      let d = ""
      for sub in c.at(2) {
        d += "M" + P(sub.slice(1, 3))
        let i = 3
        let n = sub.len()
        while i < n {
          let kk = sub.at(i)
          if kk == "L" { d += "L" + P(sub.slice(i + 1, i + 3)); i += 3 }
          else if kk == "Q" { d += "Q" + P(sub.slice(i + 1, i + 3)) + " " + P(sub.slice(i + 3, i + 5)); i += 5 }
          else { d += "C" + P(sub.slice(i + 1, i + 3)) + " " + P(sub.slice(i + 3, i + 5)) + " " + P(sub.slice(i + 5, i + 7)); i += 7 }
        }
        if sub.at(0) == 1 { d += "Z" }
      }
      parts.push("<path d=\"" + d + "\"/>")
    } else {
      panic("jsdraw: unknown command type " + repr(k))
    }
  }
  if cur-style != none { parts.push("</g>") }
  parts.push("</svg>")
  (svg: parts.join("\n"), margin: m, width: W, height: H)
}

#let render-svg(fig, unit: 1cm, scope: (:)) = context {
  let label-scope = scope
  let u = unit.to-absolute().pt()
  let geo = if fig.bbox != none and fig.cmds.len() > 0 { geometry-svg(fig, u) }
  cetz.canvas(length: unit, {
    import cetz.draw: *
    if geo != none {
      let (bx0, by0, bx1, by1) = fig.bbox
      let img = image(bytes(geo.svg), format: "svg", width: geo.width * 1pt, height: geo.height * 1pt)
      content((bx0, by1), (bx1, by0), place(top + left, dx: -geo.margin * 1pt, dy: -geo.margin * 1pt, img))
    }
    draw-labels(cetz, fig.labels, label-scope)
  })
}
