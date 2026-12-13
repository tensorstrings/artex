// bench/enum_interp/ref/main.c — reference implementation (comparison material, not toolchain).
// Idiomatic C: a tagged struct and a switch.
#include <stdio.h>
#include <stdlib.h>

typedef enum { LIT, VAR, ADD, SUB, MUL } Kind;
typedef struct Expr { Kind k; long v; struct Expr *a, *b; } Expr;

static Expr *node(Kind k, long v, Expr *a, Expr *b) {
    Expr *e = malloc(sizeof *e);
    e->k = k; e->v = v; e->a = a; e->b = b;
    return e;
}
static Expr *lit(long v) { return node(LIT, v, NULL, NULL); }
static Expr *var(void) { return node(VAR, 0, NULL, NULL); }
static Expr *bin(Kind k, Expr *a, Expr *b) { return node(k, 0, a, b); }

static long eval(const Expr *e, long x) {
    switch (e->k) {
    case LIT: return e->v;
    case VAR: return x;
    case ADD: return eval(e->a, x) + eval(e->b, x);
    case SUB: return eval(e->a, x) - eval(e->b, x);
    case MUL: return eval(e->a, x) * eval(e->b, x);
    }
    return 0;
}

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    Expr *e = bin(ADD, bin(MUL, bin(ADD, var(), lit(3)), bin(SUB, var(), lit(2))),
                  bin(SUB, bin(MUL, lit(5), var()), bin(ADD, lit(7), bin(MUL, var(), var()))));
    long s = 0;
    for (long x = 0; x < n; x++) s += eval(e, x);
    printf("%ld\n", s);
    return 0;
}
