// expect: circle: 'r' must be a finite number, got "a"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("// test\ncircle(0, 0, \"a\")")
