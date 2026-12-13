// bench/dict_str/ref/main.c — reference implementation (comparison material, not toolchain).
// C has no standard hash map, so this is the table a C programmer writes: open addressing,
// linear probing, FNV-1a, power-of-two capacity grown at 50% load, keys strdup'd.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>

typedef struct { char *key; long val; } Slot;
typedef struct { Slot *slots; size_t cap, len; } Map;

static uint64_t fnv1a(const char *s) {
    uint64_t h = 1469598103934665603ULL;
    for (; *s; s++) { h ^= (unsigned char)*s; h *= 1099511628211ULL; }
    return h;
}

static Slot *find(Map *m, const char *k) {
    size_t i = fnv1a(k) & (m->cap - 1);
    while (m->slots[i].key && strcmp(m->slots[i].key, k) != 0) i = (i + 1) & (m->cap - 1);
    return &m->slots[i];
}

static void grow(Map *m) {
    Slot *old = m->slots;
    size_t oldcap = m->cap;
    m->cap *= 2;
    m->slots = calloc(m->cap, sizeof(Slot));
    for (size_t i = 0; i < oldcap; i++)
        if (old[i].key) *find(m, old[i].key) = old[i];
    free(old);
}

int main(int argc, char **argv) {
    long n = atol(argv[1]);
    long mod = n / 2 < 1 ? 1 : n / 2;
    Map m = { calloc(16, sizeof(Slot)), 16, 0 };
    char buf[32];
    long distinct = 0;
    for (long i = 0; i < n; i++) {
        snprintf(buf, sizeof buf, "k%ld", (i * 7919) % mod);
        Slot *s = find(&m, buf);
        if (!s->key) {
            distinct++;
            s->key = strdup(buf);
            s->val = 0;
            if (++m.len * 2 > m.cap) { grow(&m); s = find(&m, buf); }
        }
        s->val += 1;
    }
    long total = 0;
    for (long j = 0; j < n; j++) {
        snprintf(buf, sizeof buf, "k%ld", j);
        Slot *s = find(&m, buf);
        if (s->key) total += s->val;
    }
    printf("%ld %ld\n", distinct, total);
    for (size_t i = 0; i < m.cap; i++) free(m.slots[i].key);
    free(m.slots);
    return 0;
}
