// bench/effect_abort/ref/main.rs — reference implementation (comparison material, not toolchain).
// The natural Rust equivalent of an aborting Failure: Result.
fn check(i: i64) -> Result<i64, i64> {
    if i % 3 == 0 { Err(i) } else { Ok(i) }
}

fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut s = 0;
    for i in 0..n {
        s += match check(i) {
            Ok(v) => v,
            Err(c) => -c,
        };
    }
    println!("{}", s);
}
