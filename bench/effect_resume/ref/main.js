// bench/effect_resume/ref/main.js — reference implementation (comparison material, not toolchain).
// The natural JS equivalent of a tail-resumptive handler: a callback.
function work(n, tick) {
  let s = 0;
  for (let i = 0; i < n; i++) s += tick(i);
  return s;
}

console.log(String(work(parseInt(process.argv[2], 10), (i) => i % 7)));
