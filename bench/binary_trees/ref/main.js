// bench/binary_trees/ref/main.js — reference implementation (comparison material, not toolchain).
// Plain JS for node and bun: a node is {l, r}, Nil is null.
function make(d) {
  if (d === 0) return { l: null, r: null };
  return { l: make(d - 1), r: make(d - 1) };
}

function check(t) {
  if (t === null) return 0;
  return 1 + check(t.l) + check(t.r);
}

const n = process.argv.length > 2 ? parseInt(process.argv[2], 10) : 10;
const sd = n + 1;
console.log(`stretch tree of depth ${sd}\t check: ${check(make(sd))}`);
const long = make(n);
for (let depth = 4; depth <= n; depth += 2) {
  const iters = 2 ** (n - depth + 4);
  let sum = 0;
  for (let i = 0; i < iters; i++) sum += check(make(depth));
  console.log(`${iters}\t trees of depth ${depth}\t check: ${sum}`);
}
console.log(`long lived tree of depth ${n}\t check: ${check(long)}`);
