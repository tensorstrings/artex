# bench/binary_trees/ref/main.py — reference implementation (comparison material, not toolchain).
# Idiomatic Python: a node is a (left, right) tuple, Nil is None.
import sys


def make(d):
    if d == 0:
        return (None, None)
    return (make(d - 1), make(d - 1))


def check(t):
    if t is None:
        return 0
    return 1 + check(t[0]) + check(t[1])


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 10
    sd = n + 1
    print(f"stretch tree of depth {sd}\t check: {check(make(sd))}")
    long = make(n)
    for depth in range(4, n + 1, 2):
        iters = 1 << (n - depth + 4)
        s = 0
        for _ in range(iters):
            s += check(make(depth))
        print(f"{iters}\t trees of depth {depth}\t check: {s}")
    print(f"long lived tree of depth {n}\t check: {check(long)}")


main()
