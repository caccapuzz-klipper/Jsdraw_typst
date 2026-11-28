// expect: `render` must be "auto", "cetz" or "svg"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("circle(0,0,1)", render: "png")
