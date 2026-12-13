// bench/strbuild/ref/main.c — reference implementation (comparison material, not toolchain).
// Idiomatic C: a growable buffer doubled with realloc, snprintf for each number.
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    size_t cap = 16, len = 0;
    char *buf = malloc(cap);
    for (long i = 0; i < n; i++) {
        if (cap - len < 32) { cap *= 2; buf = realloc(buf, cap); }
        len += (size_t)snprintf(buf + len, cap - len, "%ld,", i);
    }
    printf("%zu %.*s\n", len, 12, buf + len - 12);
    free(buf);
    return 0;
}
