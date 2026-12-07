// expect: drawVector: 'p2[1]' must be a finite number, got NaN
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("drawVector([0, 0], [1, NaN])")
