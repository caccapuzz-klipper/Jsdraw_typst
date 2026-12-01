// expect: arrow: 'p1' is a shape (bounding box), not a point
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("const r = rect(0, 0, 1, 1); arrow(r, [3, 0])")
