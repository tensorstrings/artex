# bench/effect_resume/ref/main.py — reference implementation (comparison material, not toolchain).
# The natural Python equivalent of a tail-resumptive handler: a callback.
import sys


def work(n, tick):
    s = 0
    for i in range(n):
        s += tick(i)
    return s


print(work(int(sys.argv[1]), lambda i: i % 7))
