// expect: ReferenceError: foo is not defined\n  at line 3, column 1
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#run-js("let x = 1;\nlet y = 2;\nfoo.bar(x, y);\n")
