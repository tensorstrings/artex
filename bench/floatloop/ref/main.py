# bench/floatloop/ref/main.py — reference implementation (comparison material, not toolchain).
import sys


def run(n):
    s = 0.0
    for i in range(1, n + 1):
        x = float(i)
        s += 1.0 / (x * x)
    return s


print(int(run(int(sys.argv[1])) * 1000000000000.0))
