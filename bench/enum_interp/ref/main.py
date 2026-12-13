# bench/enum_interp/ref/main.py — reference implementation (comparison material, not toolchain).
# Idiomatic modern Python: dataclasses and structural `match`.
import sys
from dataclasses import dataclass


@dataclass(frozen=True, slots=True)
class Lit:
    v: int


@dataclass(frozen=True, slots=True)
class Var:
    pass


@dataclass(frozen=True, slots=True)
class Add:
    a: object
    b: object


@dataclass(frozen=True, slots=True)
class Sub:
    a: object
    b: object


@dataclass(frozen=True, slots=True)
class Mul:
    a: object
    b: object


def ev(e, x):
    match e:
        case Lit(v):
            return v
        case Var():
            return x
        case Add(a, b):
            return ev(a, x) + ev(b, x)
        case Sub(a, b):
            return ev(a, x) - ev(b, x)
        case Mul(a, b):
            return ev(a, x) * ev(b, x)


def main():
    n = int(sys.argv[1])
    e = Add(Mul(Add(Var(), Lit(3)), Sub(Var(), Lit(2))), Sub(Mul(Lit(5), Var()), Add(Lit(7), Mul(Var(), Var()))))
    s = 0
    for x in range(n):
        s += ev(e, x)
    print(s)


main()
