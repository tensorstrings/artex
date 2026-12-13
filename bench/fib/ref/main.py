# bench/fib/ref/main.py — reference implementation (comparison material, not toolchain).
import sys


def fib(n):
    return n if n < 2 else fib(n - 1) + fib(n - 2)


print(fib(int(sys.argv[1])))
