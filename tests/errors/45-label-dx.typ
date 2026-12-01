// expect: label: 'dx' must be a finite number, got NaN
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("label(\"a\", [0, 0], { dx: NaN })")
