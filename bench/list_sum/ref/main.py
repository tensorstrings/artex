# bench/list_sum/ref/main.py — reference implementation (comparison material, not toolchain).
import sys


def main():
    n = int(sys.argv[1])
    xs = []
    for i in range(n):
        xs.append((i * 7) % 1000)
    print(f"{len(xs)} {sum(xs)}")


main()
