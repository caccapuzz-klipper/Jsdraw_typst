// expect: arcArrow: 'endDeg' must be a finite number, got Infinity
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("arcArrow(0, 0, 1, 0, Infinity)")
