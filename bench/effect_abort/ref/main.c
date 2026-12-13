// bench/effect_abort/ref/main.c — reference implementation (comparison material, not toolchain).
// The natural C equivalent of an aborting Failure: an error code with an out parameter.
#include <stdio.h>
#include <stdlib.h>

// returns 0 and sets *out on success, nonzero and sets *code on failure
static int check(long i, long *out, long *code) {
    if (i % 3 == 0) { *code = i; return 1; }
    *out = i;
    return 0;
}

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    long s = 0;
    for (long i = 0; i < n; i++) {
        long v, c;
        if (check(i, &v, &c) == 0) s += v;
        else s += -c;
    }
    printf("%ld\n", s);
    return 0;
}
