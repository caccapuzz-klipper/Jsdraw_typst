// expect: linearGradient: expected an array of at least 2 colors
#import "../../lib.typ": jsdraw
#jsdraw("rect(0, 0, 1, 1, { fill: linearGradient([\"red\"]) })")
