// expect: RangeError: vnorm: cannot normalize the zero vector
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("vnorm([0, 0])")
