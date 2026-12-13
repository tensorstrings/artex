// bench/closures/ref/main.js — reference implementation (comparison material, not toolchain).
function round(xs, r) {
  const k = (r % 7) + 1;
  return xs
    .map((x) => x * k + r)
    .filter((y) => y % 3 === 0)
    .reduce((a, b) => a + b, 0);
}

const n = parseInt(process.argv[2], 10);
const xs = Array.from({ length: 1000 }, (_, i) => i);
let s = 0;
for (let r = 0; r < n; r++) s += round(xs, r);
console.log(String(s));
