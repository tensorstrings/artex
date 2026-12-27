// Interleaved timing of the CPU kernels: every round runs every variant once; the minimum is printed.
#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#define V1(p, n) p, p, 0L, (long)(n), 1L
#define V2(p, m, n) p, p, 0L, (long)(m), (long)(n), (long)(n), 1L
typedef float *F;
void m_add(F, F, long, long, long, F, F, long, long, long, F, F, long, long, long);
void m_chain(F, F, long, long, long, F, F, long, long, long, F, F, long, long, long, F, F, long, long, long);
void m_dot(F, F, long, long, long, F, F, long, long, long, double *, double *, long);
void m_matmul(F, F, long, long, long, long, long, F, F, long, long, long, long, long, F, F, long, long, long, long, long);
#define D(P) void P##_add(const float *, const float *, F, long); void P##_chain(const float *, const float *, const float *, F, long); void P##_chain4(const float *, const float *, const float *, F, long); \
  double P##_dot(const float *, const float *, long); double P##_dot_reorder(const float *, const float *, long); \
  void P##_mm_ijk(const float *, const float *, F, long, long, long); void P##_mm_ikj(const float *, const float *, F, long, long, long);
D(c) D(g)
static double now(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec * 1e-9; }
static F buf(long n, unsigned s) { F p = aligned_alloc(64, (n * 4 + 63) & ~63L); for (long i = 0; i < n; i++) { s = s * 1103515245u + 12345u; p[i] = 1.0f + (s >> 16) / 65536.0f; } return p; }
static volatile double sink;
#define RUN(k, name, ...) do { long it = reps; double t = now(); for (long r_ = 0; r_ < it; r_++) { __VA_ARGS__; __asm__ volatile("" ::: "memory"); } t = (now() - t) / it; if (t < best[k]) best[k] = t; nm[k] = name; } while (0)
int main(int c, char **v) {
  double budget = c > 1 ? atof(v[1]) : 0.02; int rounds = c > 2 ? atoi(v[2]) : 7;
  void *h = dlopen("libopenblas.so.0", RTLD_NOW);
  void (*gemm)(int, int, int, int, int, int, float, F, int, F, int, float, F, int) = h ? dlsym(h, "cblas_sgemm") : 0;
  void (*thr)(int) = h ? dlsym(h, "openblas_set_num_threads") : 0;
  long ns[] = {1024, 65536, 1 << 24};
  for (int q = 0; q < 3; q++) {
    long n = ns[q]; F a = buf(n, 1), b = buf(n, 2), x = buf(n, 3), d = buf(n, 4), e = buf(n, 5);
    double best[16]; const char *nm[16]; for (int i = 0; i < 16; i++) best[i] = 1e9, nm[i] = 0;
    long reps = 1; for (;;) { double t = now(); for (long r = 0; r < reps; r++) c_add(a, b, d, n); if (now() - t > budget / 4) break; reps *= 2; }
    for (int r = 0; r < rounds; r++) {
      RUN(0, "add      C -O2", g_add(a, b, d, n));
      RUN(1, "add      C native", c_add(a, b, d, n));
      RUN(2, "add      MLIR", m_add(V1(a, n), V1(b, n), V1(d, n)));
      RUN(3, "chain    C -O2, 4 loops", g_chain4(a, b, x, d, n));
      RUN(4, "chain    C native, 4 loops", c_chain4(a, b, x, d, n));
      RUN(5, "chain    C native, 1 loop", c_chain(a, b, x, d, n));
      RUN(6, "chain    MLIR (fused)", m_chain(V1(a, n), V1(b, n), V1(x, n), V1(e, n)));
      RUN(7, "dot      C native, ordered", sink = c_dot(a, b, n));
      RUN(8, "dot      MLIR, ordered", { double o = 0; m_dot(V1(a, n), V1(b, n), &o, &o, 0L); sink = o; });
      RUN(9, "dot      C native, reordered", sink = c_dot_reorder(a, b, n));
    }
    c_chain(a, b, x, d, n); if (memcmp(d, e, n * 4)) printf("DIFFERENT chain\n");
    double o = 0; m_dot(V1(a, n), V1(b, n), &o, &o, 0L); if (o != c_dot(a, b, n)) printf("DIFFERENT dot\n");
    for (int i = 0; i < 10; i++) printf("n=%-9ld %-30s %9.4f ns/element\n", n, nm[i], best[i] / n * 1e9);
    free(a); free(b); free(x); free(d); free(e);
  }
  long ms[] = {16, 64, 250, 1000, 2000};
  for (int q = 0; q < 5; q++) {
    long m = ms[q]; F a = buf(m * m, 1), b = buf(m * m, 2), d = buf(m * m, 3), e = buf(m * m, 4);
    double best[16]; const char *nm[16]; for (int i = 0; i < 16; i++) best[i] = 1e9, nm[i] = 0;
    long reps = 1; for (;;) { double t = now(); for (long r = 0; r < reps; r++) c_mm_ikj(a, b, d, m, m, m); if (now() - t > budget / 4) break; reps *= 2; }
    for (int r = 0; r < (m > 500 ? 3 : rounds); r++) {
      if (m < 2000) RUN(0, "matmul   C -O2, i j k", g_mm_ijk(a, b, d, m, m, m));
      if (m < 2000) RUN(1, "matmul   C native, i j k", c_mm_ijk(a, b, d, m, m, m));
      RUN(2, "matmul   C native, i k j", c_mm_ikj(a, b, d, m, m, m));
      RUN(3, "matmul   MLIR, 1 thread", m_matmul(V2(a, m, m), V2(b, m, m), V2(e, m, m)));
      if (memcmp(d, e, m * m * 4)) printf("DIFFERENT matmul %ld\n", m);
      if (gemm) {
        thr(1); RUN(4, "matmul   OpenBLAS f32, 1 thr.", gemm(101, 111, 111, m, m, m, 1, a, m, b, m, 0, e, m));
        thr(8); RUN(5, "matmul   OpenBLAS f32, 8 thr.", gemm(101, 111, 111, m, m, m, 1, a, m, b, m, 0, e, m));
      }
    }
    for (int i = 0; i < 6; i++) if (nm[i]) printf("m=%-9ld %-30s %9.3f Gmuladd/s  %10.4f ms\n", m, nm[i], (double)m * m * m / best[i] * 1e-9, best[i] * 1e3);
    free(a); free(b); free(d); free(e);
  }
}
