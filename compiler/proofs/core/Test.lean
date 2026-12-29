import Core
/-
Two comparisons of the model with the real compiler and interpreter. Tests, not proofs. Run by check.sh.

  lean --run Test.lean ops          a program with one function for each operator
  lean --run Test.lean seqs F.ll    compare the instructions `ax emit` wrote for it with the `Seq` data
  lean --run Test.lean gen S N      N random checked programs from seed S, each with the output `eval` gives
-/
namespace Artex

deriving instance Inhabited for Op, Ty, Val, Expr, Fn

/-! ### The sequences against the emitted text -/

def Op.sym : Op → String
  | .add => "+" | .sub => "-" | .mul => "*" | .div => "/" | .rem => "%" | .lt => "<" | .le => "<=" | .gt => ">"
  | .ge => ">=" | .eq => "==" | .ne => "!="

def Arg.txt (ops : List String) : Arg → String
  | .r i => ops.getD i s!"%{i}"
  | .c x => toString x.toInt

def Trap.txt : Trap → String
  | .ovf o => s!"@ax_rt_ovf_{o.sym.front.toNat}"
  | .div0 o => s!"@ax_rt_div0_{o.sym.front.toNat}"

def Ins.txt (ops : List String) (n : Nat) : Ins → String
  | .bin o a b =>
    let m := match o with | .add => "add" | .ashr => "ashr" | .shl => "shl" | .or => "or" | .sdiv => "sdiv" | .srem => "srem"
    s!"%{n} = {m} i64 {a.txt ops}, {b.txt ops}"
  | .ovf o a b =>
    let m := match o with | .sadd => "sadd" | .ssub => "ssub" | .smul => "smul"
    "%" ++ toString n ++ " = call {i64, i1} @llvm." ++ m ++ s!".with.overflow.i64(i64 {a.txt ops}, i64 {b.txt ops})"
  | .ext0 r => "%" ++ toString n ++ " = extractvalue {i64, i1} %" ++ toString r ++ ", 0"
  | .ext1 r => "%" ++ toString n ++ " = extractvalue {i64, i1} %" ++ toString r ++ ", 1"
  | .icmp p a b =>
    let m := match p with | .eq => "eq" | .ne => "ne" | .slt => "slt" | .sle => "sle" | .sgt => "sgt" | .sge => "sge"
    s!"%{n} = icmp {m} i64 {a.txt ops}, {b.txt ops}"
  | .sel r x y => s!"%{n} = select i1 %{r}, i64 {x.toInt}, i64 {y.toInt}"
  | .trapIf r t => s!"trap %{r} {t.txt}"

/-- names 0 and 1 are the operands; `ops` is how they are written (`%0`, `%1` or a constant). -/
def Seq.txt (s : Seq) (ops : List String) : List String :=
  let rec go (n : Nat) : List Ins → List String
    | [] => [s!"ret i64 {s.out.txt ops}"]
    | i :: is => i.txt ops n :: go (match i with | .trapIf .. => n | _ => n + 1) is
  go 2 s.code

/-- the straight code of a function: loads name the operands, temporaries are numbered again. `ops` is how many
operands are loaded: a literal operand takes number 1 without a load. -/
def normal (lines : List String) : List String := Id.run do
  let mut names : List (String × String) := []
  let mut n := 2
  let mut cond := ""
  let mut out : List String := []
  for l in lines do
    let sub (l : String) := (names.foldl (fun (l : String) (a, b) => (l.replace (a ++ ",") (b ++ ",")).replace (a ++ ")") (b ++ ")")) (l ++ ",")).dropEnd 1 |>.toString
    if l.contains " = load i64" then
      names := names ++ [((l.splitOn " =").head!, if l.contains "%a.a" then "%0" else "%1")]
    else if l.contains " = alloca" || l.startsWith "store" || l == "unreachable" || l.endsWith ":" || l.trimAscii.isEmpty then
      continue
    else if l.startsWith "br i1" then
      cond := sub ((l.splitOn ",").head!.drop 6).toString
    else if l.contains "@ax_rt_" then
      out := out ++ [s!"trap {cond} @{((l.splitOn "@")[1]!.splitOn "(").head!}"]
    else if l.startsWith "ret" then
      out := out ++ [sub l]
    else
      let name := (l.splitOn " =").head!
      out := out ++ [s!"%{n}" ++ sub (l.drop name.length).toString]
      names := names ++ [(name, s!"%{n}")]
      n := n + 1
  return out

/-- function name, its Artex text, the sequence, the operands. -/
def cases : List (String × String × Seq × List String) :=
  let v := ["%0", "%1"]
  let two (n : String) (o : Op) (s : Seq) := (n, s!"fn {n}(a: i64, b: i64) -> {if isCmp o then "Bool" else "i64"} \{ a {o.sym} b }", s, v)
  [ two "t_add" .add (seqOf .add (.var 0)), two "t_sub" .sub (seqOf .sub (.var 0)), two "t_mul" .mul (seqOf .mul (.var 0)),
    two "t_div" .div (seqOf .div (.var 0)), two "t_rem" .rem (seqOf .rem (.var 0)), two "t_lt" .lt (seqOf .lt (.var 0)),
    two "t_le" .le (seqOf .le (.var 0)), two "t_gt" .gt (seqOf .gt (.var 0)), two "t_ge" .ge (seqOf .ge (.var 0)),
    two "t_eq" .eq (seqOf .eq (.var 0)), two "t_ne" .ne (seqOf .ne (.var 0)),
    ("t_div7", "fn t_div7(a: i64) -> i64 { a / 7 }", seqOf .div (.lit 7), ["%0", toString (tag 7).toInt]),
    ("t_div0", "fn t_div0(a: i64) -> i64 { a / 0 }", seqOf .div (.lit 0), ["%0", toString (tag 0).toInt]),
    ("t_rem7", "fn t_rem7(a: i64) -> i64 { a % 7 }", seqOf .rem (.lit 7), ["%0", toString (tag 7).toInt]),
    ("t_add1", "fn t_add1(a: i64) -> i64 { a + 1 }", seqOf .add (.lit 1), ["%0", toString (tag 1).toInt]) ]

def incText := "fn t_inc(a: i64, b: i64) -> i64 { if a < b { a + 1 } else { 0 } }"

def seqs (path : String) : IO UInt32 := do
  let ls := (← IO.FS.readFile path).splitOn "\n"
  let body (n : String) := (((ls.dropWhile fun l => !(l.startsWith s!"define i64 @ax_{n}(")).drop 1).takeWhile (· != "}"))
  let mut bad := 0
  for (n, _, s, ops) in cases do
    let want := s.txt ops
    let got := normal (body n)
    if got != want then
      bad := bad + 1
      IO.println s!"DIFFERENT {n}\n  model: {want}\n  emitted: {got}"
  -- `x + 1` under `x < b`: one `add .., 2` in the function and no overflow test
  let inc := body "t_inc"
  if (inc.filter fun l => l.contains " = add i64" && l.endsWith ", 2").length != 1 || inc.any (·.contains "overflow") then
    bad := bad + 1
    IO.println s!"DIFFERENT t_inc\n  emitted: {inc}"
  IO.println s!"sequences: {cases.length + 1} compared with the emitted text, {bad} different"
  return if bad == 0 then 0 else 1

/-! ### Random programs -/

abbrev G := StateM Nat
def rnd (n : Nat) : G Nat := do
  let s := (← get) * 6364136223846793005 % 2 ^ 64 + 1442695040888963407
  set (s % 2 ^ 64)
  return (s % 2 ^ 64) / 2 ^ 33 % n
def pick {α : Type} [Inhabited α] (l : List α) : G α := return l[← rnd l.length]!

def lits : List Int := [0, 1, 1, 2, 3, 7, 10, 64, 1000, 2147483648, 3037000499, 3037000500, 2305843009213693952, 4611686018427387902, 4611686018427387903]

/-- an expression of type `t`, of depth at most `d`; `fs` are the functions it may call. -/
partial def gen (P : Prog) (fs : List Nat) (d : Nat) (Γ : List Ty) (t : Ty) : G Expr := do
  let vars := (List.range Γ.length).filter fun i => Γ[i]? == some t
  let leaf : G Expr := do
    if !vars.isEmpty && (← rnd 3) != 0 then return .var (← pick vars)
    match t with | .int => return .lit (← pick lits) | .bool => return .blit ((← rnd 2) == 0)
  if d == 0 then return ← leaf
  let g := gen P fs (d - 1)
  match ← rnd 10 with
  | 0 => leaf
  | 1 => let s ← pick [Ty.int, .int, .bool]; return .letE (← g Γ s) (← g (s :: Γ) t)
  | 2 =>
    -- the shape `if x < b { .. x + 1 .. }`, which drops the overflow test
    let ints := (List.range Γ.length).filter fun i => Γ[i]? == some .int
    if ints.isEmpty then leaf else
      let x ← pick ints
      let up : Expr := if (← rnd 2) == 0 then .bin .add (.var x) (.lit 1) else .bin .add (.lit 1) (.var x)
      let th ← match t with
        | .int => pure (if (← rnd 2) == 0 then up else .bin .sub up (.lit 1))
        | .bool => pure (.bin (← pick [Op.lt, .eq]) up (← g Γ .int))
      return .ite (.bin .lt (.var x) (← g Γ .int)) th (← g Γ t)
  | 3 => return .ite (← g Γ .bool) (← g Γ t) (← g Γ t)
  | 4 | 5 =>
    let fs := fs.filter fun f => (P[f]?.map (·.ret)) == some t
    if fs.isEmpty then leaf else
      let f ← pick fs
      return .call f (← (P[f]!.params.drop 1).foldlM (fun as s => return as ++ [← g Γ s]) [← pick [.lit 0, .lit 1, .lit 3, .lit 6]])
  | _ => match t with
    | .int => return .bin (← pick [Op.add, .sub, .mul, .div, .rem]) (← g Γ .int) (← g Γ .int)
    | .bool =>
      if (← rnd 4) == 0 then return .bin (← pick [Op.eq, .ne]) (← g Γ .bool) (← g Γ .bool)
      return .bin (← pick [Op.lt, .le, .gt, .ge, .eq, .ne]) (← g Γ .int) (← g Γ .int)

/-- three functions. Each counts its first parameter down and calls itself once for each step. -/
def genProg : G Prog := do
  let mut P : Prog := []
  for f in [0, 1, 2] do
    let ps ← (List.replicate (← rnd 3) ()).mapM fun _ => pick [Ty.int, .int, .bool]
    let Γ := Ty.int :: ps
    let ret ← pick [Ty.int, .int, .bool]
    let fs := List.range f
    let base ← gen P fs 3 Γ ret
    let args ← ps.mapM fun s => gen P [] 1 Γ s
    let step ← gen P fs 2 (ret :: Γ) ret
    let self := Expr.call f (.bin .sub (.var 0) (.lit 1) :: args)
    P := P ++ [{ params := Γ, ret, body := .ite (.bin .lt (.var 0) (.lit 1)) base (.letE self step) }]
  return P

def Ty.txt : Ty → String | .int => "i64" | .bool => "Bool"

/-- the text of an expression under `n` names: variable `i` is written `v(n-1-i)`. -/
partial def src (n : Nat) : Expr → String
  | .lit k => toString k
  | .blit b => toString b
  | .var i => s!"v{n - 1 - i}"
  | .bin o a b => s!"({src n a} {o.sym} {src n b})"
  | .letE a b => s!"(\{ let v{n} = {src n a}\n {src (n + 1) b} })"
  | .ite c t e => s!"(if {src n c} \{ {src n t} } else \{ {src n e} })"
  | .call f as => s!"f{f}({", ".intercalate (as.map (src n))})"

def Prog.src (P : Prog) : String :=
  -- the parameter that is de Bruijn 0 comes first in the text, so parameter j is written v(m-1-j)
  String.join (P.zipIdx.map fun (d, f) =>
    let m := d.params.length
    let ps := d.params.zipIdx.map fun (t, j) => s!"v{m - 1 - j}: {t.txt}"
    s!"fn f{f}({", ".intercalate ps}) -> {d.ret.txt} \{ {Artex.src m d.body} }\n")

def deathText : Trap → String
  | .ovf o => s!"integer overflow in `{o.sym}`"
  | .div0 o => s!"integer division by zero in `{o.sym}`"

end Artex
open Artex

def main (args : List String) : IO UInt32 := do
  match args with
  | ["ops"] =>
    for (_, t, _, _) in cases do IO.println t
    IO.println incText
    -- a function nothing calls is not emitted
    let use (n : String) (k : Nat) (b : Bool) := let c := s!"{n}({", ".intercalate (List.replicate k "9")})"; s!"  print({if b then s!"if {c} \{ 1 } else \{ 0 }" else c})\n"
    IO.println ("fn main() -> i64 {\n" ++ String.join (cases.map fun (n, t, _, _) => use n ((t.splitOn ": i64").length - 1) (t.contains "Bool")) ++ use "t_inc" 2 false ++ "0 }")
    return 0
  | ["seqs", f] => seqs f
  | ["gen", dir, seed, n] =>
    let mut s := seed.toNat!
    let mut traps := 0
    let mut values := 0
    let mut late := 0
    for i in [0:n.toNat!] do
      let (P, s') := genProg.run s
      s := s'
      unless checkProg P do throw (IO.userError s!"generator: program {i} is not well typed")
      let mut main := ""
      let mut want := ""
      let mut dead := false
      for j in [0:14] do
        if dead then break
        let (t, s1) := (pick [Ty.int, .bool]).run s
        let (e, s2) := (gen P [0, 1, 2] 3 [] t).run s1
        s := s2
        unless infer P [] e == some t do throw (IO.userError s!"generator: an expression of program {i} is not well typed")
        let r := eval P 400 [] e
        let low := lowEval (compileProg P) 400 [] (compile [] e)
        unless low == r.map enc do throw (IO.userError "the theorem is false")
        let line := s!"print({match t with | .int => src 0 e | .bool => s!"if {src 0 e} \{ 1 } else \{ 0 }"})\n"
        match r with
        | .val (.int k) => main := main ++ line; want := want ++ s!"{k}\n"; values := values + 1
        | .val (.bool b) => main := main ++ line; want := want ++ (if b then "1\n" else "0\n"); values := values + 1
        | .trap tr => if j > 9 then main := main ++ line; want := want ++ s!"error: {deathText tr}\n"; dead := true; traps := traps + 1
        | .timeout => late := late + 1
        | .stuck => throw (IO.userError "a checked expression got stuck")
      IO.FS.writeFile s!"{dir}/p{i}.ax" (Prog.src P ++ "fn main() -> i64 {\n" ++ main ++ "0 }\n")
      IO.FS.writeFile s!"{dir}/p{i}.want" want
    IO.println s!"programs: {n}, with {values} values and {traps} traps by the model; {late} expressions left out (clock ran out)"
    return 0
  | _ => IO.eprintln "ops | seqs F.ll | gen DIR SEED N"; return 2
