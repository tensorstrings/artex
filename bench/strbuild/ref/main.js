// bench/strbuild/ref/main.js — reference implementation (comparison material, not toolchain).
// Idiomatic JS: `+=` (engines build ropes and flatten once).
function build(n) {
  let s = "";
  for (let i = 0; i < n; i++) s += i + ",";
  return s;
}

const s = build(parseInt(process.argv[2], 10));
console.log(`${s.length} ${s.slice(-12)}`);
