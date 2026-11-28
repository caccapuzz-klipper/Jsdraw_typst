// expect: out of memory
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("let a = []; while (true) a.push(new Array(100000).fill(1));", memory-mb: 16, max-steps: 100000)
