// expect: arrow: 'y2' must be a finite number, got NaN
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("arrow(0, 0, 1, NaN)")
