// bench/intloop/ref/main.rs — reference implementation (comparison material, not toolchain).
fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut x: i64 = 1;
    let mut s: i64 = 0;
    for _ in 0..n {
        x = (x * 1103515245 + 12345) % 2147483648;
        s += x / 65536;
    }
    println!("{}", s);
}
