// bench/strscan/ref/main.js — reference implementation (comparison material, not toolchain).
// The idiomatic JS byte loop over a string is charCodeAt (the journal is ASCII).
const fs = require("fs");

function scan(s) {
  let lines = 0, digits = 0, dsum = 0, colons = 0;
  const n = s.length;
  for (let i = 0; i < n; i++) {
    const b = s.charCodeAt(i);
    if (b === 10) lines++;
    else if (b >= 48 && b <= 57) { digits++; dsum += b - 48; }
    else if (b === 58) colons++;
  }
  return [lines, digits, dsum, colons];
}

const passes = parseInt(process.argv[2], 10);
const s = fs.readFileSync(process.argv[3], "utf8");
let a = 0, b = 0, c = 0, d = 0;
for (let p = 0; p < passes; p++) {
  const r = scan(s);
  a += r[0]; b += r[1]; c += r[2]; d += r[3];
}
console.log(`${a} ${b} ${c} ${d}`);
