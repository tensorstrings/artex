// bench/binary_trees/ref/main.rs — reference implementation (comparison material, not toolchain).
// Idiomatic Rust: an enum with boxed children; trees drop when they go out of scope.
enum Tree {
    Nil,
    Node(Box<Tree>, Box<Tree>),
}

fn make(d: i64) -> Tree {
    if d == 0 {
        Tree::Node(Box::new(Tree::Nil), Box::new(Tree::Nil))
    } else {
        Tree::Node(Box::new(make(d - 1)), Box::new(make(d - 1)))
    }
}

fn check(t: &Tree) -> i64 {
    match t {
        Tree::Nil => 0,
        Tree::Node(l, r) => 1 + check(l) + check(r),
    }
}

fn main() {
    let n: i64 = std::env::args().nth(1).and_then(|s| s.parse().ok()).unwrap_or(10);
    let sd = n + 1;
    println!("stretch tree of depth {}\t check: {}", sd, check(&make(sd)));
    let long = make(n);
    let mut depth = 4;
    while depth <= n {
        let iters: i64 = 1 << (n - depth + 4);
        let mut sum = 0;
        for _ in 0..iters {
            sum += check(&make(depth));
        }
        println!("{}\t trees of depth {}\t check: {}", iters, depth, sum);
        depth += 2;
    }
    println!("long lived tree of depth {}\t check: {}", n, check(&long));
}
