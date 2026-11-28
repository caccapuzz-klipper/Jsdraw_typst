// expect: style: unknown style key "colour"
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("style({ colour: \"red\" })")
