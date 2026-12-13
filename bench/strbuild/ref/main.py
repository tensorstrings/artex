# bench/strbuild/ref/main.py — reference implementation (comparison material, not toolchain).
# Idiomatic Python: collect the pieces, join once.
import sys


def build(n):
    parts = []
    for i in range(n):
        parts.append(f"{i},")
    return "".join(parts)


s = build(int(sys.argv[1]))
print(f"{len(s)} {s[-12:]}")
