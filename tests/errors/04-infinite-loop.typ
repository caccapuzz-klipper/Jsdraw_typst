// expect: execution limit exceeded
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("let i = 0;\nwhile (true) { i++; }", max-steps: 200)
