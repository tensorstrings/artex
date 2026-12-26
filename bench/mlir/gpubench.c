// GPU timing through the driver's libcuda (no CUDA toolkit). usage: gpubench gpu.ptx
// "kernel" = launch and wait, data already on the card; "with copies" = inputs up, kernel, result down.
#include <dlfcn.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
typedef unsigned long long P; typedef float *F;
#define FN(r, n, ...) static r (*n)(__VA_ARGS__)
FN(int, cuInit, unsigned); FN(int, cuDeviceGet, int *, int); FN(int, ctxCreate, void **, unsigned, int);
FN(int, cuModuleLoadData, void **, const void *); FN(int, cuModuleGetFunction, void **, void *, const char *);
FN(int, memAlloc, P *, size_t); FN(int, memFree, P); FN(int, htod, P, const void *, size_t); FN(int, dtoh, void *, P, size_t);
FN(int, cuLaunchKernel, void *, unsigned, unsigned, unsigned, unsigned, unsigned, unsigned, unsigned, void *, void **, void **); FN(int, cuCtxSynchronize, void);
void c_add(const float *, const float *, F, long); void c_chain(const float *, const float *, const float *, F, long);
void c_mm_ikj(const float *, const float *, F, long, long, long);
#define D1(p, n) p, p, 0L, (long)(n), 1L
#define D2(p, m) p, p, 0L, (long)(m), (long)(m), (long)(m), 1L
void m_matmul(F, F, long, long, long, long, long, F, F, long, long, long, long, long, F, F, long, long, long, long, long);
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec * 1e-9; }
static F buf(long n, unsigned s) { F p = aligned_alloc(4096, (n * 4 + 4095) & ~4095L); for (long i = 0; i < n; i++) { s = s * 1103515245u + 12345u; p[i] = 1.0f + (s >> 16) / 65536.0f; } return p; }
#define CK(e) do { int r_ = (e); if (r_) { fprintf(stderr, "%s -> CUDA error %d\n", #e, r_); exit(1); } } while (0)
#define BEST(b, ...) do { double t = now(); __VA_ARGS__; t = now() - t; if (t < b) b = t; } while (0)
// the exact product on 8 threads: every thread takes a range of the columns
typedef struct { F a, b, c; long m, lo, w; } Job;
static void *part(void *q) { Job *j = q; long m = j->m; if (j->w > 0) m_matmul(D2(j->a, m), j->b, j->b + j->lo, 0L, m, j->w, m, 1L, j->c, j->c + j->lo, 0L, m, j->w, m, 1L); return 0; }
static void mm8(F a, F b, F c, long m) {
  pthread_t t[8]; Job j[8]; long s = (m / 8 + 15) & ~15L;
  for (int i = 0; i < 8; i++) { long lo = i * s < m ? i * s : m, hi = lo + s < m ? lo + s : m; j[i] = (Job){a, b, c, m, lo, hi - lo}; pthread_create(&t[i], 0, part, &j[i]); }
  for (int i = 0; i < 8; i++) pthread_join(t[i], 0);
}
static void run(void *f, long n, void **args) { unsigned g = (n + 255) / 256; CK(cuLaunchKernel(f, g, 1, 1, 256, 1, 1, 0, 0, args, 0)); CK(cuCtxSynchronize()); }
int main(int c, char **v) {
  void *h = dlopen("libcuda.so.1", RTLD_NOW); if (!h) { puts("no libcuda.so.1"); return 1; }
  double t0 = now();
#define S(p, n) *(void **)&p = dlsym(h, n)
  S(cuInit, "cuInit"); S(cuDeviceGet, "cuDeviceGet"); S(ctxCreate, "cuCtxCreate_v2"); S(cuModuleLoadData, "cuModuleLoadData");
  S(cuModuleGetFunction, "cuModuleGetFunction"); S(memAlloc, "cuMemAlloc_v2"); S(memFree, "cuMemFree_v2"); S(htod, "cuMemcpyHtoD_v2");
  S(dtoh, "cuMemcpyDtoH_v2"); S(cuLaunchKernel, "cuLaunchKernel"); S(cuCtxSynchronize, "cuCtxSynchronize");
  int dev; void *ctx, *mod, *add, *chain, *mm, *mm32;
  CK(cuInit(0)); CK(cuDeviceGet(&dev, 0)); CK(ctxCreate(&ctx, 4 /* block, do not spin */, dev)); double t1 = now();
  FILE *fp = fopen(v[1], "r"); char *src = calloc(1, 1 << 20); fread(src, 1, (1 << 20) - 1, fp); fclose(fp);
  CK(cuModuleLoadData(&mod, src)); double t2 = now();
  CK(cuModuleGetFunction(&add, mod, "g_add")); CK(cuModuleGetFunction(&chain, mod, "g_chain")); CK(cuModuleGetFunction(&mm, mod, "g_matmul")); CK(cuModuleGetFunction(&mm32, mod, "g_matmul32"));
  printf("start of the card %.1f ms, compiling the PTX %.1f ms\n", (t1 - t0) * 1e3, (t2 - t1) * 1e3);
  P A, B, C, X; long max = 1L << 26; CK(memAlloc(&A, max * 4)); CK(memAlloc(&B, max * 4)); CK(memAlloc(&C, max * 4)); CK(memAlloc(&X, max * 4));
  { // random bit patterns (NaN, infinities, subnormals, both zeros): equal bits, or a NaN on both sides
    long n = 1 << 20, m = 200, z = n * 4; F a = buf(n, 1), b = buf(n, 2), x = buf(n, 3), d = buf(n, 4), e = buf(n, 5); unsigned s = 7;
    for (long i = 0; i < 3 * n; i++) { s ^= s << 13; s ^= s >> 17; s ^= s << 5; unsigned w = s % 16 == 0 ? 0x7f800000u | (s & 0x80000000u) : s % 16 == 1 ? s & 0x80000000u : s; memcpy((i < n ? a : i < 2 * n ? b : x) + i % n, &w, 4); }
    void *p1[] = {&A, &B, &C, &n}, *p2[] = {&A, &B, &X, &C, &n}, *p3[] = {&A, &B, &C, &m, &m, &m};
    for (int k = 0; k < 4; k++) {
      if (k == 3) for (long i = 0; i < m * m; i++) { if (a[i] != a[i] || a[i] - a[i] != 0) a[i] = 1e-41f; if (b[i] != b[i] || b[i] - b[i] != 0) b[i] = -0.0f; }
      CK(htod(A, a, z)); CK(htod(B, b, z)); CK(htod(X, x, z)); long w = k > 1 ? m * m : n;
      if (k == 0) { c_add(a, b, e, n); run(add, n, p1); } else if (k == 1) { c_chain(a, b, x, e, n); run(chain, n, p2); } else { c_mm_ikj(a, b, e, m, m, m); run(mm, w, p3); }
      CK(dtoh(d, C, w * 4)); long nan = 0, bad = 0;
      for (long i = 0; i < w; i++) { if (e[i] != e[i] && d[i] != d[i]) nan++; else if (memcmp(d + i, e + i, 4)) bad++; }
      printf("special values, kernel %d: %ld results, %ld NaN on both sides, %ld different\n", k, w, nan, bad);
    }
    free(a); free(b); free(x); free(d); free(e);
  }
  for (long n = 1024; n <= max; n *= 4) {
    F a = buf(n, 1), b = buf(n, 2), x = buf(n, 3), d = buf(n, 4), e = buf(n, 5); double k1 = 9, w1 = 9, k2 = 9, w2 = 9, c1 = 9, c2 = 9; long z = n * 4;
    void *p1[] = {&A, &B, &C, &n}, *p2[] = {&A, &B, &X, &C, &n};
    for (int r = 0; r < (n > 1 << 22 ? 5 : 15); r++) {
      BEST(c1, c_add(a, b, e, n));
      BEST(w1, CK(htod(A, a, z)); CK(htod(B, b, z)); run(add, n, p1); CK(dtoh(d, C, z)));
      BEST(k1, run(add, n, p1));
      if (memcmp(d, e, z)) printf("DIFFERENT add %ld\n", n);
      BEST(c2, c_chain(a, b, x, e, n));
      BEST(w2, CK(htod(A, a, z)); CK(htod(B, b, z)); CK(htod(X, x, z)); run(chain, n, p2); CK(dtoh(d, C, z)));
      BEST(k2, run(chain, n, p2));
      if (memcmp(d, e, z)) printf("DIFFERENT chain %ld\n", n);
    }
    printf("n=%-9ld us: add  cpu %9.1f  gpu kernel %8.1f  with copies %9.1f | chain  cpu %9.1f  gpu kernel %8.1f  with copies %9.1f\n", n, c1 * 1e6, k1 * 1e6, w1 * 1e6, c2 * 1e6, k2 * 1e6, w2 * 1e6);
    free(a); free(b); free(x); free(d); free(e);
  }
  long ms[] = {32, 64, 128, 256, 512, 1024, 2048};
  for (int q = 0; q < 7; q++) {
    long m = ms[q], z = m * m * 4; F a = buf(m * m, 1), b = buf(m * m, 2), d = buf(m * m, 3), e = buf(m * m, 4); double k1 = 9, w1 = 9, k2 = 9, c1 = 9, c8 = 9;
    void *p[] = {&A, &B, &C, &m, &m, &m};
    for (int r = 0; r < (m > 1000 ? 3 : 9); r++) {
      BEST(c1, m_matmul(D2(a, m), D2(b, m), D2(e, m)));
      BEST(c8, mm8(a, b, d, m)); if (memcmp(d, e, z)) printf("DIFFERENT 8 threads %ld\n", m);
      BEST(w1, CK(htod(A, a, z)); CK(htod(B, b, z)); run(mm, m * m, p); CK(dtoh(d, C, z)));
      BEST(k1, run(mm, m * m, p)); BEST(k2, run(mm32, m * m, p));
      if (memcmp(d, e, z)) printf("DIFFERENT matmul %ld\n", m);
    }
    printf("m=%-5ld ms: cpu MLIR 1 thread %9.3f  8 threads %8.3f  gpu kernel %8.3f  with copies %8.3f  | f32 sums, kernel %8.3f\n", m, c1 * 1e3, c8 * 1e3, k1 * 1e3, w1 * 1e3, k2 * 1e3);
    free(a); free(b); free(d); free(e);
  }
}
