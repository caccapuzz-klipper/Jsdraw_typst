// expect: plot: unknown option "sample"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("plot((x) => x, 0, 1, { sample: 10 })")
