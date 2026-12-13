// bench/binary_trees/ref/main.c — reference implementation (comparison material, not toolchain).
// Idiomatic C: malloc per node, free after each tree is checked.
#include <stdio.h>
#include <stdlib.h>

typedef struct Node { struct Node *l, *r; } Node;

static Node *make(long d) {
    Node *n = malloc(sizeof *n);
    if (d == 0) { n->l = NULL; n->r = NULL; }
    else { n->l = make(d - 1); n->r = make(d - 1); }
    return n;
}

// Nil leaves are NULL; a depth-0 tree is one node with two Nil children.
static long check(const Node *t) {
    if (!t) return 0;
    return 1 + check(t->l) + check(t->r);
}

static void release(Node *t) {
    if (!t) return;
    release(t->l); release(t->r); free(t);
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 10;
    long sd = n + 1;
    Node *s = make(sd);
    printf("stretch tree of depth %ld\t check: %ld\n", sd, check(s));
    release(s);
    Node *lng = make(n);
    for (long depth = 4; depth <= n; depth += 2) {
        long iters = 1L << (n - depth + 4);
        long sum = 0;
        for (long i = 0; i < iters; i++) {
            Node *t = make(depth);
            sum += check(t);
            release(t);
        }
        printf("%ld\t trees of depth %ld\t check: %ld\n", iters, depth, sum);
    }
    printf("long lived tree of depth %ld\t check: %ld\n", n, check(lng));
    release(lng);
    return 0;
}
