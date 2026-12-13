// bench/dict_str/ref/main.js — reference implementation (comparison material, not toolchain).
const n = parseInt(process.argv[2], 10);
const m = Math.max(Math.floor(n / 2), 1);
const d = new Map();
let distinct = 0;
for (let i = 0; i < n; i++) {
  const k = "k" + ((i * 7919) % m);
  if (!d.has(k)) distinct++;
  d.set(k, (d.get(k) ?? 0) + 1);
}
let total = 0;
for (let j = 0; j < n; j++) total += d.get("k" + j) ?? 0;
console.log(`${distinct} ${total}`);
