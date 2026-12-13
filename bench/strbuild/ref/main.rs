// bench/strbuild/ref/main.rs — reference implementation (comparison material, not toolchain).
use std::fmt::Write;

fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut s = String::new();
    for i in 0..n {
        write!(s, "{},", i).unwrap();
    }
    println!("{} {}", s.len(), &s[s.len() - 12..]);
}
