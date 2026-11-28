// expect: line: 'y2' must be a finite number, got NaN
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("line(0, 0, 1, NaN)")
