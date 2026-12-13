# bench/dict_str/ref/main.py — reference implementation (comparison material, not toolchain).
import sys


def main():
    n = int(sys.argv[1])
    m = max(n // 2, 1)
    d = {}
    distinct = 0
    for i in range(n):
        k = "k" + str((i * 7919) % m)
        if k not in d:
            distinct += 1
        d[k] = d.get(k, 0) + 1
    total = 0
    for j in range(n):
        total += d.get("k" + str(j), 0)
    print(f"{distinct} {total}")


main()
