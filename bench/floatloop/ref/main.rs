// bench/floatloop/ref/main.rs — reference implementation (comparison material, not toolchain).
fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut s = 0.0f64;
    for i in 1..=n {
        let x = i as f64;
        s += 1.0 / (x * x);
    }
    println!("{}", (s * 1000000000000.0) as i64);
}
