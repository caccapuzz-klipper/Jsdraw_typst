// expect: TypeError: bad radius: -1\n  at line 2
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("function f() {\n  throw new TypeError(\"bad radius: -1\");\n}\nf();")
