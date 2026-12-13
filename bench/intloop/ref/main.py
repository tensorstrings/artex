# bench/intloop/ref/main.py — reference implementation (comparison material, not toolchain).
import sys


def run(n):
    x = 1
    s = 0
    for _ in range(n):
        x = (x * 1103515245 + 12345) % 2147483648
        s += x // 65536
    return s


print(run(int(sys.argv[1])))
