// The same kernels in C, for comparison only (nothing in the compiler uses this file).
// kern.c is compiled twice: K(x) = c_x with -O2 -march=native, and g_x with plain -O2, the flags of `ax build`.
#include <stdlib.h>
#include <string.h>
#ifndef K
#define K(x) c_##x
#endif
void K(add)(const float *a, const float *b, float *d, long n) { for (long i = 0; i < n; i++) d[i] = a[i] + b[i]; }
// clang would fuse the product and the subtraction here, which changes the result: Artex rounds after each operation
void K(chain)(const float *a, const float *b, const float *c, float *d, long n) {
#pragma clang fp contract(off)
  for (long i = 0; i < n; i++) d[i] = (((a[i] + b[i]) * c[i]) - a[i]) / b[i];
}
// one loop and one fresh buffer per operation, as `(((a + b) * c) - a) / b` does today
void K(chain4)(const float *a, const float *b, const float *c, float *d, long n) {
  float *t1 = malloc(n * 4), *t2 = malloc(n * 4), *t3 = malloc(n * 4);
  for (long i = 0; i < n; i++) t1[i] = a[i] + b[i];
  for (long i = 0; i < n; i++) t2[i] = t1[i] * c[i];
  for (long i = 0; i < n; i++) t3[i] = t2[i] - a[i];
  for (long i = 0; i < n; i++) d[i] = t3[i] / b[i];
  free(t1); free(t2); free(t3);
}
double K(dot)(const float *a, const float *b, long n) { double s = 0; for (long i = 0; i < n; i++) s += (double)a[i] * b[i]; return s; }
// the additions may be reordered here: NOT Artex's result, only the price of keeping the order
double K(dot_reorder)(const float *a, const float *b, long n) {
#pragma clang fp reassociate(on)
  double s = 0; for (long i = 0; i < n; i++) s += (double)a[i] * b[i]; return s;
}
void K(mm_ijk)(const float *a, const float *b, float *c, long m, long k, long n) {
  for (long i = 0; i < m; i++) for (long j = 0; j < n; j++) {
    double s = 0; for (long p = 0; p < k; p++) s += (double)a[i * k + p] * b[p * n + j];
    c[i * n + j] = s;
  }
}
// the same sums in the same order, with the loops exchanged and a row of f64 sums
void K(mm_ikj)(const float *a, const float *b, float *c, long m, long k, long n) {
  double *s = malloc(n * 8);
  for (long i = 0; i < m; i++) {
    memset(s, 0, n * 8);
    for (long p = 0; p < k; p++) { double x = a[i * k + p]; const float *r = b + p * n; for (long j = 0; j < n; j++) s[j] += x * r[j]; }
    for (long j = 0; j < n; j++) c[i * n + j] = s[j];
  }
  free(s);
}
