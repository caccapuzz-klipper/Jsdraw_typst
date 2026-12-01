// expect: dimension: 'p2[0]' must be a finite number, got NaN
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("dimension([0, 0], [NaN, 0], \"L\")")
