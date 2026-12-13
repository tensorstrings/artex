// bench/effect_abort/ref/main.js — reference implementation (comparison material, not toolchain).
// The natural JS equivalent of an aborting Failure: throwing an Error subclass.
class Fail extends Error {
  constructor(code) {
    super("fail");
    this.code = code;
  }
}

function check(i) {
  if (i % 3 === 0) throw new Fail(i);
  return i;
}

const n = parseInt(process.argv[2], 10);
let s = 0;
for (let i = 0; i < n; i++) {
  try {
    s += check(i);
  } catch (e) {
    if (!(e instanceof Fail)) throw e;
    s += -e.code;
  }
}
console.log(String(s));
