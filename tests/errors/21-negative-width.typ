// expect: circle: 'width' must be >= 0, got -2
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("circle(0, 0, 1, { width: -2 })")
