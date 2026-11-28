// expect: line: unknown option "colour"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("line(0, 0, 1, 1, { colour: \"red\" })")
