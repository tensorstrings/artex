# bench/strscan/ref/main.py — reference implementation (comparison material, not toolchain).
# Byte-by-byte on purpose (the workload measures a per-byte loop, not bytes.count).
import sys


def scan(s):
    lines = digits = dsum = colons = 0
    for b in s:
        if b == 10:
            lines += 1
        elif 48 <= b <= 57:
            digits += 1
            dsum += b - 48
        elif b == 58:
            colons += 1
    return lines, digits, dsum, colons


def main():
    passes = int(sys.argv[1])
    with open(sys.argv[2], "rb") as f:
        s = f.read()
    a = b = c = d = 0
    for _ in range(passes):
        r = scan(s)
        a += r[0]
        b += r[1]
        c += r[2]
        d += r[3]
    print(f"{a} {b} {c} {d}")


main()
