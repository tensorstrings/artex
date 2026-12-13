// bench/intloop/ref/main.c — reference implementation (comparison material, not toolchain).
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    long x = 1, s = 0;
    for (long i = 0; i < n; i++) {
        x = (x * 1103515245 + 12345) % 2147483648;
        s += x / 65536;
    }
    printf("%ld\n", s);
    return 0;
}
