// expect: label: 'opacity' must be between 0 and 1, got 2
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("label(\"a\", 0, 0, { opacity: 2 })")
