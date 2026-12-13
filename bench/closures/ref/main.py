# bench/closures/ref/main.py — reference implementation (comparison material, not toolchain).
# map/filter/reduce with lambdas, materialised as lists (the workload measures closure calls;
# a comprehension would inline them).
import sys
from functools import reduce


def round_(xs, r):
    k = r % 7 + 1
    ys = list(map(lambda x: x * k + r, xs))
    zs = list(filter(lambda y: y % 3 == 0, ys))
    return reduce(lambda a, b: a + b, zs, 0)


def main():
    n = int(sys.argv[1])
    xs = list(range(1000))
    s = 0
    for r in range(n):
        s += round_(xs, r)
    print(s)


main()
