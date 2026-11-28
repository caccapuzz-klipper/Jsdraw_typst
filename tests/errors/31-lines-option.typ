// expect: `lines` must be none, "outer" or "inner"
#import "../../lib.typ": jsdraw-eval
#jsdraw-eval("line(0, 0, 1, 1);", lines: "middle")
