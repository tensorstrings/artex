// bench/list_sum/ref/main.rs — reference implementation (comparison material, not toolchain).
fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let mut xs: Vec<i64> = Vec::new();
    for i in 0..n {
        xs.push((i * 7) % 1000);
    }
    let s: i64 = xs.iter().sum();
    println!("{} {}", xs.len(), s);
}
