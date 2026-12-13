// bench/enum_interp/ref/main.js — reference implementation (comparison material, not toolchain).
// Idiomatic JS: objects with a string tag and a switch.
const lit = (v) => ({ k: "lit", v });
const vr = () => ({ k: "var" });
const add = (a, b) => ({ k: "add", a, b });
const sub = (a, b) => ({ k: "sub", a, b });
const mul = (a, b) => ({ k: "mul", a, b });

function ev(e, x) {
  switch (e.k) {
    case "lit": return e.v;
    case "var": return x;
    case "add": return ev(e.a, x) + ev(e.b, x);
    case "sub": return ev(e.a, x) - ev(e.b, x);
    case "mul": return ev(e.a, x) * ev(e.b, x);
  }
}

const n = parseInt(process.argv[2], 10);
const e = add(mul(add(vr(), lit(3)), sub(vr(), lit(2))), sub(mul(lit(5), vr()), add(lit(7), mul(vr(), vr()))));
let s = 0;
for (let x = 0; x < n; x++) s += ev(e, x);
console.log(String(s));
