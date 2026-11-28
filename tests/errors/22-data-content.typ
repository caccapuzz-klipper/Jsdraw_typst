// expect: data.a has type content
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("circle(0,0,1)", data: (a: [content]))
