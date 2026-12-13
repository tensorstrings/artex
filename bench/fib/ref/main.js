// bench/fib/ref/main.js — reference implementation (comparison material, not toolchain).
function fib(n) {
  return n < 2 ? n : fib(n - 1) + fib(n - 2);
}

console.log(String(fib(parseInt(process.argv[2], 10))));
