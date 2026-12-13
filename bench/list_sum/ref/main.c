// bench/list_sum/ref/main.c — reference implementation (comparison material, not toolchain).
// Idiomatic C: a dynamic array doubled with realloc.
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    size_t cap = 8, len = 0;
    long *xs = malloc(cap * sizeof *xs);
    for (long i = 0; i < n; i++) {
        if (len == cap) { cap *= 2; xs = realloc(xs, cap * sizeof *xs); }
        xs[len++] = (i * 7) % 1000;
    }
    long s = 0;
    for (size_t i = 0; i < len; i++) s += xs[i];
    printf("%zu %ld\n", len, s);
    free(xs);
    return 0;
}
