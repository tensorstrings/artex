// bench/floatloop/ref/main.js — reference implementation (comparison material, not toolchain).
function run(n) {
  let s = 0.0;
  for (let i = 1; i <= n; i++) {
    const x = i;
    s += 1.0 / (x * x);
  }
  return s;
}

console.log(String(Math.trunc(run(parseInt(process.argv[2], 10)) * 1000000000000.0)));
