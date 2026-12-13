// bench/intloop/ref/main.js — reference implementation (comparison material, not toolchain).
// x * 1103515245 exceeds 2^53, so the JS idiom for a 31-bit LCG is Math.imul (the low 32 bits
// of the product) masked to 31 bits — the same value as the other languages' `% 2^31`.
function run(n) {
  let x = 1;
  let s = 0;
  for (let i = 0; i < n; i++) {
    x = (Math.imul(x, 1103515245) + 12345) & 0x7fffffff;
    s += x >>> 16;
  }
  return s;
}

console.log(String(run(parseInt(process.argv[2], 10))));
