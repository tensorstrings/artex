// bench/effect_resume/ref/main.c — reference implementation (comparison material, not toolchain).
// The natural C equivalent of a tail-resumptive handler: a callback through a function pointer.
#include <stdio.h>
#include <stdlib.h>

typedef long (*Tick)(long i);

static long step(long i) { return i % 7; }

static long work(long n, Tick tick) {
    long s = 0;
    for (long i = 0; i < n; i++) s += tick(i);
    return s;
}

int main(int argc, char **argv) {
    printf("%ld\n", work(atol(argv[1]), step));
    return 0;
}
