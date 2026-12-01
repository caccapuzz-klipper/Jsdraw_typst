// expect: box: unknown option "width2"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("box(\"A\", 0, 0, { width2: 1 })")
