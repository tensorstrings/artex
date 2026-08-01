#!/usr/bin/env python3
"""Poseidon2 parameter generation for the native .ax proving system (artex-4gf → artex-3p7v.2 →
artex-3p7v.3: the Plonky3-compat swap, ADR-0103).

The permutation is **Poseidon2-BabyBear-16, exactly Plonky3's instance** (`default_babybear_
poseidon2_16`), giving the stack EXTERNAL reference vectors. Provenance, all self-checked here:

  1. round numbers: brute-force minimal (R_F, R_P) satisfying the Poseidon paper's statistical /
     interpolation / Groebner inequalities for x^7 over BabyBear + the reference margin
     (R_F += 2, R_P·1.075) — asserted == (8, 13), the instance's round counts.
  2. round constants: the 80-bit Grain LFSR (taps 62,51,38,23,13,0; field=1, sbox=0, n=31, t=16,
     R_F=8, R_P=13; 160 warmup; self-shrinking; 31-bit MSB-first draws rejection-sampled < p),
     drawn in Plonky3's `generate_constants.py` order — 4×16 external-initial, 13 internal,
     4×16 external-final — and asserted equal to the constants checked into
     `Plonky3/baby-bear/src/poseidon2.rs` (embedded below).
  3. matrices: M_E = circ(2·M4, M4, …) with the fast M4 = [[2,3,1,1],[1,2,3,1],[1,1,2,3],
     [3,1,1,2]] (a fixed public constant); M_I = J + Diag(V) with Plonky3's OPTIMIZED diagonal
     V = [-2, 1, 2, 1/2, 3, 4, -1/2, -3, -4, 1/2^8, 1/4, 1/8, 1/2^27, -1/2^8, -1/16, -1/2^27]
     (hand-picked for vectorization, published + minpoly-checked upstream; pinned here by the KAT).
  4. the KAT: the permutation is asserted against Plonky3's checked-in width-16 test vector
     (`test_default_babybear_poseidon2_width_16`) — the external cross-check that seals 2 + 3.

The SPONGE shape is unchanged from ADR-0101 (permutation-agnostic by design): rate 8 /
capacity 8, 8-element digests, 10*-padded absorb, truncated-perm compression, frame-tagged
duplex transcript. Emits the .ax-ready constant lines for poseidon.ax and every downstream test
pin (permutation KAT / compress / hash / transcript / merkle / mtrace vectors).
"""
from math import ceil, floor, log, gcd

P = 2013265921          # BabyBear
ALPHA = 7
T = 16
RATE = 8
DG = 8                  # digest length (field elements)
M = 128
N_BITS = 31

# ── 1. round numbers (calc_round_numbers.py, alpha > 0 branch, verbatim inequalities) ──
def sat_inequiv(p, t, R_F, R_P, alpha, M):
    n = ceil(log(p, 2))
    R_F_1 = 6 if M <= (floor(log(p, 2) - ((alpha - 1) / 2.0))) * (t + 1) else 10   # statistical
    R_F_2 = 1 + ceil(log(2, alpha) * min(M, n)) + ceil(log(t, alpha)) - R_P        # interpolation
    R_F_3 = 1 + (log(2, alpha) * min(M / 3.0, log(p, 2) / 2.0)) - R_P              # Groebner 1
    R_F_4 = t - 1 + min((log(2, alpha) * M) / float(t + 1), (log(2, alpha) * log(p, 2)) / 2.0) - R_P  # Groebner 2
    return R_F >= max(ceil(R_F_1), ceil(R_F_2), ceil(R_F_3), ceil(R_F_4))

def round_numbers(p, t, alpha, M):
    best = None
    for R_P_t in range(1, 500):
        for R_F_t in range(4, 100, 2):
            if sat_inequiv(p, t, R_F_t, R_P_t, alpha, M):
                R_F, R_P = R_F_t + 2, int(ceil(R_P_t * 1.075))     # the reference security margin
                cost = t * R_F + R_P
                if best is None or cost < best[0] or (cost == best[0] and R_F < best[1]):
                    best = (cost, R_F, R_P)
    return best[1], best[2]

R_F, R_P = round_numbers(P, T, ALPHA, M)
assert (R_F, R_P) == (8, 13), "round-number derivation disagrees with the Poseidon2-BabyBear-16 instance"
assert gcd(ALPHA, P - 1) == 1, "alpha does not permute GF(p)"

# ── 2. Grain LFSR round constants, Plonky3 draw order ──
def grain_bits(field, sbox, n, t, r_f, r_p):
    bits = []
    for val, width in ((field, 2), (sbox, 4), (n, 12), (t, 12), (r_f, 10), (r_p, 10)):
        bits += [int(b) for b in bin(val)[2:].zfill(width)]
    bits += [1] * 30
    assert len(bits) == 80
    def update():
        nb = bits[62] ^ bits[51] ^ bits[38] ^ bits[23] ^ bits[13] ^ bits[0]
        bits.pop(0); bits.append(nb)
        return nb
    for _ in range(160):
        update()
    while True:                       # self-shrinking: pairs (control, value); emit value iff control=1
        nb = update()
        while nb == 0:
            update()
            nb = update()
        yield update()

_gen = grain_bits(1, 0, N_BITS, T, R_F, R_P)
def field_draw():
    while True:
        v = 0
        for _ in range(N_BITS):
            v = (v << 1) | next(_gen)
        if v < P:
            return v

_raw = [field_draw() for _ in range(R_F * T + R_P)]
RC_EXT_INIT = [_raw[r * T:(r + 1) * T] for r in range(R_F // 2)]
RC_INT = _raw[(R_F // 2) * T:(R_F // 2) * T + R_P]
RC_EXT_FINAL = [_raw[(R_F // 2) * T + R_P + r * T:(R_F // 2) * T + R_P + (r + 1) * T] for r in range(R_F // 2)]

# the constants checked into Plonky3/baby-bear/src/poseidon2.rs — the Grain draw must reproduce them.
_P3_EXT_INIT = [
 [0x69cbb6af,0x46ad93f9,0x60a00f4e,0x6b1297cd,0x23189afe,0x732e7bef,0x72c246de,0x2c941900,0x0557eede,0x1580496f,0x3a3ea77b,0x54f3f271,0x0f49b029,0x47872fe1,0x221e2e36,0x1ab7202e],
 [0x487779a6,0x3851c9d8,0x38dc17c0,0x209f8849,0x268dcee8,0x350c48da,0x5b9ad32e,0x0523272b,0x3f89055b,0x01e894b2,0x13ddedde,0x1b2ef334,0x7507d8b4,0x6ceeb94e,0x52eb6ba2,0x50642905],
 [0x05453f3f,0x06349efc,0x6922787c,0x04bfff9c,0x768c714a,0x3e9ff21a,0x15737c9c,0x2229c807,0x0d47f88c,0x097e0ecc,0x27eadba0,0x2d7d29e4,0x3502aaa0,0x0f475fd7,0x29fbda49,0x018afffd],
 [0x0315b618,0x6d4497d1,0x1b171d9e,0x52861abd,0x2e5d0501,0x3ec8646c,0x6e5f250a,0x148ae8e6,0x17f5fa4a,0x3e66d284,0x0051aa3b,0x483f7913,0x2cfe5f15,0x023427ca,0x2cc78315,0x1e36ea47],
]
_P3_INT = [0x5a8053c0,0x693be639,0x3858867d,0x19334f6b,0x128f0fd8,0x4e2b1ccb,0x61210ce0,0x3c318939,0x0b5b2f22,0x2edb11d5,0x213effdf,0x0cac4606,0x241af16d]
_P3_EXT_FINAL = [
 [0x7290a80d,0x6f7e5329,0x598ec8a8,0x76a859a0,0x6559e868,0x657b83af,0x13271d3f,0x1f876063,0x0aeeae37,0x706e9ca6,0x46400cee,0x72a05c26,0x2c589c9e,0x20bd37a7,0x6a2d3d10,0x20523767],
 [0x5b8fe9c4,0x2aa501d6,0x1e01ac3e,0x1448bc54,0x5ce5ad1c,0x4918a14d,0x2c46a83f,0x4fcf6876,0x61d8d5c8,0x6ddf4ff9,0x11fda4d3,0x02933a8f,0x170eaf81,0x5a9c314f,0x49a12590,0x35ec52a1],
 [0x58eb1611,0x5e481e65,0x367125c9,0x0eba33ba,0x1fc28ded,0x066399ad,0x0cbec0ea,0x75fd1af0,0x50f5bf4e,0x643d5f41,0x6f4fe718,0x5b3cbbde,0x1e3afb3e,0x296fb027,0x45e1547b,0x4a8db2ab],
 [0x59986d19,0x30bcdfa3,0x1db63932,0x1d7c2824,0x53b33681,0x0673b747,0x038a98a3,0x2c5bce60,0x351979cd,0x5008fb73,0x547bca78,0x711af481,0x3f93bf64,0x644d987b,0x3c8bcd87,0x608758b8],
]
assert RC_EXT_INIT == _P3_EXT_INIT and RC_INT == _P3_INT and RC_EXT_FINAL == _P3_EXT_FINAL, \
    "Grain draw does not reproduce the Plonky3 checked-in constants"

# ── 3. matrices ──
_i2 = pow(2, P - 2, P)
def _ip2(k): return pow(_i2, k, P)
def _neg(x): return (P - x) % P
# V = [-2, 1, 2, 1/2, 3, 4, -1/2, -3, -4, 1/2^8, 1/4, 1/8, 1/2^27, -1/2^8, -1/16, -1/2^27]
DIAG = [_neg(2), 1, 2, _ip2(1), 3, 4, _neg(_ip2(1)), _neg(3), _neg(4),
        _ip2(8), _ip2(2), _ip2(3), _ip2(27), _neg(_ip2(8)), _neg(_ip2(4)), _neg(_ip2(27))]

def mat4(x):                                 # the fast M4 = [[2,3,1,1],[1,2,3,1],[1,1,2,3],[3,1,1,2]]
    t01 = (x[0] + x[1]) % P
    t23 = (x[2] + x[3]) % P
    t0123 = (t01 + t23) % P
    t01123 = (t0123 + x[1]) % P
    t01233 = (t0123 + x[3]) % P
    return [(t01123 + t01) % P, (t01123 + 2 * x[2]) % P, (t01233 + t23) % P, (t01233 + 2 * x[0]) % P]

def m_e(st):
    out = []
    for i in range(0, T, 4):
        out += mat4(st[i:i + 4])
    sums = [sum(out[j] for j in range(l, T, 4)) % P for l in range(4)]
    return [(out[i] + sums[i % 4]) % P for i in range(T)]

def m_i(st):
    s = sum(st) % P
    return [(st[i] * DIAG[i] + s) % P for i in range(T)]

def sbox(x): return pow(x, ALPHA, P)

# ── the permutation (must match poseidon.ax exactly) ──
def perm(st):
    st = m_e([x % P for x in st])
    for r in range(R_F // 2):
        st = m_e([sbox((x + RC_EXT_INIT[r][i]) % P) for i, x in enumerate(st)])
    for r in range(R_P):
        st = m_i([sbox((st[0] + RC_INT[r]) % P)] + st[1:])
    for r in range(R_F // 2):
        st = m_e([sbox((x + RC_EXT_FINAL[r][i]) % P) for i, x in enumerate(st)])
    return st

# ── 4. the external KAT (Plonky3 test_default_babybear_poseidon2_width_16) ──
KAT_IN = [894848333, 1437655012, 1200606629, 1690012884, 71131202, 1749206695, 1717947831,
          120589055, 19776022, 42382981, 1831865506, 724844064, 171220207, 1299207443,
          227047920, 1783754913]
KAT_OUT = [516096821, 90309867, 1101817252, 1660784290, 360715097, 1789519026, 1788910906,
           563338433, 319524748, 1741414159, 1650859320, 894311162, 1121347488, 1692793758,
           1052633829, 1344246938]
assert perm(KAT_IN) == KAT_OUT, "permutation disagrees with the Plonky3 width-16 KAT"

# ── the sponge / digest layer (must match poseidon.ax exactly; ADR-0101 shape, unchanged) ──
def dg_of(x): return [x % P] + [0] * (DG - 1)
def compress(a, b): return perm(a + b)[:DG]          # truncated-permutation 2-to-1

def poseidon_hash(xs):
    padded = [x % P for x in xs] + [1]
    while len(padded) % RATE != 0:
        padded.append(0)
    st = [0] * T
    for i in range(0, len(padded), RATE):
        st = perm([(st[j] + padded[i + j]) % P for j in range(RATE)] + st[RATE:])
    return st[:DG]

TAG_SCALAR, TAG_SQUEEZE, TAG_DIGEST = 1, 2, 3
def ts_init(): return [0] * T
def _tagged(st, tag): return st[:T - 1] + [(st[T - 1] + tag) % P]
def ts_absorb(st, m):
    st = [(st[0] + m) % P] + st[1:]
    return perm(_tagged(st, TAG_SCALAR))
def ts_absorb_digest(st, d):
    st = [(st[j] + d[j]) % P for j in range(DG)] + st[DG:]
    return perm(_tagged(st, TAG_DIGEST))
def ts_challenge(st):
    st2 = perm(_tagged(st, TAG_SQUEEZE))
    return st2[0], st2
def ts_challenge_of(xs):
    st = ts_init()
    for x in xs:
        st = ts_absorb(st, x)
    return ts_challenge(st)[0]

def mk_root(leaves):
    n = 1
    while n < len(leaves): n *= 2
    lvl = [dg_of(x) for x in leaves] + [dg_of(0)] * (n - len(leaves))
    while len(lvl) > 1:
        lvl = [compress(lvl[i], lvl[i + 1]) for i in range(0, len(lvl), 2)]
    return lvl[0]

def mkd_root(leaves):
    n = 1
    while n < len(leaves): n *= 2
    lvl = leaves + [dg_of(0)] * (n - len(leaves))
    while len(lvl) > 1:
        lvl = [compress(lvl[i], lvl[i + 1]) for i in range(0, len(lvl), 2)]
    return lvl[0]

# mtrace mirror (naive coset DFT — mtrace_tests pins)
def _w(n): return pow(31, (P - 1) // n, P)
def _intt(col):
    n = len(col)
    wi = pow(_w(n), P - 2, P)
    ninv = pow(n, P - 2, P)
    return [ninv * sum(col[j] * pow(wi, i * j, P) for j in range(n)) % P for i in range(n)]
def coset_lde(col, cap, shift):
    cs = _intt(col) + [0] * (cap - len(col))
    return [sum(c * pow(shift * pow(_w(cap), j, P) % P, i, P) for i, c in enumerate(cs)) % P for j in range(cap)]

# ── output ──
print(f"# Poseidon2-BabyBear-16 (Plonky3 instance): R_F={R_F} R_P={R_P} alpha={ALPHA}")
print(f"# sponge: rate={RATE} capacity={T-RATE} digest={DG} (~{(DG*N_BITS)//2}-bit collision)")
print("# --- .ax constant lines ---")
def emit_c8(name, vals, prefix):
    chunks = [vals[i:i + 8] for i in range(0, len(vals) - len(vals) % 8, 8)]
    for c, ch in enumerate(chunks):
        prev = "list()" if c == 0 else f"{prefix}{c - 1}"
        head = f"    let {prefix}{c} = " if (c < len(chunks) - 1 or len(vals) % 8 != 0) else "    "
        print(f"{head}ps_c8({prev}, {', '.join(str(v) for v in ch)})")
    rem = vals[len(vals) - len(vals) % 8:]
    if rem:
        expr = f"{prefix}{len(chunks) - 1}"
        for v in rem:
            expr = f"push({expr}, {v})"
        print(f"    {expr}")
print("# ps_rc_ei (external-initial, 4 rounds x 16):")
emit_c8("ei", [v for row in RC_EXT_INIT for v in row], "a")
print("# ps_rc_int (internal, 13):")
emit_c8("int", RC_INT, "b")
print("# ps_rc_ef (external-final, 4 rounds x 16):")
emit_c8("ef", [v for row in RC_EXT_FINAL for v in row], "c")
print("# ps_diag (internal diagonal V, 16):")
emit_c8("dg", DIAG, "d")
print("# --- test pins ---")
print(f"pin KAT perm[0]  = {KAT_OUT[0]} (external, Plonky3)")
p_id = perm(list(range(T)))
print(f"pin perm([0..15])[0]  = {p_id[0]}")
print(f"pin perm([0..15])[15] = {p_id[15]}")
print(f"pin compress(dg 3, dg 5)[0] = {compress(dg_of(3), dg_of(5))[0]}")
print(f"pin compress(dg 3, dg 6)[0] = {compress(dg_of(3), dg_of(6))[0]}")
print(f"pin compress(dg 1, dg 2)[0] = {compress(dg_of(1), dg_of(2))[0]}")
print(f"pin compress(dg 2, dg 1)[0] = {compress(dg_of(2), dg_of(1))[0]}")
h123 = poseidon_hash([1, 2, 3])
print(f"pin hash([1,2,3])[0]  = {h123[0]}")
print(f"pin hash([1,2,3])[7]  = {h123[7]}")
print(f"pin hash([])[0]       = {poseidon_hash([])[0]}")
print(f"pin ts_challenge_of([1,2,3]) = {ts_challenge_of([1, 2, 3])}")
print(f"pin ts_challenge_of([3,2,1]) = {ts_challenge_of([3, 2, 1])}")
print(f"pin empty-ts challenge       = {ts_challenge(ts_init())[0]}")
c1, st1 = ts_challenge(ts_absorb(ts_init(), 7))
print(f"pin c1 after absorb 7        = {c1}")
print(f"pin c2 (next state)          = {ts_challenge(st1)[0]}")
print(f"pin mk_root([1,2,3,4])       = {mk_root([1, 2, 3, 4])}")
print(f"pin mk_root([1,2,3])         = {mk_root([1, 2, 3])}")
# mtrace pins: 3 columns x 2 rows, cap 8, shift 31
ldes = [coset_lde(c, 8, 31) for c in [[3, 0], [5, 0], [7, 0]]]
rows = [[l[q] for l in ldes] for q in range(8)]
leaves = [poseidon_hash(r) for r in rows]
print(f"pin mt leaf[2][0] = {leaves[2][0]}")
print(f"pin mt_root       = {mkd_root(leaves)}")
# the fri_prover final-constant note (cw = ntt([1,2,3,4,0..]), 3 transcript rounds)
def ntt8(coeffs):
    w = pow(31, (P - 1) // 8, P)
    return [sum(c * pow(w, i * j, P) for i, c in enumerate(coeffs)) % P for j in range(8)]
cw = ntt8([1, 2, 3, 4, 0, 0, 0, 0])
st = ts_init()
for _ in range(3):
    rt = mk_root(cw)
    st2 = ts_absorb_digest(st, rt)
    beta, st = ts_challenge(st2)
    w = pow(31, (P - 1) // len(cw), P)
    half = len(cw) // 2
    inv2 = pow(2, P - 2, P)
    nxt = []
    for j in range(half):
        x = pow(w, j, P)
        a, b = cw[j], cw[j + half]
        ev = (a + b) * inv2 % P
        od = (a - b) * inv2 % P * pow(x, P - 2, P) % P
        nxt.append((ev + beta * od) % P)
    cw = nxt
print(f"note fri_prove final constant (cw=[1,2,3,4] blowup 2, 3 rounds) = {cw[0]}")
print("all self-checks passed")
