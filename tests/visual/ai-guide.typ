// The example of AI_GUIDE.md (kept in sync by hand): it must compile and look right.
#import "../../lib.typ": jsdraw
#set page(width: auto, height: auto, margin: 8mm)
#jsdraw(unit: 2cm, ```js
// unit circle with an angle
style({ width: 0.6, stroke: "#555" });
line(-1.3, 0, 1.3, 0); line(0, -1.3, 0, 1.3);
circle(0, 0, 1, { width: 1, stroke: "black" });
const t = 50, x = Math.cos(rad(t)), y = Math.sin(rad(t));
line(0, 0, x, y, { stroke: "#1f77b4", width: 1.2 });
arc(0, 0, 0.3, 0, t, { mode: "pie", fill: "#ff7f0e44", stroke: "#ff7f0e" });
circle(x, y, 0.03, { fill: "#1f77b4", stroke: null });
label("$theta$", 0.4 * Math.cos(rad(t / 2)), 0.4 * Math.sin(rad(t / 2)));
label("$(cos theta, sin theta)$", x + 0.05, y + 0.05, { anchor: "above-right", size: 9 });
label("$x$", 1.3, 0, { anchor: "below-left" });
label("$y$", 0, 1.3, { anchor: "below-right" });
```)

// Every markup sample quoted in AI_GUIDE.md must be valid Typst.
#jsdraw(unit: 1cm, ```js
const samples = ["$theta_1$", "$x^2 + y^2 = r^2$", "$sqrt(2)/2$", "$(2pi)/3$", "$integral_0^1 f(x) dif x$",
  "$alpha, beta, Delta$", "$e^(-x slash 5)$", "$plus.minus$", "$arrow(v)$", "$hat(x)$",
  "*bold*", "_italic_", "A#sub[1]", "costa 5 \\$"];
samples.forEach((s, i) => label(s, (i % 5) * 3, -Math.floor(i / 5), { anchor: "west" }));
```)
