// jsdraw — figures written in JavaScript, rendered by CeTZ or SVG, with native Typst labels.
#import "src/engine.typ": run-js, code-text
#import "src/common.typ": to-js
#import "src/backend-cetz.typ": render-cetz
#import "src/backend-svg.typ": render-svg, geometry-svg

#let _shim = read("js/shim.js")

/// Run figure code and return the decoded figure (styles, commands, labels, bbox).
/// Useful for debugging and tests.
#let jsdraw-eval(code, data: none, seed: 1, max-steps: 5000, memory-mb: 512) = {
  run-js(code, data: to-js(data), prelude: _shim,
    opts: (seed: seed, max_steps: max-steps, memory_mb: memory-mb))
}

/// Draw a figure written in JavaScript.
/// - code (str, raw): the JS source.
/// - data (any): Typst values available in JS as the global `input`.
/// - render (str): "cetz", "svg" or "auto" (svg above `threshold` primitives).
///   For tests, `typst compile --input jsdraw-render=svg` overrides it for every figure.
/// - unit (length): length of one abstract unit.
/// - seed (int, str): seed of `Math.random`.
/// - scope (dictionary): extra names available when evaluating labels.
/// - threshold (int): primitive count above which "auto" uses SVG.
/// - debug (bool): show console.log output and statistics under the figure.
#let jsdraw(
  code,
  data: none,
  render: "auto",
  unit: 1cm,
  seed: 1,
  scope: (:),
  threshold: 200,
  max-steps: 5000,
  memory-mb: 512,
  debug: false,
) = {
  assert(render in ("auto", "cetz", "svg"), message: "jsdraw: `render` must be \"auto\", \"cetz\" or \"svg\", got " + repr(render))
  assert(type(unit) == length, message: "jsdraw: `unit` must be a length like 1cm, got " + repr(unit))
  let fig = jsdraw-eval(code, data: data, seed: seed, max-steps: max-steps, memory-mb: memory-mb)
  let render = sys.inputs.at("jsdraw-render", default: render)
  assert(render in ("auto", "cetz", "svg"), message: "jsdraw: invalid --input jsdraw-render=" + render)
  let backend = if render == "auto" { if fig.cmds.len() > threshold { "svg" } else { "cetz" } } else { render }
  let out = if fig.cmds.len() == 0 and fig.labels.len() == 0 { box() }
    else if backend == "svg" { render-svg(fig, unit: unit, scope: scope) }
    else { render-cetz(fig, unit: unit, scope: scope) }
  if debug {
    block({
      out
      linebreak()
      text(size: 0.8em, fill: gray)[
        jsdraw: #fig.cmds.len() primitives, #fig.labels.len() labels, #fig.styles.len() styles, backend: #backend
        #for l in fig.logs [\ #raw(l)]
      ]
    })
  } else { out }
}

/// Show rule for ```jsdraw blocks: `#show: jsdraw-show` or `#show: jsdraw-show.with(unit: 5mm)`.
/// Raw blocks switch to a monospace font at 0.8em; labels must use the document's text style
/// instead, so the font and size active where the rule is installed are restored for the figure
/// (install it after your `set text(...)`, or pass `font:` / `size:` explicitly).
#let jsdraw-show(body, font: auto, size: auto, ..opts) = context {
  let font = if font == auto { text.font } else { font }
  let size = if size == auto { text.size } else { size }
  show raw.where(lang: "jsdraw", block: true): it => {
    set text(font: font, size: size)
    jsdraw(it.text, ..opts)
  }
  body
}
