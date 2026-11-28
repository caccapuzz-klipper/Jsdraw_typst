// expect: path.lineTo: call moveTo(x, y) first
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("path().lineTo(1, 1)")
