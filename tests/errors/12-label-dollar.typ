// expect: label: unbalanced $ in
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("circle(0,0,1)\nlabel(\"\$x^2\", 0, 0)")
