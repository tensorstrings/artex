// bench/dict_str/ref/main.rs — reference implementation (comparison material, not toolchain).
// std HashMap with its default (SipHash) hasher, String keys.
use std::collections::HashMap;

fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let m = if n / 2 < 1 { 1 } else { n / 2 };
    let mut d: HashMap<String, i64> = HashMap::new();
    let mut distinct = 0;
    for i in 0..n {
        let k = format!("k{}", (i * 7919) % m);
        let e = d.entry(k).or_insert_with(|| {
            distinct += 1;
            0
        });
        *e += 1;
    }
    let mut total = 0;
    for j in 0..n {
        total += d.get(&format!("k{}", j)).copied().unwrap_or(0);
    }
    println!("{} {}", distinct, total);
}
