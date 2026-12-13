// bench/closures/ref/main.rs — reference implementation (comparison material, not toolchain).
// Each stage is collected into a Vec to match the other languages' materialised lists
// (a fused iterator chain would skip the allocation entirely).
fn round(xs: &[i64], r: i64) -> i64 {
    let k = r % 7 + 1;
    let ys: Vec<i64> = xs.iter().map(|&x| x * k + r).collect();
    let zs: Vec<i64> = ys.into_iter().filter(|y| y % 3 == 0).collect();
    zs.iter().fold(0, |a, &b| a + b)
}

fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let xs: Vec<i64> = (0..1000).collect();
    let mut s = 0;
    for r in 0..n {
        s += round(&xs, r);
    }
    println!("{}", s);
}
