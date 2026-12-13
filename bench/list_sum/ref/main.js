// bench/list_sum/ref/main.js — reference implementation (comparison material, not toolchain).
const n = parseInt(process.argv[2], 10);
const xs = [];
for (let i = 0; i < n; i++) xs.push((i * 7) % 1000);
let s = 0;
for (let i = 0; i < xs.length; i++) s += xs[i];
console.log(`${xs.length} ${s}`);
