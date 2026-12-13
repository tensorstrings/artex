// bench/enum_interp/ref/main.rs — reference implementation (comparison material, not toolchain).
enum Expr {
    Lit(i64),
    Var,
    Add(Box<Expr>, Box<Expr>),
    Sub(Box<Expr>, Box<Expr>),
    Mul(Box<Expr>, Box<Expr>),
}
use Expr::*;

fn eval(e: &Expr, x: i64) -> i64 {
    match e {
        Lit(v) => *v,
        Var => x,
        Add(a, b) => eval(a, x) + eval(b, x),
        Sub(a, b) => eval(a, x) - eval(b, x),
        Mul(a, b) => eval(a, x) * eval(b, x),
    }
}

fn b(e: Expr) -> Box<Expr> {
    Box::new(e)
}

fn main() {
    let n: i64 = std::env::args().nth(1).unwrap().parse().unwrap();
    let e = Add(
        b(Mul(b(Add(b(Var), b(Lit(3)))), b(Sub(b(Var), b(Lit(2)))))),
        b(Sub(b(Mul(b(Lit(5)), b(Var))), b(Add(b(Lit(7)), b(Mul(b(Var), b(Var))))))),
    );
    let mut s = 0;
    for x in 0..n {
        s += eval(&e, x);
    }
    println!("{}", s);
}
