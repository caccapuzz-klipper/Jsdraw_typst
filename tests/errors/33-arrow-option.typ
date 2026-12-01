// expect: arrow: unknown option "heads"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("arrow([0, 0], [1, 1], { heads: \"both\" })")
