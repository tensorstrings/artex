// bench/effect_resume/ref/main.rs — reference implementation (comparison material, not toolchain).
// The natural Rust equivalent of a tail-resumptive handler: a callback (`&dyn Fn`, so the
// handler is chosen at run time as an Artex `with` is).
fn work(n: i64, tick: &dyn Fn(i64) -> i64) -> i64 {
    let mut s = 0;
    for i in 0..n {
        s += tick(i);
    }
    s
}

fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    println!("{}", work(n, &|i| i % 7));
}
