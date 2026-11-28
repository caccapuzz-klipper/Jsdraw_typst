// expect: label: unknown anchor "top"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("label(\"x\", 0, 0, { anchor: \"top\" })")
