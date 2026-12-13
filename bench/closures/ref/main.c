// bench/closures/ref/main.c — reference implementation (comparison material, not toolchain).
// C has no closures: the idiom is a function pointer plus a context pointer, and each stage
// writes a freshly malloc'd array (the same materialisation the other languages do).
#include <stdio.h>
#include <stdlib.h>

typedef long (*MapFn)(void *ctx, long x);
typedef int (*PredFn)(void *ctx, long x);
typedef long (*FoldFn)(void *ctx, long acc, long x);

static long *map(const long *xs, size_t n, MapFn f, void *ctx) {
    long *out = malloc(n * sizeof *out);
    for (size_t i = 0; i < n; i++) out[i] = f(ctx, xs[i]);
    return out;
}
static long *filter(const long *xs, size_t n, PredFn f, void *ctx, size_t *outn) {
    long *out = malloc(n * sizeof *out);
    size_t m = 0;
    for (size_t i = 0; i < n; i++) if (f(ctx, xs[i])) out[m++] = xs[i];
    *outn = m;
    return out;
}
static long fold(const long *xs, size_t n, long init, FoldFn f, void *ctx) {
    long acc = init;
    for (size_t i = 0; i < n; i++) acc = f(ctx, acc, xs[i]);
    return acc;
}

typedef struct { long k, r; } Env;
static long scale(void *ctx, long x) { Env *e = ctx; return x * e->k + e->r; }
static int div3(void *ctx, long y) { (void)ctx; return y % 3 == 0; }
static long plus(void *ctx, long a, long b) { (void)ctx; return a + b; }

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    long xs[1000];
    for (long i = 0; i < 1000; i++) xs[i] = i;
    long s = 0;
    for (long r = 0; r < n; r++) {
        Env env = { r % 7 + 1, r };
        long *ys = map(xs, 1000, scale, &env);
        size_t m;
        long *zs = filter(ys, 1000, div3, NULL, &m);
        s += fold(zs, m, 0, plus, NULL);
        free(ys);
        free(zs);
    }
    printf("%ld\n", s);
    return 0;
}
