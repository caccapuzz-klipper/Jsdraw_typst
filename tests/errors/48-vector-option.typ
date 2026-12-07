// expect: drawVector: unknown option "headWidth"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("drawVector([0, 0], [1, 1], { headWidth: 0.1 })")
