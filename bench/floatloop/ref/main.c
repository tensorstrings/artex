// bench/floatloop/ref/main.c — reference implementation (comparison material, not toolchain).
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    double s = 0.0;
    for (long i = 1; i <= n; i++) {
        double x = (double)i;
        s += 1.0 / (x * x);
    }
    printf("%ld\n", (long)(s * 1000000000000.0));
    return 0;
}
