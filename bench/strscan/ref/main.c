// bench/strscan/ref/main.c — reference implementation (comparison material, not toolchain).
#include <stdio.h>
#include <stdlib.h>

int main(int argc, char **argv) {
    long passes = atol(argv[1]);
    FILE *f = fopen(argv[2], "rb");
    if (!f) { perror(argv[2]); return 2; }
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    unsigned char *s = malloc(n);
    if (fread(s, 1, n, f) != (size_t)n) { perror("read"); return 2; }
    fclose(f);
    long lines = 0, digits = 0, dsum = 0, colons = 0;
    for (long p = 0; p < passes; p++) {
        for (long i = 0; i < n; i++) {
            unsigned char b = s[i];
            if (b == 10) lines++;
            else if (b >= 48 && b <= 57) { digits++; dsum += b - 48; }
            else if (b == 58) colons++;
        }
    }
    printf("%ld %ld %ld %ld\n", lines, digits, dsum, colons);
    free(s);
    return 0;
}
