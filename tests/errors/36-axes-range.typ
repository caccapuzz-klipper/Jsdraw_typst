// expect: RangeError: axes: xMin must be < xMax, got 2 and 1
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("axes(2, 1, 0, 1)")
