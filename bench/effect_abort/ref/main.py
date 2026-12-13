# bench/effect_abort/ref/main.py — reference implementation (comparison material, not toolchain).
# The natural Python equivalent of an aborting Failure: an exception.
import sys


class Fail(Exception):
    def __init__(self, code):
        self.code = code


def check(i):
    if i % 3 == 0:
        raise Fail(i)
    return i


def main():
    n = int(sys.argv[1])
    s = 0
    for i in range(n):
        try:
            s += check(i)
        except Fail as e:
            s += -e.code
    print(s)


main()
