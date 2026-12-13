// bench/strscan/ref/main.rs — reference implementation (comparison material, not toolchain).
fn main() {
    let args: Vec<String> = std::env::args().collect();
    let passes: i64 = args[1].parse().unwrap();
    let s = std::fs::read_to_string(&args[2]).unwrap();
    let (mut lines, mut digits, mut dsum, mut colons) = (0i64, 0i64, 0i64, 0i64);
    for _ in 0..passes {
        for &b in s.as_bytes() {
            if b == b'\n' {
                lines += 1;
            } else if b.is_ascii_digit() {
                digits += 1;
                dsum += (b - b'0') as i64;
            } else if b == b':' {
                colons += 1;
            }
        }
    }
    println!("{} {} {} {}", lines, digits, dsum, colons);
}
