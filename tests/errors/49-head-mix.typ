// expect: drawVector: give the head either as headLen/headW or as headSize/headAngle, not both
#import "../../lib.typ": jsdraw, jsdraw-eval, run-js
#jsdraw("drawVector([0, 0], [1, 1], { headLen: 0.2, headAngle: 30 })")
