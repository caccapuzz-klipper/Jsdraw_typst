// expect: SyntaxError: Unexpected token
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("let x = 1;\nlet y = (2;\n")
