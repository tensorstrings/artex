@.str0 = private constant [305 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:138:31\0a    |\0a138 |         store_f32(buf, i * 4, itof(get(xs, i)))\0a    |                               ^\0a"
@.str0c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 305, i64 ptrtoint ([305 x i8]* @.str0 to i64)], align 16
@.str2 = private constant [124 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 1 of `load_f32` expects `raw address`, but the Dyn value is "
@.str3 = private constant [165 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:138:46\0a    |\0a138 |         store_f32(buf, i * 4, itof(get(xs, i)))\0a    |                                              ^"
@.str4 = private constant [236 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:139:5\0a    |\0a139 |     }\0a    |     ^\0a"
@.str4c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 236, i64 ptrtoint ([236 x i8]* @.str4 to i64)], align 16
@.str6 = private constant [297 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:138:44\0a    |\0a138 |         store_f32(buf, i * 4, itof(get(xs, i)))\0a    |                                            ^"
@.str6c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 297, i64 ptrtoint ([297 x i8]* @.str6 to i64)], align 16
@.str8 = private constant [73 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:141:1\0a    |\0a141 | }\0a    | ^"
@.str9 = private constant [283 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:144:1\0a    |\0a144 | pub fn vfill(n: i64, x: f32) -> Dyn performs math_fail {\0a    | ^\0a"
@.str9c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 283, i64 ptrtoint ([283 x i8]* @.str9 to i64)], align 16
@.str11 = private constant [233 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:140:12\0a    |\0a140 |     vmk(n, buf)\0a    |            ^"
@.str11c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 233, i64 ptrtoint ([233 x i8]* @.str11 to i64)], align 16
@.str13 = private constant [267 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:186:15\0a    |\0a186 |     for i in 0..vlen(v) {\0a    |               ^\0a"
@.str13c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 267, i64 ptrtoint ([267 x i8]* @.str13 to i64)], align 16
@.str15 = private constant [224 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:187:13\0a    |\0a187 |         out := if i == 0 { concat(out, fstr(load_f32(vbuf(v), i * 4))) } else { concat(out, concat(\22, \22, fstr(load_f32(vbuf(v), i * 4)))) }\0a    |             ^"
@.str16 = private constant [382 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:187:16\0a    |\0a187 |         out := if i == 0 { concat(out, fstr(load_f32(vbuf(v), i * 4))) } else { concat(out, concat(\22, \22, fstr(load_f32(vbuf(v), i * 4)))) }\0a    |                ^\0a"
@.str16c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 382, i64 ptrtoint ([382 x i8]* @.str16 to i64)], align 16
@.str18 = private constant [256 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:186:25\0a    |\0a186 |     for i in 0..vlen(v) {\0a    |                         ^"
@.str18c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 256, i64 ptrtoint ([256 x i8]* @.str18 to i64)], align 16
@.str20 = private constant [245 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:187:34\0a    |\0a187 |         out := if i == 0 { concat(out, fstr(load_f32(vbuf(v), i * 4))) } else { concat(out, concat(\22, \22, fstr(load_f32(vbuf(v), i * 4)))) }\0a    |                                  ^"
@.str21 = private constant [404 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:187:38\0a    |\0a187 |         out := if i == 0 { concat(out, fstr(load_f32(vbuf(v), i * 4))) } else { concat(out, concat(\22, \22, fstr(load_f32(vbuf(v), i * 4)))) }\0a    |                                      ^\0a"
@.str21c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 404, i64 ptrtoint ([404 x i8]* @.str21 to i64)], align 16
@.str23 = private constant [371 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:187:26\0a    |\0a187 |         out := if i == 0 { concat(out, fstr(load_f32(vbuf(v), i * 4))) } else { concat(out, concat(\22, \22, fstr(load_f32(vbuf(v), i * 4)))) }\0a    |                          ^"
@.str23c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 371, i64 ptrtoint ([371 x i8]* @.str23 to i64)], align 16
@.str25 = private constant [260 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:152:14\0a    |\0a152 |         vmk(n, buf)\0a    |              ^\0a"
@.str25c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 260, i64 ptrtoint ([260 x i8]* @.str25 to i64)], align 16
@.str27 = private constant [115 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:159:10\0a    |\0a159 | pub pure fn vlen(v: Dyn) -> i64 {\0a    |          ^"
@.str28 = private constant [277 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:159:17\0a    |\0a159 | pub pure fn vlen(v: Dyn) -> i64 {\0a    |                 ^\0a"
@.str28c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 277, i64 ptrtoint ([277 x i8]* @.str28 to i64)], align 16
@.str30 = private constant [239 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:159:1\0a    |\0a159 | pub pure fn vlen(v: Dyn) -> i64 {\0a    | ^"
@.str30c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 239, i64 ptrtoint ([239 x i8]* @.str30 to i64)], align 16
@.str32 = private constant [134 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:159:29\0a    |\0a159 | pub pure fn vlen(v: Dyn) -> i64 {\0a    |                             ^"
@.str33 = private constant [244 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:160:5\0a    |\0a160 |     get(v, 0)\0a    |     ^\0a"
@.str33c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 244, i64 ptrtoint ([244 x i8]* @.str33 to i64)], align 16
@.str35 = private constant [265 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:159:26\0a    |\0a159 | pub pure fn vlen(v: Dyn) -> i64 {\0a    |                          ^"
@.str35c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 265, i64 ptrtoint ([265 x i8]* @.str35 to i64)], align 16
@.str37 = private constant [291 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:170:32\0a    |\0a170 |         load_f32(vbuf(v), i * 4)\0a    |                                ^\0a"
@.str37c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 291, i64 ptrtoint ([291 x i8]* @.str37 to i64)], align 16
@.str39 = private constant [115 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:175:14\0a    |\0a175 | pub fn vlist(v: Dyn) -> Dyn {\0a    |              ^"
@.str40 = private constant [273 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:175:17\0a    |\0a175 | pub fn vlist(v: Dyn) -> Dyn {\0a    |                 ^\0a"
@.str40c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 273, i64 ptrtoint ([273 x i8]* @.str40 to i64)], align 16
@.str42 = private constant [242 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:175:8\0a    |\0a175 | pub fn vlist(v: Dyn) -> Dyn {\0a    |        ^"
@.str42c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 242, i64 ptrtoint ([242 x i8]* @.str42 to i64)], align 16
@.str44 = private constant [101 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:176:9\0a    |\0a176 |     var out := list()\0a    |         ^"
@.str45 = private constant [262 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:176:14\0a    |\0a176 |     var out := list()\0a    |              ^\0a"
@.str45c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 262, i64 ptrtoint ([262 x i8]* @.str45 to i64)], align 16
@.str47 = private constant [264 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:175:29\0a    |\0a175 | pub fn vlist(v: Dyn) -> Dyn {\0a    |                             ^"
@.str47c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 264, i64 ptrtoint ([264 x i8]* @.str47 to i64)], align 16
@.str49 = private constant [365 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:216:50\0a    |\0a216 |             store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4), load_f32(vbuf(b), i * 4)))\0a    |                                                  ^\0a"
@.str49c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 365, i64 ptrtoint ([365 x i8]* @.str49 to i64)], align 16
@.str51 = private constant [269 x i8] c"error: integer division by zero in `/` (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:216:59\0a    |\0a216 |             store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4), load_f32(vbuf(b), i * 4)))\0a    |                                                           ^\0a"
@.str51c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 269, i64 ptrtoint ([269 x i8]* @.str51 to i64)], align 16
@.str53 = private constant [374 x i8] c"error: integer overflow in `/` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:216:59\0a    |\0a216 |             store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4), load_f32(vbuf(b), i * 4)))\0a    |                                                           ^\0a"
@.str53c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 374, i64 ptrtoint ([374 x i8]* @.str53 to i64)], align 16
@.str55 = private constant [281 x i8] c"error: integer division by zero in `%` (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:216:71\0a    |\0a216 |             store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4), load_f32(vbuf(b), i * 4)))\0a    |                                                                       ^\0a"
@.str55c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 281, i64 ptrtoint ([281 x i8]* @.str55 to i64)], align 16
@.str57 = private constant [117 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 3 of `store_f32` expects `f64`, but the Dyn value is "
@.str58 = private constant [215 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:216:55\0a    |\0a216 |             store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4), load_f32(vbuf(b), i * 4)))\0a    |                                                       ^"
@lvr.ax_$loop$t_dot$1 = internal thread_local global [2 x i64] zeroinitializer
@.str60 = private constant [340 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:237:43\0a    |\0a237 |         acc := fadd(acc, fmul(load_f32(a, i * 4), load_f32(b, i * 4)))\0a    |                                           ^\0a"
@.str60c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 340, i64 ptrtoint ([340 x i8]* @.str60 to i64)], align 16
@.str62 = private constant [307 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:237:31\0a    |\0a237 |         acc := fadd(acc, fmul(load_f32(a, i * 4), load_f32(b, i * 4)))\0a    |                               ^"
@.str62c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 307, i64 ptrtoint ([307 x i8]* @.str62 to i64)], align 16
@.str64 = private constant [360 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:237:63\0a    |\0a237 |         acc := fadd(acc, fmul(load_f32(a, i * 4), load_f32(b, i * 4)))\0a    |                                                               ^\0a"
@.str64c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 360, i64 ptrtoint ([360 x i8]* @.str64 to i64)], align 16
@.str66 = private constant [327 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:237:51\0a    |\0a237 |         acc := fadd(acc, fmul(load_f32(a, i * 4), load_f32(b, i * 4)))\0a    |                                                   ^"
@.str66c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 327, i64 ptrtoint ([327 x i8]* @.str66 to i64)], align 16
@.str68 = private constant [339 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:144:56\0a    |\0a144 | pub fn vfill(n: i64, x: f32) -> Dyn performs math_fail {\0a    |                                                        ^\0a"
@.str68c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 339, i64 ptrtoint ([339 x i8]* @.str68 to i64)], align 16
@.str70 = private constant [3 x i8] c"0.0"
@.str70c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str70 to i64)], align 16
@.fvc72 = private global double 0.0
@.fvc72.k = private global i1 false
@.str74 = private constant [3 x i8] c"0.0"
@.str74c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str74 to i64)], align 16
@.str76 = private constant [252 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:204:10\0a    |\0a204 |     vmk(n, buf)\0a    |          ^\0a"
@.str76c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 252, i64 ptrtoint ([252 x i8]* @.str76 to i64)], align 16
@.str78 = private constant [157 x i8] c"\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:207:1\0a    |\0a207 | /// a fresh vec of `f(a[i], b[i])` \e2\80\94 the explicit two-subject combinator. Same-N is\0a    | ^"
@.str79 = private constant [275 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:136:24\0a    |\0a136 |     let buf = vnewbuf(n)\0a    |                        ^\0a"
@.str79c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 275, i64 ptrtoint ([275 x i8]* @.str79 to i64)], align 16
@.str81 = private constant [268 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:184:13\0a    |\0a184 | pub fn vstr(v: Dyn) -> Str {\0a    |             ^\0a"
@.str81c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 268, i64 ptrtoint ([268 x i8]* @.str81 to i64)], align 16
@.str83 = private constant [270 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:149:20\0a    |\0a149 |         for i in 0..n {\0a    |                    ^\0a"
@.str83c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 270, i64 ptrtoint ([270 x i8]* @.str83 to i64)], align 16
@.str85 = private constant [13 x i8] c"error: index "
@.str85c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 13, i64 ptrtoint ([13 x i8]* @.str85 to i64)], align 16
@.str87 = private constant [42 x i8] c" out of bounds for the dim-carried length "
@.str87c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 42, i64 ptrtoint ([42 x i8]* @.str87 to i64)], align 16
@.str89 = private constant [36 x i8] c" (runtime bounds guard, ADR-0136 L3)"
@.str89c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 36, i64 ptrtoint ([36 x i8]* @.str89 to i64)], align 16
@.str91 = private constant [114 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 2 of `concat` expects `Str`, but the Dyn value is "
@.str92 = private constant [127 x i8] c"\0a  --> /home/dlrud/artex-next/lib/std/vec.ax:93:30\0a   |\0a93 |     push(push(list(), n), buf)\0a   |                              ^"
@.str93 = private constant [255 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:168:9\0a    |\0a168 |         math_fail(1)\0a    |         ^\0a"
@.str93c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 255, i64 ptrtoint ([255 x i8]* @.str93 to i64)], align 16
@.str95 = private constant [3 x i8] c"1.0"
@.str95c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str95 to i64)], align 16
@.str97 = private constant [350 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> bench/mlir/today.ax:8:54\0a  |\0a8 | fn gen(i: i64, s: i64) -> f32 { fadd(1.0, fdiv(itof((i * 7919 + s * 104729) % 65536), 65536.0)) }\0a  |                                                      ^\0a"
@.str97c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 350, i64 ptrtoint ([350 x i8]* @.str97 to i64)], align 16
@.str99 = private constant [361 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> bench/mlir/today.ax:8:65\0a  |\0a8 | fn gen(i: i64, s: i64) -> f32 { fadd(1.0, fdiv(itof((i * 7919 + s * 104729) % 65536), 65536.0)) }\0a  |                                                                 ^\0a"
@.str99c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 361, i64 ptrtoint ([361 x i8]* @.str99 to i64)], align 16
@.str101 = private constant [350 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> bench/mlir/today.ax:8:54\0a  |\0a8 | fn gen(i: i64, s: i64) -> f32 { fadd(1.0, fdiv(itof((i * 7919 + s * 104729) % 65536), 65536.0)) }\0a  |                                                      ^\0a"
@.str101c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 350, i64 ptrtoint ([350 x i8]* @.str101 to i64)], align 16
@.str103 = private constant [7 x i8] c"65536.0"
@.str103c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 7, i64 ptrtoint ([7 x i8]* @.str103 to i64)], align 16
@.str105 = private constant [111 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 1 of `gen` expects `i64`, but the Dyn value is "
@.str106 = private constant [24 x i8] c"; write `bool_to_int(x)`"
@.str107 = private constant [185 x i8] c"\0a  --> bench/mlir/today.ax:56:42\0a   |\0a56 |     vecs(vec_tabulate(1024, fn(i) => gen(i, 1)), vec_tabulate(1024, fn(i) => gen(i, 2)), 1000)\0a   |                                          ^"
@.str108 = private constant [225 x i8] c"\0a  --> bench/mlir/today.ax:56:82\0a   |\0a56 |     vecs(vec_tabulate(1024, fn(i) => gen(i, 1)), vec_tabulate(1024, fn(i) => gen(i, 2)), 1000)\0a   |                                                                                  ^"
@.str109 = private constant [186 x i8] c"\0a  --> bench/mlir/today.ax:57:43\0a   |\0a57 |     vecs(vec_tabulate(65536, fn(i) => gen(i, 1)), vec_tabulate(65536, fn(i) => gen(i, 2)), 16)\0a   |                                           ^"
@.str110 = private constant [227 x i8] c"\0a  --> bench/mlir/today.ax:57:84\0a   |\0a57 |     vecs(vec_tabulate(65536, fn(i) => gen(i, 1)), vec_tabulate(65536, fn(i) => gen(i, 2)), 16)\0a   |                                                                                    ^"
@.str111 = private constant [191 x i8] c"\0a  --> bench/mlir/today.ax:58:45\0a   |\0a58 |     vecs(vec_tabulate(4194304, fn(i) => gen(i, 1)), vec_tabulate(4194304, fn(i) => gen(i, 2)), 1)\0a   |                                             ^"
@.str112 = private constant [234 x i8] c"\0a  --> bench/mlir/today.ax:58:88\0a   |\0a58 |     vecs(vec_tabulate(4194304, fn(i) => gen(i, 1)), vec_tabulate(4194304, fn(i) => gen(i, 2)), 1)\0a   |                                                                                        ^"
@.str113 = private constant [367 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:59:47\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                               ^\0a"
@.str113c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 367, i64 ptrtoint ([367 x i8]* @.str113 to i64)], align 16
@.str115 = private constant [370 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:59:47\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                               ^\0a"
@.str115c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 370, i64 ptrtoint ([370 x i8]* @.str115 to i64)], align 16
@.str117 = private constant [367 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:59:47\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                               ^\0a"
@.str117c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 367, i64 ptrtoint ([367 x i8]* @.str117 to i64)], align 16
@.str119 = private constant [370 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:59:47\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                               ^\0a"
@.str119c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 370, i64 ptrtoint ([370 x i8]* @.str119 to i64)], align 16
@.str121 = private constant [212 x i8] c"\0a  --> bench/mlir/today.ax:59:47\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                               ^"
@.str122 = private constant [422 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:59:101\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str122c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 422, i64 ptrtoint ([422 x i8]* @.str122 to i64)], align 16
@.str124 = private constant [425 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:59:101\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str124c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 425, i64 ptrtoint ([425 x i8]* @.str124 to i64)], align 16
@.str126 = private constant [422 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:59:101\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str126c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 422, i64 ptrtoint ([422 x i8]* @.str126 to i64)], align 16
@.str128 = private constant [425 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:59:101\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str128c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 425, i64 ptrtoint ([425 x i8]* @.str128 to i64)], align 16
@.str130 = private constant [267 x i8] c"\0a  --> bench/mlir/today.ax:59:101\0a   |\0a59 |     mats(mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 1)), mat_tabulate(16, 16, fn(i, j) => gen(i * 16 + j, 2)))\0a   |                                                                                                     ^"
@.str131 = private constant [367 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:60:47\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                               ^\0a"
@.str131c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 367, i64 ptrtoint ([367 x i8]* @.str131 to i64)], align 16
@.str133 = private constant [370 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:60:47\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                               ^\0a"
@.str133c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 370, i64 ptrtoint ([370 x i8]* @.str133 to i64)], align 16
@.str135 = private constant [367 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:60:47\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                               ^\0a"
@.str135c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 367, i64 ptrtoint ([367 x i8]* @.str135 to i64)], align 16
@.str137 = private constant [370 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:60:47\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                               ^\0a"
@.str137c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 370, i64 ptrtoint ([370 x i8]* @.str137 to i64)], align 16
@.str139 = private constant [212 x i8] c"\0a  --> bench/mlir/today.ax:60:47\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                               ^"
@.str140 = private constant [422 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:60:101\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str140c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 422, i64 ptrtoint ([422 x i8]* @.str140 to i64)], align 16
@.str142 = private constant [425 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:60:101\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str142c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 425, i64 ptrtoint ([425 x i8]* @.str142 to i64)], align 16
@.str144 = private constant [422 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:60:101\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str144c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 422, i64 ptrtoint ([422 x i8]* @.str144 to i64)], align 16
@.str146 = private constant [425 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:60:101\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                                                                                     ^\0a"
@.str146c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 425, i64 ptrtoint ([425 x i8]* @.str146 to i64)], align 16
@.str148 = private constant [267 x i8] c"\0a  --> bench/mlir/today.ax:60:101\0a   |\0a60 |     mats(mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 1)), mat_tabulate(64, 64, fn(i, j) => gen(i * 64 + j, 2)))\0a   |                                                                                                     ^"
@.str149 = private constant [375 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:61:49\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                 ^\0a"
@.str149c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 375, i64 ptrtoint ([375 x i8]* @.str149 to i64)], align 16
@.str151 = private constant [378 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:61:49\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                 ^\0a"
@.str151c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 378, i64 ptrtoint ([378 x i8]* @.str151 to i64)], align 16
@.str153 = private constant [375 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:61:49\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                 ^\0a"
@.str153c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 375, i64 ptrtoint ([375 x i8]* @.str153 to i64)], align 16
@.str155 = private constant [378 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:61:49\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                 ^\0a"
@.str155c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 378, i64 ptrtoint ([378 x i8]* @.str155 to i64)], align 16
@.str157 = private constant [220 x i8] c"\0a  --> bench/mlir/today.ax:61:49\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                 ^"
@.str158 = private constant [433 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:61:106\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                                                                          ^\0a"
@.str158c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 433, i64 ptrtoint ([433 x i8]* @.str158 to i64)], align 16
@.str160 = private constant [436 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:61:106\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                                                                          ^\0a"
@.str160c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 436, i64 ptrtoint ([436 x i8]* @.str160 to i64)], align 16
@.str162 = private constant [433 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:61:106\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                                                                          ^\0a"
@.str162c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 433, i64 ptrtoint ([433 x i8]* @.str162 to i64)], align 16
@.str164 = private constant [436 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a  --> bench/mlir/today.ax:61:106\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                                                                          ^\0a"
@.str164c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 436, i64 ptrtoint ([436 x i8]* @.str164 to i64)], align 16
@.str166 = private constant [278 x i8] c"\0a  --> bench/mlir/today.ax:61:106\0a   |\0a61 |     mats(mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 1)), mat_tabulate(250, 250, fn(i, j) => gen(i * 250 + j, 2)))\0a   |                                                                                                          ^"
@.str167 = private constant [271 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:149:21\0a    |\0a149 |         for i in 0..n {\0a    |                     ^\0a"
@.str167c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 271, i64 ptrtoint ([271 x i8]* @.str167 to i64)], align 16
@.str169 = private constant [271 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:213:21\0a    |\0a213 |         let n = vlen(a)\0a    |                     ^\0a"
@.str169c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 271, i64 ptrtoint ([271 x i8]* @.str169 to i64)], align 16
@.str171 = private constant [258 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:215:9\0a    |\0a215 |         for i in 0..n {\0a    |         ^\0a"
@.str171c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 258, i64 ptrtoint ([258 x i8]* @.str171 to i64)], align 16
@.str173 = private constant [258 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:215:9\0a    |\0a215 |         for i in 0..n {\0a    |         ^\0a"
@.str173c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 258, i64 ptrtoint ([258 x i8]* @.str173 to i64)], align 16
@.str175 = private constant [345 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:216:30\0a    |\0a216 |             store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4), load_f32(vbuf(b), i * 4)))\0a    |                              ^\0a"
@.str175c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 345, i64 ptrtoint ([345 x i8]* @.str175 to i64)], align 16
@.str177 = private constant [2 x i8] c"m="
@.str177c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 2, i64 ptrtoint ([2 x i8]* @.str177 to i64)], align 16
@.str179 = private constant [17 x i8] c" matmul ns/muladd"
@.str179c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 17, i64 ptrtoint ([17 x i8]* @.str179 to i64)], align 16
@.str181 = private constant [293 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:53:40\0a   |\0a53 |     show(\22m=${n} matmul ns/muladd\22, x, n * n * n)\0a   |                                        ^\0a"
@.str181c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 293, i64 ptrtoint ([293 x i8]* @.str181 to i64)], align 16
@.str183 = private constant [293 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:53:40\0a   |\0a53 |     show(\22m=${n} matmul ns/muladd\22, x, n * n * n)\0a   |                                        ^\0a"
@.str183c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 293, i64 ptrtoint ([293 x i8]* @.str183 to i64)], align 16
@.str185 = private constant [118 x i8] c"error: type mismatch at the dynamic-to-typed boundary: the return value of `min3` expects `i64`, but the Dyn value is "
@.str186 = private constant [151 x i8] c"\0a  --> bench/mlir/today.ax:40:42\0a   |\0a40 | fn min3(a: i64, b: i64, c: i64) -> i64 { min(a, min(b, c)) }\0a   |                                          ^"
@.str187 = private constant [383 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:60\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                            ^\0a"
@.str187c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 383, i64 ptrtoint ([383 x i8]* @.str187 to i64)], align 16
@.str189 = private constant [383 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:60\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                            ^\0a"
@.str189c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 383, i64 ptrtoint ([383 x i8]* @.str189 to i64)], align 16
@.str191 = private constant [382 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:59\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                           ^\0a"
@.str191c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 382, i64 ptrtoint ([382 x i8]* @.str191 to i64)], align 16
@.str193 = private constant [227 x i8] c"\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:59\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                           ^"
@.str193c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 227, i64 ptrtoint ([227 x i8]* @.str193 to i64)], align 16
@.str195 = private constant [361 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:59\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                           ^"
@.str195c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 361, i64 ptrtoint ([361 x i8]* @.str195 to i64)], align 16
@.str197 = private constant [112 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 1 of `fmul` expects `f64`, but the Dyn value is "
@.str198 = private constant [227 x i8] c"\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:59\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                           ^"
@.str199 = private constant [397 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:74\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                                          ^\0a"
@.str199c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 397, i64 ptrtoint ([397 x i8]* @.str199 to i64)], align 16
@.str201 = private constant [397 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:74\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                                          ^\0a"
@.str201c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 397, i64 ptrtoint ([397 x i8]* @.str201 to i64)], align 16
@.str203 = private constant [396 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:73\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                                         ^\0a"
@.str203c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 396, i64 ptrtoint ([396 x i8]* @.str203 to i64)], align 16
@.str205 = private constant [241 x i8] c"\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:73\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                                         ^"
@.str205c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 241, i64 ptrtoint ([241 x i8]* @.str205 to i64)], align 16
@.str207 = private constant [375 x i8] c"error: a byte offset crossed out of bounds for a witnessed f32 handle \e2\80\94 the guard refused the read (the transparent floor, ADR-0147)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:73\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                                         ^"
@.str207c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 375, i64 ptrtoint ([375 x i8]* @.str207 to i64)], align 16
@.str209 = private constant [112 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 2 of `fmul` expects `f64`, but the Dyn value is "
@.str210 = private constant [241 x i8] c"\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:43:73\0a   |\0a43 |     if k < K { mm_cell(a, b, i, j, k + 1, fadd(acc, fmul(a[i * K + k], b[k * N + j]))) } else { acc }\0a   |                                                                         ^"
@.str211 = private constant [125 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 1 of `store_f32` expects `raw address`, but the Dyn value is "
@.str212 = private constant [176 x i8] c"\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:48:31\0a   |\0a48 |             let s = store_f32(c, (i * N + j) * 4, mm_cell(a, b, i, j, 0, 0.0))\0a   |                               ^"
@.str213 = private constant [335 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:48:35\0a   |\0a48 |             let s = store_f32(c, (i * N + j) * 4, mm_cell(a, b, i, j, 0, 0.0))\0a   |                                   ^\0a"
@.str213c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 335, i64 ptrtoint ([335 x i8]* @.str213 to i64)], align 16
@.str215 = private constant [335 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:48:35\0a   |\0a48 |             let s = store_f32(c, (i * N + j) * 4, mm_cell(a, b, i, j, 0, 0.0))\0a   |                                   ^\0a"
@.str215c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 335, i64 ptrtoint ([335 x i8]* @.str215 to i64)], align 16
@.str217 = private constant [335 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/mat.ax:48:35\0a   |\0a48 |             let s = store_f32(c, (i * N + j) * 4, mm_cell(a, b, i, j, 0, 0.0))\0a   |                                   ^\0a"
@.str217c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 335, i64 ptrtoint ([335 x i8]* @.str217 to i64)], align 16
@.str219 = private constant [3 x i8] c"0.0"
@.str219c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str219 to i64)], align 16
@.fvc221 = private global double 0.0
@.fvc221.k = private global i1 false
@.str223 = private constant [3 x i8] c"0.0"
@.str223c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str223 to i64)], align 16
@.str225 = private constant [2 x i8] c"  "
@.str225c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 2, i64 ptrtoint ([2 x i8]* @.str225 to i64)], align 16
@.str227 = private constant [225 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:14:5\0a   |\0a14 |     mono_ns() - t\0a   |     ^\0a"
@.str227c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 225, i64 ptrtoint ([225 x i8]* @.str227 to i64)], align 16
@.str229 = private constant [225 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:20:5\0a   |\0a20 |     mono_ns() - t\0a   |     ^\0a"
@.str229c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 225, i64 ptrtoint ([225 x i8]* @.str229 to i64)], align 16
@.str231 = private constant [3 x i8] c"0.0"
@.str231c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str231 to i64)], align 16
@.str233 = private constant [242 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:27:13\0a   |\0a27 |     let u = mono_ns() - t\0a   |             ^\0a"
@.str233c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 242, i64 ptrtoint ([242 x i8]* @.str233 to i64)], align 16
@.str235 = private constant [225 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:33:5\0a   |\0a33 |     mono_ns() - t\0a   |     ^\0a"
@.str235c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 225, i64 ptrtoint ([225 x i8]* @.str235 to i64)], align 16
@.str237 = private constant [53 x i8] c"std/time: REFUSE \e2\80\94 could not open libc or libSystem"
@.str237c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 53, i64 ptrtoint ([53 x i8]* @.str237 to i64)], align 16
@.str239 = private constant [18 x i8] c"mach_absolute_time"
@.str239c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 18, i64 ptrtoint ([18 x i8]* @.str239 to i64)], align 16
@.str241 = private constant [13 x i8] c"clock_gettime"
@.str241c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 13, i64 ptrtoint ([13 x i8]* @.str241 to i64)], align 16
@.str243 = private constant [43 x i8] c"std/time: REFUSE \e2\80\94 clock_gettime() failed"
@.str243c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 43, i64 ptrtoint ([43 x i8]* @.str243 to i64)], align 16
@.str245 = private constant [274 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/time.ax:49:13\0a   |\0a49 |             sec * 1_000_000_000 + nsec\0a   |             ^\0a"
@.str245c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 274, i64 ptrtoint ([274 x i8]* @.str245 to i64)], align 16
@.str247 = private constant [274 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> /home/dlrud/artex-next/lib/std/time.ax:49:13\0a   |\0a49 |             sec * 1_000_000_000 + nsec\0a   |             ^\0a"
@.str247c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 274, i64 ptrtoint ([274 x i8]* @.str247 to i64)], align 16
@.str249 = private constant [3 x i8] c"0.0"
@.str249c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 3, i64 ptrtoint ([3 x i8]* @.str249 to i64)], align 16
@.str251 = private constant [283 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:144:1\0a    |\0a144 | pub fn vfill(n: i64, x: f32) -> Dyn performs math_fail {\0a    | ^\0a"
@.str251c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 283, i64 ptrtoint ([283 x i8]* @.str251 to i64)], align 16
@.str253 = private constant [318 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> /home/dlrud/artex-next/lib/std/vec.ax:202:33\0a    |\0a202 |         store_f32(buf, i * 4, f(load_f32(vbuf(a), i * 4)))\0a    |                                 ^\0a"
@.str253c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 318, i64 ptrtoint ([318 x i8]* @.str253 to i64)], align 16
@.str255 = private constant [2 x i8] c"n="
@.str255c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 2, i64 ptrtoint ([2 x i8]* @.str255 to i64)], align 16
@.str257 = private constant [17 x i8] c" add   ns/element"
@.str257c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 17, i64 ptrtoint ([17 x i8]* @.str257 to i64)], align 16
@.str259 = private constant [292 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:46:40\0a   |\0a46 |     show(\22n=${n} add   ns/element\22, x, n * reps)\0a   |                                        ^\0a"
@.str259c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 292, i64 ptrtoint ([292 x i8]* @.str259 to i64)], align 16
@.str261 = private constant [2 x i8] c"n="
@.str261c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 2, i64 ptrtoint ([2 x i8]* @.str261 to i64)], align 16
@.str263 = private constant [17 x i8] c" chain ns/element"
@.str263c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 17, i64 ptrtoint ([17 x i8]* @.str263 to i64)], align 16
@.str265 = private constant [292 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:47:40\0a   |\0a47 |     show(\22n=${n} chain ns/element\22, y, n * reps)\0a   |                                        ^\0a"
@.str265c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 292, i64 ptrtoint ([292 x i8]* @.str265 to i64)], align 16
@.str267 = private constant [2 x i8] c"n="
@.str267c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 2, i64 ptrtoint ([2 x i8]* @.str267 to i64)], align 16
@.str269 = private constant [17 x i8] c" dot   ns/element"
@.str269c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 17, i64 ptrtoint ([17 x i8]* @.str269 to i64)], align 16
@.str271 = private constant [292 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> bench/mlir/today.ax:48:40\0a   |\0a48 |     show(\22n=${n} dot   ns/element\22, z, n * reps)\0a   |                                        ^\0a"
@.str271c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 292, i64 ptrtoint ([292 x i8]* @.str271 to i64)], align 16
declare i64 @ax_str_new(i64, i64)
declare i64 @ax_concat(i64, i64)
declare i64 @ax_substr(i64, i64, i64)
declare i64 @ax_rt_substr_eq(i64, i64, i64, i64)
declare i64 @ax_rt_concat3(i64, i64, i64)
declare i64 @ax_rt_concat4(i64, i64, i64, i64)
declare i64 @ax_rt_concat8(i64, i64, i64, i64, i64, i64, i64, i64)
declare i64 @ax_str_to_int(i64) memory(read) nounwind willreturn
declare i64 @ax_int_to_str(i64)
declare i64 @ax_ord_lt(i64, i64)
declare i64 @ax_ord_le(i64, i64)
declare i64 @ax_ord_gt(i64, i64)
declare i64 @ax_ord_ge(i64, i64)
declare i64 @ax_arith_add(i64, i64)
declare i64 @ax_arith_sub(i64, i64)
declare i64 @ax_arith_mul(i64, i64)
declare i64 @ax_arith_div(i64, i64)
declare i64 @ax_arith_mod(i64, i64)
declare i64 @ax_arith_ok(i64, i64, i64)
declare {i64, i1} @llvm.sadd.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.ssub.with.overflow.i64(i64, i64)
declare {i64, i1} @llvm.smul.with.overflow.i64(i64, i64)
declare i64 @ax_ovf_die(i64)
declare i64 @ax_div0_die(i64)
declare i64 @ax_list()
declare i64 @ax_insert_p(i64, i64, i64, i64, i64)
declare i64 @ax_has_p(i64, i64, i64, i64)
declare i64 @ax_read_file_p(i64, i64, i64)
declare i64 @ax_getor(i64, i64, i64)
declare i64 @ax_match_die(i64, i64, i64)
declare i64 @ax_cast_buf(i64) memory(read) nounwind willreturn
declare i64 @ax_cast_tag(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_tup(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_nom(i64, i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_die(i64, i64, i64, i64, i64)
declare i64 @ax_range_die(i64, i64, i64, i64, i64, i64, i64)
declare i64 @ax_cast_dieh(i64, i64, i64, i64, i64, i64, i64)
declare i64 @ax_slice_of(i64, i64, i64)
declare i64 @ax_slice_from(i64, i64)
declare i64 @ax_to_str(i64)
declare i64 @ax_dict()
declare i64 @ax_insert(i64, i64, i64)
declare i64 @ax_has(i64, i64)
declare i64 @ax_keys(i64)
declare i64 @ax_dict_copy(i64)
declare i64 @ax_ctor(i64, i64, i64, i64, i64)
declare i64 @ax_ctor_set(i64, i64, i64)
declare i64 @ax_is_variant(i64, i64, i64) memory(read) nounwind willreturn
declare i64 @ax_set(i64, i64, i64)
declare i64 @ax_make_closure(i64, i64, i64)
declare i64 @ax_cap_dead(i64)
declare i64 @ax_closure_set(i64, i64, i64)
declare i64 @ax_eff_push(i64)
declare i64 @ax_eff_clause(i64, i64, i64)
declare i64 @ax_eff_pop()
declare i64 @ax_eff_perform(i64, i64, i64, i64, i64)
declare i64 @ax_eff_try_run(i64, i64, i64, i64, i64, i64)
declare i64 @ax_eff_with_run(i64, i64, i64, i64, i64, i64)
declare i64 @ax_eff_resume(i64)
declare i64 @ax_eff_perform_directed(i64, i64, i64, i64, i64, i64)
declare i64 @ax_ms_frame(i64, i64, i64)
declare i64 @ax_ms_start(i64)
declare i64 @ax_ms_once(i64)
declare i64 @ax_ms_split(i64, i64, i64)
declare i64 @ax_ms_yield(i64, i64)
declare i64 @ax_ms_post(i64, i64)
declare i64 @ax_ms_drop(i64, i64)
declare i64 @ax_ms_left(i64)
declare i64 @ax_ms_take(i64)
declare i64 @ax_ms_rgchk(i64)
declare i64 @ax_ms_perform(i64)
declare i64 @ax_ms_resume(i64, i64)
declare i64 @ax_ms_perform_op(i64, i64, i64, i64, i64)
@g_ms_cur = external global i64
declare i64 @ax_ms_ohit(i64, i64)
declare i64 @ax_ms_oval(i64)
declare i64 @ax_ms_onote(i64, i64, i64)
declare i64 @ax_ms_frop(i64)
declare i64 @ax_ms_frontier(i64)
declare i64 @ax_read_file(i64)
declare i64 @ax_read_line()
declare i64 @ax_read_n(i64, i64)
declare i64 @ax_print(i64)
declare i64 @ax_display(i64)
declare i64 @ax_eprint(i64)
declare i64 @ax_aval(i64)
declare i64 @ax_render(i64)
declare i64 @ax_argv(i64)
declare i64 @ax_write_file(i64, i64)
declare i64 @ax_system(i64)
declare i64 @ax_getenv(i64)
declare i8* @dlopen(i8*, i32)
declare i8* @dlsym(i8*, i8*)
declare i64 @write(i32, i8*, i64)
declare i8* @getenv(i8*)
declare i64 @strlen(i8*)
declare i32 @system(i8*)
declare i32 @open(i8*, i32, ...)
declare i64 @read(i32, i8*, i64)
declare i32 @close(i32)
declare i64 @lseek(i32, i64, i32)
declare i32 @poll(i8*, i64, i32)
declare i8* @memcpy(i8*, i8*, i64)
declare i8* @realloc(i8*, i64)
declare void @free(i8*)
declare i64 @ax_dlopen(i64)
declare i64 @ax_dlsym(i64, i64)
declare i64 @ax_gc_loader_enter()
declare i64 @ax_gc_loader_exit()
declare i64 @ax_region_enter()
declare i64 @ax_region_exit()
declare i64 @ax_region_cur()
declare i64 @ax_region_set(i64)
@g_rg_any = external global i64
define internal i64 @ax_rgn_swap(i64 %d) alwaysinline nounwind {
%f = load i64, i64* @g_rg_any
%c = icmp eq i64 %f, 0
br i1 %c, label %none, label %some
some:
%r = call i64 @ax_region_set(i64 %d)
ret i64 %r
none:
ret i64 0
}
declare i64 @ax_region_promote(i64)
declare i8* @malloc(i64)
declare void @exit(i32)
declare i64 @ax_fval(i64)
declare i64 @ax_fadd(i64, i64) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare i64 @ax_fsub(i64, i64) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare i64 @ax_fmul(i64, i64) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare i64 @ax_fdiv(i64, i64) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare i64 @ax_flt(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_fle(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_feq(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_ftoi(i64) memory(read) nounwind willreturn
declare i64 @ax_itof(i64) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare i64 @ax_fstr(i64)
declare i64 @ax_str_to_f64_bits(i64)
define i64 @ax_fadd_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %r = fadd double %da, %db
  %rb = bitcast double %r to i64
  %s = shl i64 %rb, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_fsub_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %r = fsub double %da, %db
  %rb = bitcast double %r to i64
  %s = shl i64 %rb, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_fmul_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %r = fmul double %da, %db
  %rb = bitcast double %r to i64
  %s = shl i64 %rb, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_fdiv_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %r = fdiv double %da, %db
  %rb = bitcast double %r to i64
  %s = shl i64 %rb, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_flt_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %c = fcmp olt double %da, %db
  %z = zext i1 %c to i64
  %s = shl i64 %z, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_fle_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %c = fcmp ole double %da, %db
  %z = zext i1 %c to i64
  %s = shl i64 %z, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_feq_bits(i64 %a, i64 %b) nounwind {
  %ua = ashr i64 %a, 1
  %ub = ashr i64 %b, 1
  %da = bitcast i64 %ua to double
  %db = bitcast i64 %ub to double
  %c = fcmp oeq double %da, %db
  %z = zext i1 %c to i64
  %s = shl i64 %z, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_ftoi_bits(i64 %a) nounwind {
  %ua = ashr i64 %a, 1
  %da = bitcast i64 %ua to double
  %i = fptosi double %da to i64
  %s = shl i64 %i, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_itof_bits(i64 %a) nounwind {
  %ua = ashr i64 %a, 1
  %d = sitofp i64 %ua to double
  %rb = bitcast double %d to i64
  %s = shl i64 %rb, 1
  %f = or i64 %s, 1
  ret i64 %f
}
declare i64 @ax_boxf(double) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare double @ax_unboxf(i64) memory(read) nounwind willreturn
declare i64 @ax_buf_lst(i64)
declare i64 @ax_buf_elem(i64, i64)
declare i64 @ax_buf_open(i64)
declare i64 @ax_sqrt(i64)
declare i64 @ax_cbrt(i64)
declare i64 @ax_exp(i64)
declare i64 @ax_log(i64)
declare i64 @ax_log2(i64)
declare i64 @ax_log10(i64)
declare i64 @ax_sin(i64)
declare i64 @ax_cos(i64)
declare i64 @ax_tan(i64)
declare i64 @ax_asin(i64)
declare i64 @ax_acos(i64)
declare i64 @ax_atan(i64)
declare i64 @ax_sinh(i64)
declare i64 @ax_cosh(i64)
declare i64 @ax_tanh(i64)
declare i64 @ax_floor(i64)
declare i64 @ax_ceil(i64)
declare i64 @ax_round(i64)
declare i64 @ax_trunc(i64)
declare i64 @ax_pow(i64, i64)
declare i64 @ax_atan2(i64, i64)
declare i64 @ax_hypot(i64, i64)
declare i64 @ax_abs(i64)
declare i64 @ax_min(i64, i64)
declare i64 @ax_max(i64, i64)
declare i64 @ax_clamp(i64, i64, i64)
declare i64 @ax_ch1(i64)
declare i64 @ax_str0()
declare i64 @ax_closure_arity_die()
declare i64 @ax_eqd(i64, i64, i64)
declare i64 @ax_field_die()
declare i64 @ax_get_slow(i64, i64, i64, i64)
declare i64 @ax_oob_die(i64, i64, i64, i64, i64, i64)
declare i64 @ax_pk_oobs()
declare i64 @ax_pk_ts()
declare i64 @ax_index_eq1_slow(i64, i64, i64, i64, i64)
declare i64 @ax_ord_index_slow(i64, i64, i64, i64)
declare i64 @ax_grow_list(i64)
declare i64 @ax_set_bad(i64, i64, i64, i64)
define available_externally i64 @ax_bytes_eq(i64 %p0, i64 %p1, i64 %p2) inlinehint nounwind {
entry:
%pa.a = alloca i64
store i64 %p0, i64* %pa.a
%pb.a = alloca i64
store i64 %p1, i64* %pb.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%res6 = alloca i64
%res32 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
br i1 %t5, label %then6, label %else6
then6:
store i64 3, i64* %res6
br label %end6
else6:
%t7 = load i64, i64* %pa.a
%t8 = load i64, i64* %n.a
%t9 = sub i64 %t8, 3
%t10 = add i64 %t9, 1
%t11 = ashr i64 %t10, 1
%t12 = inttoptr i64 %t7 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = load i8, i8* %t13
%t15 = zext i8 %t14 to i64
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%t18 = load i64, i64* %pb.a
%t19 = load i64, i64* %n.a
%t20 = sub i64 %t19, 3
%t21 = add i64 %t20, 1
%t22 = ashr i64 %t21, 1
%t23 = inttoptr i64 %t18 to i8*
%t24 = getelementptr i8, i8* %t23, i64 %t22
%t25 = load i8, i8* %t24
%t26 = zext i8 %t25 to i64
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = sub i64 %t17, %t28
%t30 = add i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
br i1 %t31, label %then32, label %else32
then32:
store i64 1, i64* %res32
br label %end32
else32:
%t33 = load i64, i64* %pa.a
%t34 = load i64, i64* %pb.a
%t35 = load i64, i64* %n.a
%t36 = sub i64 %t35, 3
%t37 = add i64 %t36, 1
%t38 = call i64 @ax_streq_bytes(i64 %t33, i64 %t34, i64 1, i64 %t37)
store i64 %t38, i64* %res32
br label %end32
end32:
%t39 = load i64, i64* %res32
store i64 %t39, i64* %res6
br label %end6
end6:
%t40 = load i64, i64* %res6
ret i64 %t40
}
define available_externally i64 @ax_char_at(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.s8 = alloca i64
%res15 = alloca i64
%res24 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %then15, label %else15
then15:
%t16 = call i64 @ax_str0()
store i64 %t16, i64* %res15
br label %end15
else15:
%t17 = load i64, i64* %i.a
%t18 = load i64, i64* %n.s8
%t19 = icmp slt i64 %t17, %t18
%t20 = zext i1 %t19 to i64
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = icmp ne i64 %t22, 1
br i1 %t23, label %then24, label %else24
then24:
%t25 = load i64, i64* %h.a
%t26 = ashr i64 33, 1
%t27 = inttoptr i64 %t25 to i8*
%t28 = getelementptr i8, i8* %t27, i64 %t26
%t29 = bitcast i8* %t28 to i64*
%t30 = load i64, i64* %t29
%t31 = load i64, i64* %i.a
%t32 = ashr i64 %t31, 1
%t33 = inttoptr i64 %t30 to i8*
%t34 = getelementptr i8, i8* %t33, i64 %t32
%t35 = load i8, i8* %t34
%t36 = zext i8 %t35 to i64
%t37 = shl i64 %t36, 1
%t38 = or i64 %t37, 1
%t39 = call i64 @ax_ch1(i64 %t38)
store i64 %t39, i64* %res24
br label %end24
else24:
%t40 = call i64 @ax_str0()
store i64 %t40, i64* %res24
br label %end24
end24:
%t41 = load i64, i64* %res24
store i64 %t41, i64* %res15
br label %end15
end15:
%t42 = load i64, i64* %res15
ret i64 %t42
}
define available_externally i64 @ax_char_eq1(i64 %p0, i64 %p1, i64 %p2) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%lit.a = alloca i64
store i64 %p2, i64* %lit.a
%n.s8 = alloca i64
%res15 = alloca i64
%res23 = alloca i64
%res54 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %then15, label %else15
then15:
store i64 1, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %i.a
%t17 = load i64, i64* %n.s8
%t18 = icmp slt i64 %t16, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %h.a
%t25 = ashr i64 33, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %i.a
%t31 = ashr i64 %t30, 1
%t32 = inttoptr i64 %t29 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = load i8, i8* %t33
%t35 = zext i8 %t34 to i64
%t36 = shl i64 %t35, 1
%t37 = or i64 %t36, 1
%t38 = load i64, i64* %lit.a
%t39 = ashr i64 33, 1
%t40 = inttoptr i64 %t38 to i8*
%t41 = getelementptr i8, i8* %t40, i64 %t39
%t42 = bitcast i8* %t41 to i64*
%t43 = load i64, i64* %t42
%t44 = ashr i64 1, 1
%t45 = inttoptr i64 %t43 to i8*
%t46 = getelementptr i8, i8* %t45, i64 %t44
%t47 = load i8, i8* %t46
%t48 = zext i8 %t47 to i64
%t49 = shl i64 %t48, 1
%t50 = or i64 %t49, 1
%t51 = sub i64 %t37, %t50
%t52 = add i64 %t51, 1
%t53 = icmp ne i64 %t52, 1
br i1 %t53, label %then54, label %else54
then54:
store i64 1, i64* %res54
br label %end54
else54:
store i64 3, i64* %res54
br label %end54
end54:
%t55 = load i64, i64* %res54
store i64 %t55, i64* %res23
br label %end23
else23:
store i64 1, i64* %res23
br label %end23
end23:
%t56 = load i64, i64* %res23
store i64 %t56, i64* %res15
br label %end15
end15:
%t57 = load i64, i64* %res15
ret i64 %t57
}
define available_externally i64 @ax_chr(i64 %p0) inlinehint nounwind {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = call i64 @ax_ch1(i64 %t0)
ret i64 %t1
}
define available_externally i64 @ax_closure_cap(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%ncap.s8 = alloca i64
%res15 = alloca i64
%res23 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %ncap.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %then15, label %else15
then15:
store i64 1, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %i.a
%t17 = load i64, i64* %ncap.s8
%t18 = icmp slt i64 %t16, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %h.a
%t25 = ashr i64 49, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %i.a
%t31 = ashr i64 %t30, 1
%t32 = ashr i64 17, 1
%t33 = mul i64 %t31, %t32
%t34 = shl i64 %t33, 1
%t35 = or i64 %t34, 1
%t36 = ashr i64 %t35, 1
%t37 = inttoptr i64 %t29 to i8*
%t38 = getelementptr i8, i8* %t37, i64 %t36
%t39 = bitcast i8* %t38 to i64*
%t40 = load i64, i64* %t39
store i64 %t40, i64* %res23
br label %end23
else23:
store i64 1, i64* %res23
br label %end23
end23:
%t41 = load i64, i64* %res23
store i64 %t41, i64* %res15
br label %end15
end15:
%t42 = load i64, i64* %res15
ret i64 %t42
}
define available_externally i64 @ax_closure_chk(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%want.a = alloca i64
store i64 %p1, i64* %want.a
%ar.s6 = alloca i64
%res13 = alloca i64
%res18 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = ashr i64 65, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
store i64 %t5, i64* %ar.s6
%t7 = load i64, i64* %ar.s6
%t8 = icmp slt i64 %t7, 1
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
br i1 %t12, label %then13, label %else13
then13:
store i64 1, i64* %res13
br label %end13
else13:
%t14 = load i64, i64* %ar.s6
%t15 = load i64, i64* %want.a
%t16 = call i64 @ax_eq(i64 %t14, i64 %t15)
%t17 = icmp ne i64 %t16, 1
br i1 %t17, label %then18, label %else18
then18:
store i64 1, i64* %res18
br label %end18
else18:
%t19 = call i64 @ax_closure_arity_die()
store i64 %t19, i64* %res18
br label %end18
end18:
%t20 = load i64, i64* %res18
store i64 %t20, i64* %res13
br label %end13
end13:
%t21 = load i64, i64* %res13
ret i64 %t21
}
define available_externally i64 @ax_closure_fn(i64 %p0) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%res5 = alloca i64
%res13 = alloca i64
%res26 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = call i64 @ax_closure_arity_die()
store i64 %t6, i64* %res5
br label %end5
else5:
%t7 = load i64, i64* %h.a
%t8 = icmp slt i64 %t7, 8193
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
br i1 %t12, label %then13, label %else13
then13:
%t14 = call i64 @ax_closure_arity_die()
store i64 %t14, i64* %res13
br label %end13
else13:
%t15 = load i64, i64* %h.a
%t16 = ashr i64 1, 1
%t17 = inttoptr i64 %t15 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
%t20 = load i64, i64* %t19
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = sub i64 %t22, 11
%t24 = add i64 %t23, 1
%t25 = icmp ne i64 %t24, 1
br i1 %t25, label %then26, label %else26
then26:
%t27 = call i64 @ax_closure_arity_die()
store i64 %t27, i64* %res26
br label %end26
else26:
%t28 = load i64, i64* %h.a
%t29 = ashr i64 17, 1
%t30 = inttoptr i64 %t28 to i8*
%t31 = getelementptr i8, i8* %t30, i64 %t29
%t32 = bitcast i8* %t31 to i64*
%t33 = load i64, i64* %t32
store i64 %t33, i64* %res26
br label %end26
end26:
%t34 = load i64, i64* %res26
store i64 %t34, i64* %res13
br label %end13
end13:
%t35 = load i64, i64* %res13
store i64 %t35, i64* %res5
br label %end5
end5:
%t36 = load i64, i64* %res5
ret i64 %t36
}
define available_externally i64 @ax_eq(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%res5 = alloca i64
%res11 = alloca i64
%res17 = alloca i64
%res25 = alloca i64
%t0 = load i64, i64* %a.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %b.a
%t7 = and i64 %t6, 1
%t8 = shl i64 %t7, 1
%t9 = or i64 %t8, 1
%t10 = icmp ne i64 %t9, 1
br i1 %t10, label %then11, label %else11
then11:
%t12 = load i64, i64* %a.a
%t13 = load i64, i64* %b.a
%t14 = sub i64 %t12, %t13
%t15 = add i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
br i1 %t16, label %then17, label %else17
then17:
store i64 1, i64* %res17
br label %end17
else17:
store i64 3, i64* %res17
br label %end17
end17:
%t18 = load i64, i64* %res17
store i64 %t18, i64* %res11
br label %end11
else11:
store i64 1, i64* %res11
br label %end11
end11:
%t19 = load i64, i64* %res11
store i64 %t19, i64* %res5
br label %end5
else5:
%t20 = load i64, i64* %b.a
%t21 = and i64 %t20, 1
%t22 = shl i64 %t21, 1
%t23 = or i64 %t22, 1
%t24 = icmp ne i64 %t23, 1
br i1 %t24, label %then25, label %else25
then25:
store i64 1, i64* %res25
br label %end25
else25:
%t26 = load i64, i64* %a.a
%t27 = load i64, i64* %b.a
%t28 = call i64 @ax_eqd(i64 %t26, i64 %t27, i64 1)
store i64 %t28, i64* %res25
br label %end25
end25:
%t29 = load i64, i64* %res25
store i64 %t29, i64* %res5
br label %end5
end5:
%t30 = load i64, i64* %res5
ret i64 %t30
}
define available_externally i64 @ax_field(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%res6 = alloca i64
%res21 = alloca i64
%t0 = load i64, i64* %i.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
br i1 %t5, label %then6, label %else6
then6:
store i64 1, i64* %res6
br label %end6
else6:
%t7 = load i64, i64* %i.a
%t8 = load i64, i64* %h.a
%t9 = ashr i64 33, 1
%t10 = inttoptr i64 %t8 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp slt i64 %t7, %t15
%t17 = zext i1 %t16 to i64
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = icmp ne i64 %t19, 1
br i1 %t20, label %then21, label %else21
then21:
%t22 = load i64, i64* %h.a
%t23 = load i64, i64* %i.a
%t24 = ashr i64 %t23, 1
%t25 = ashr i64 17, 1
%t26 = mul i64 %t24, %t25
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = add i64 49, %t28
%t30 = add i64 %t29, -1
%t31 = ashr i64 %t30, 1
%t32 = inttoptr i64 %t22 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
store i64 %t35, i64* %res21
br label %end21
else21:
store i64 1, i64* %res21
br label %end21
end21:
%t36 = load i64, i64* %res21
store i64 %t36, i64* %res6
br label %end6
end6:
%t37 = load i64, i64* %res6
ret i64 %t37
}
define available_externally i64 @ax_field_chk(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%res5 = alloca i64
%res13 = alloca i64
%res26 = alloca i64
%res34 = alloca i64
%res50 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = call i64 @ax_field_die()
store i64 %t6, i64* %res5
br label %end5
else5:
%t7 = load i64, i64* %h.a
%t8 = icmp slt i64 %t7, 8193
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
br i1 %t12, label %then13, label %else13
then13:
%t14 = call i64 @ax_field_die()
store i64 %t14, i64* %res13
br label %end13
else13:
%t15 = load i64, i64* %h.a
%t16 = ashr i64 1, 1
%t17 = inttoptr i64 %t15 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
%t20 = load i64, i64* %t19
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = sub i64 %t22, 9
%t24 = add i64 %t23, 1
%t25 = icmp ne i64 %t24, 1
br i1 %t25, label %then26, label %else26
then26:
%t27 = call i64 @ax_field_die()
store i64 %t27, i64* %res26
br label %end26
else26:
%t28 = load i64, i64* %i.a
%t29 = icmp slt i64 %t28, 1
%t30 = zext i1 %t29 to i64
%t31 = shl i64 %t30, 1
%t32 = or i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
br i1 %t33, label %then34, label %else34
then34:
%t35 = call i64 @ax_field_die()
store i64 %t35, i64* %res34
br label %end34
else34:
%t36 = load i64, i64* %i.a
%t37 = load i64, i64* %h.a
%t38 = ashr i64 33, 1
%t39 = inttoptr i64 %t37 to i8*
%t40 = getelementptr i8, i8* %t39, i64 %t38
%t41 = bitcast i8* %t40 to i64*
%t42 = load i64, i64* %t41
%t43 = shl i64 %t42, 1
%t44 = or i64 %t43, 1
%t45 = icmp slt i64 %t36, %t44
%t46 = zext i1 %t45 to i64
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
%t49 = icmp ne i64 %t48, 1
br i1 %t49, label %then50, label %else50
then50:
%t51 = load i64, i64* %h.a
%t52 = load i64, i64* %i.a
%t53 = ashr i64 %t52, 1
%t54 = ashr i64 17, 1
%t55 = mul i64 %t53, %t54
%t56 = shl i64 %t55, 1
%t57 = or i64 %t56, 1
%t58 = add i64 49, %t57
%t59 = add i64 %t58, -1
%t60 = ashr i64 %t59, 1
%t61 = inttoptr i64 %t51 to i8*
%t62 = getelementptr i8, i8* %t61, i64 %t60
%t63 = bitcast i8* %t62 to i64*
%t64 = load i64, i64* %t63
store i64 %t64, i64* %res50
br label %end50
else50:
%t65 = call i64 @ax_field_die()
store i64 %t65, i64* %res50
br label %end50
end50:
%t66 = load i64, i64* %res50
store i64 %t66, i64* %res34
br label %end34
end34:
%t67 = load i64, i64* %res34
store i64 %t67, i64* %res26
br label %end26
end26:
%t68 = load i64, i64* %res26
store i64 %t68, i64* %res13
br label %end13
end13:
%t69 = load i64, i64* %res13
store i64 %t69, i64* %res5
br label %end5
end5:
%t70 = load i64, i64* %res5
ret i64 %t70
}
define available_externally i64 @ax_get(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %c.a
%t1 = load i64, i64* %k.a
%t2 = call i64 @ax_get_p(i64 %t0, i64 %t1, i64 1, i64 1)
ret i64 %t2
}
define available_externally i64 @ax_get_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%sp.a = alloca i64
store i64 %p2, i64* %sp.a
%sn.a = alloca i64
store i64 %p3, i64* %sn.a
%res5 = alloca i64
%res17 = alloca i64
%res34 = alloca i64
%lres44 = alloca i64
%lres56 = alloca i64
%res77 = alloca i64
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %c.a
%t7 = load i64, i64* %k.a
%t8 = load i64, i64* %sp.a
%t9 = load i64, i64* %sn.a
%t10 = call i64 @ax_get_slow(i64 %t6, i64 %t7, i64 %t8, i64 %t9)
store i64 %t10, i64* %res5
br label %end5
else5:
%t11 = load i64, i64* %c.a
%t12 = icmp slt i64 %t11, 8193
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %c.a
%t19 = load i64, i64* %k.a
%t20 = load i64, i64* %sp.a
%t21 = load i64, i64* %sn.a
%t22 = call i64 @ax_get_slow(i64 %t18, i64 %t19, i64 %t20, i64 %t21)
store i64 %t22, i64* %res17
br label %end17
else17:
%t23 = load i64, i64* %c.a
%t24 = ashr i64 1, 1
%t25 = inttoptr i64 %t23 to i8*
%t26 = getelementptr i8, i8* %t25, i64 %t24
%t27 = bitcast i8* %t26 to i64*
%t28 = load i64, i64* %t27
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = sub i64 %t30, 5
%t32 = add i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
br i1 %t33, label %then34, label %else34
then34:
%t35 = load i64, i64* %c.a
%t36 = load i64, i64* %k.a
%t37 = load i64, i64* %sp.a
%t38 = load i64, i64* %sn.a
%t39 = call i64 @ax_get_slow(i64 %t35, i64 %t36, i64 %t37, i64 %t38)
store i64 %t39, i64* %res34
br label %end34
else34:
%t40 = load i64, i64* %k.a
%t41 = and i64 %t40, 1
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t45 = icmp ne i64 %t43, 1
br i1 %t45, label %lb44, label %lsc44
lb44:
%t46 = load i64, i64* %k.a
%t47 = icmp sge i64 %t46, 1
%t48 = zext i1 %t47 to i64
%t49 = shl i64 %t48, 1
%t50 = or i64 %t49, 1
%t51 = icmp ne i64 %t50, 1
%t52 = zext i1 %t51 to i64
%t53 = shl i64 %t52, 1
%t54 = or i64 %t53, 1
store i64 %t54, i64* %lres44
br label %lend44
lsc44:
store i64 1, i64* %lres44
br label %lend44
lend44:
%t55 = load i64, i64* %lres44
%t57 = icmp ne i64 %t55, 1
br i1 %t57, label %lb56, label %lsc56
lb56:
%t58 = load i64, i64* %k.a
%t59 = load i64, i64* %c.a
%t60 = ashr i64 17, 1
%t61 = inttoptr i64 %t59 to i8*
%t62 = getelementptr i8, i8* %t61, i64 %t60
%t63 = bitcast i8* %t62 to i64*
%t64 = load i64, i64* %t63
%t65 = shl i64 %t64, 1
%t66 = or i64 %t65, 1
%t67 = icmp slt i64 %t58, %t66
%t68 = zext i1 %t67 to i64
%t69 = shl i64 %t68, 1
%t70 = or i64 %t69, 1
%t71 = icmp ne i64 %t70, 1
%t72 = zext i1 %t71 to i64
%t73 = shl i64 %t72, 1
%t74 = or i64 %t73, 1
store i64 %t74, i64* %lres56
br label %lend56
lsc56:
store i64 1, i64* %lres56
br label %lend56
lend56:
%t75 = load i64, i64* %lres56
%t76 = icmp ne i64 %t75, 1
br i1 %t76, label %then77, label %else77
then77:
%t78 = load i64, i64* %c.a
%t79 = ashr i64 49, 1
%t80 = inttoptr i64 %t78 to i8*
%t81 = getelementptr i8, i8* %t80, i64 %t79
%t82 = bitcast i8* %t81 to i64*
%t83 = load i64, i64* %t82
%t84 = load i64, i64* %k.a
%t85 = ashr i64 %t84, 1
%t86 = ashr i64 17, 1
%t87 = mul i64 %t85, %t86
%t88 = shl i64 %t87, 1
%t89 = or i64 %t88, 1
%t90 = ashr i64 %t89, 1
%t91 = inttoptr i64 %t83 to i8*
%t92 = getelementptr i8, i8* %t91, i64 %t90
%t93 = bitcast i8* %t92 to i64*
%t94 = load i64, i64* %t93
store i64 %t94, i64* %res77
br label %end77
else77:
%t95 = load i64, i64* %c.a
%t96 = load i64, i64* %k.a
%t97 = load i64, i64* %sp.a
%t98 = load i64, i64* %sn.a
%t99 = call i64 @ax_get_slow(i64 %t95, i64 %t96, i64 %t97, i64 %t98)
store i64 %t99, i64* %res77
br label %end77
end77:
%t100 = load i64, i64* %res77
store i64 %t100, i64* %res34
br label %end34
end34:
%t101 = load i64, i64* %res34
store i64 %t101, i64* %res17
br label %end17
end17:
%t102 = load i64, i64* %res17
store i64 %t102, i64* %res5
br label %end5
end5:
%t103 = load i64, i64* %res5
ret i64 %t103
}
define available_externally i64 @ax_index_at(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %c.a
%t1 = load i64, i64* %k.a
%t2 = call i64 @ax_index_at_p(i64 %t0, i64 %t1, i64 1, i64 1)
ret i64 %t2
}
define available_externally i64 @ax_index_at_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%sp.a = alloca i64
store i64 %p2, i64* %sp.a
%sn.a = alloca i64
store i64 %p3, i64* %sn.a
%res5 = alloca i64
%res17 = alloca i64
%res34 = alloca i64
%n.s48 = alloca i64
%lres53 = alloca i64
%lres65 = alloca i64
%res79 = alloca i64
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %c.a
%t7 = load i64, i64* %k.a
%t8 = load i64, i64* %sp.a
%t9 = load i64, i64* %sn.a
%t10 = call i64 @ax_get_p(i64 %t6, i64 %t7, i64 %t8, i64 %t9)
store i64 %t10, i64* %res5
br label %end5
else5:
%t11 = load i64, i64* %c.a
%t12 = icmp slt i64 %t11, 8193
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %c.a
%t19 = load i64, i64* %k.a
%t20 = load i64, i64* %sp.a
%t21 = load i64, i64* %sn.a
%t22 = call i64 @ax_get_p(i64 %t18, i64 %t19, i64 %t20, i64 %t21)
store i64 %t22, i64* %res17
br label %end17
else17:
%t23 = load i64, i64* %c.a
%t24 = ashr i64 1, 1
%t25 = inttoptr i64 %t23 to i8*
%t26 = getelementptr i8, i8* %t25, i64 %t24
%t27 = bitcast i8* %t26 to i64*
%t28 = load i64, i64* %t27
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = sub i64 %t30, 3
%t32 = add i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
br i1 %t33, label %then34, label %else34
then34:
%t35 = load i64, i64* %c.a
%t36 = load i64, i64* %k.a
%t37 = load i64, i64* %sp.a
%t38 = load i64, i64* %sn.a
%t39 = call i64 @ax_get_p(i64 %t35, i64 %t36, i64 %t37, i64 %t38)
store i64 %t39, i64* %res34
br label %end34
else34:
%t40 = load i64, i64* %c.a
%t41 = ashr i64 17, 1
%t42 = inttoptr i64 %t40 to i8*
%t43 = getelementptr i8, i8* %t42, i64 %t41
%t44 = bitcast i8* %t43 to i64*
%t45 = load i64, i64* %t44
%t46 = shl i64 %t45, 1
%t47 = or i64 %t46, 1
store i64 %t47, i64* %n.s48
%t49 = load i64, i64* %k.a
%t50 = and i64 %t49, 1
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t54 = icmp ne i64 %t52, 1
br i1 %t54, label %lb53, label %lsc53
lb53:
%t55 = load i64, i64* %k.a
%t56 = icmp sge i64 %t55, 1
%t57 = zext i1 %t56 to i64
%t58 = shl i64 %t57, 1
%t59 = or i64 %t58, 1
%t60 = icmp ne i64 %t59, 1
%t61 = zext i1 %t60 to i64
%t62 = shl i64 %t61, 1
%t63 = or i64 %t62, 1
store i64 %t63, i64* %lres53
br label %lend53
lsc53:
store i64 1, i64* %lres53
br label %lend53
lend53:
%t64 = load i64, i64* %lres53
%t66 = icmp ne i64 %t64, 1
br i1 %t66, label %lb65, label %lsc65
lb65:
%t67 = load i64, i64* %k.a
%t68 = load i64, i64* %n.s48
%t69 = icmp slt i64 %t67, %t68
%t70 = zext i1 %t69 to i64
%t71 = shl i64 %t70, 1
%t72 = or i64 %t71, 1
%t73 = icmp ne i64 %t72, 1
%t74 = zext i1 %t73 to i64
%t75 = shl i64 %t74, 1
%t76 = or i64 %t75, 1
store i64 %t76, i64* %lres65
br label %lend65
lsc65:
store i64 1, i64* %lres65
br label %lend65
lend65:
%t77 = load i64, i64* %lres65
%t78 = icmp ne i64 %t77, 1
br i1 %t78, label %then79, label %else79
then79:
%t80 = load i64, i64* %c.a
%t81 = load i64, i64* %k.a
%t82 = call i64 @ax_char_at(i64 %t80, i64 %t81)
store i64 %t82, i64* %res79
br label %end79
else79:
%t83 = load i64, i64* %k.a
%t84 = load i64, i64* %n.s48
%t85 = call i64 @ax_pk_oobs()
%t86 = call i64 @ax_pk_ts()
%t87 = load i64, i64* %sp.a
%t88 = load i64, i64* %sn.a
%t89 = call i64 @ax_oob_die(i64 %t83, i64 %t84, i64 %t85, i64 %t86, i64 %t87, i64 %t88)
store i64 %t89, i64* %res79
br label %end79
end79:
%t90 = load i64, i64* %res79
store i64 %t90, i64* %res34
br label %end34
end34:
%t91 = load i64, i64* %res34
store i64 %t91, i64* %res17
br label %end17
end17:
%t92 = load i64, i64* %res17
store i64 %t92, i64* %res5
br label %end5
end5:
%t93 = load i64, i64* %res5
ret i64 %t93
}
define available_externally i64 @ax_index_eq1_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%lit.a = alloca i64
store i64 %p2, i64* %lit.a
%sp.a = alloca i64
store i64 %p3, i64* %sp.a
%sn.a = alloca i64
store i64 %p4, i64* %sn.a
%res5 = alloca i64
%res18 = alloca i64
%res36 = alloca i64
%lres47 = alloca i64
%lres59 = alloca i64
%res80 = alloca i64
%res111 = alloca i64
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %c.a
%t7 = load i64, i64* %k.a
%t8 = load i64, i64* %lit.a
%t9 = load i64, i64* %sp.a
%t10 = load i64, i64* %sn.a
%t11 = call i64 @ax_index_eq1_slow(i64 %t6, i64 %t7, i64 %t8, i64 %t9, i64 %t10)
store i64 %t11, i64* %res5
br label %end5
else5:
%t12 = load i64, i64* %c.a
%t13 = icmp slt i64 %t12, 8193
%t14 = zext i1 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %c.a
%t20 = load i64, i64* %k.a
%t21 = load i64, i64* %lit.a
%t22 = load i64, i64* %sp.a
%t23 = load i64, i64* %sn.a
%t24 = call i64 @ax_index_eq1_slow(i64 %t19, i64 %t20, i64 %t21, i64 %t22, i64 %t23)
store i64 %t24, i64* %res18
br label %end18
else18:
%t25 = load i64, i64* %c.a
%t26 = ashr i64 1, 1
%t27 = inttoptr i64 %t25 to i8*
%t28 = getelementptr i8, i8* %t27, i64 %t26
%t29 = bitcast i8* %t28 to i64*
%t30 = load i64, i64* %t29
%t31 = shl i64 %t30, 1
%t32 = or i64 %t31, 1
%t33 = sub i64 %t32, 3
%t34 = add i64 %t33, 1
%t35 = icmp ne i64 %t34, 1
br i1 %t35, label %then36, label %else36
then36:
%t37 = load i64, i64* %c.a
%t38 = load i64, i64* %k.a
%t39 = load i64, i64* %lit.a
%t40 = load i64, i64* %sp.a
%t41 = load i64, i64* %sn.a
%t42 = call i64 @ax_index_eq1_slow(i64 %t37, i64 %t38, i64 %t39, i64 %t40, i64 %t41)
store i64 %t42, i64* %res36
br label %end36
else36:
%t43 = load i64, i64* %k.a
%t44 = and i64 %t43, 1
%t45 = shl i64 %t44, 1
%t46 = or i64 %t45, 1
%t48 = icmp ne i64 %t46, 1
br i1 %t48, label %lb47, label %lsc47
lb47:
%t49 = load i64, i64* %k.a
%t50 = icmp sge i64 %t49, 1
%t51 = zext i1 %t50 to i64
%t52 = shl i64 %t51, 1
%t53 = or i64 %t52, 1
%t54 = icmp ne i64 %t53, 1
%t55 = zext i1 %t54 to i64
%t56 = shl i64 %t55, 1
%t57 = or i64 %t56, 1
store i64 %t57, i64* %lres47
br label %lend47
lsc47:
store i64 1, i64* %lres47
br label %lend47
lend47:
%t58 = load i64, i64* %lres47
%t60 = icmp ne i64 %t58, 1
br i1 %t60, label %lb59, label %lsc59
lb59:
%t61 = load i64, i64* %k.a
%t62 = load i64, i64* %c.a
%t63 = ashr i64 17, 1
%t64 = inttoptr i64 %t62 to i8*
%t65 = getelementptr i8, i8* %t64, i64 %t63
%t66 = bitcast i8* %t65 to i64*
%t67 = load i64, i64* %t66
%t68 = shl i64 %t67, 1
%t69 = or i64 %t68, 1
%t70 = icmp slt i64 %t61, %t69
%t71 = zext i1 %t70 to i64
%t72 = shl i64 %t71, 1
%t73 = or i64 %t72, 1
%t74 = icmp ne i64 %t73, 1
%t75 = zext i1 %t74 to i64
%t76 = shl i64 %t75, 1
%t77 = or i64 %t76, 1
store i64 %t77, i64* %lres59
br label %lend59
lsc59:
store i64 1, i64* %lres59
br label %lend59
lend59:
%t78 = load i64, i64* %lres59
%t79 = icmp ne i64 %t78, 1
br i1 %t79, label %then80, label %else80
then80:
%t81 = load i64, i64* %c.a
%t82 = ashr i64 33, 1
%t83 = inttoptr i64 %t81 to i8*
%t84 = getelementptr i8, i8* %t83, i64 %t82
%t85 = bitcast i8* %t84 to i64*
%t86 = load i64, i64* %t85
%t87 = load i64, i64* %k.a
%t88 = ashr i64 %t87, 1
%t89 = inttoptr i64 %t86 to i8*
%t90 = getelementptr i8, i8* %t89, i64 %t88
%t91 = load i8, i8* %t90
%t92 = zext i8 %t91 to i64
%t93 = shl i64 %t92, 1
%t94 = or i64 %t93, 1
%t95 = load i64, i64* %lit.a
%t96 = ashr i64 33, 1
%t97 = inttoptr i64 %t95 to i8*
%t98 = getelementptr i8, i8* %t97, i64 %t96
%t99 = bitcast i8* %t98 to i64*
%t100 = load i64, i64* %t99
%t101 = ashr i64 1, 1
%t102 = inttoptr i64 %t100 to i8*
%t103 = getelementptr i8, i8* %t102, i64 %t101
%t104 = load i8, i8* %t103
%t105 = zext i8 %t104 to i64
%t106 = shl i64 %t105, 1
%t107 = or i64 %t106, 1
%t108 = sub i64 %t94, %t107
%t109 = add i64 %t108, 1
%t110 = icmp ne i64 %t109, 1
br i1 %t110, label %then111, label %else111
then111:
store i64 1, i64* %res111
br label %end111
else111:
store i64 3, i64* %res111
br label %end111
end111:
%t112 = load i64, i64* %res111
store i64 %t112, i64* %res80
br label %end80
else80:
%t113 = load i64, i64* %c.a
%t114 = load i64, i64* %k.a
%t115 = load i64, i64* %lit.a
%t116 = load i64, i64* %sp.a
%t117 = load i64, i64* %sn.a
%t118 = call i64 @ax_index_eq1_slow(i64 %t113, i64 %t114, i64 %t115, i64 %t116, i64 %t117)
store i64 %t118, i64* %res80
br label %end80
end80:
%t119 = load i64, i64* %res80
store i64 %t119, i64* %res36
br label %end36
end36:
%t120 = load i64, i64* %res36
store i64 %t120, i64* %res18
br label %end18
end18:
%t121 = load i64, i64* %res18
store i64 %t121, i64* %res5
br label %end5
end5:
%t122 = load i64, i64* %res5
ret i64 %t122
}
define available_externally i64 @ax_is_variant_r(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%p.a = alloca i64
store i64 %p1, i64* %p.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%arity.a = alloca i64
store i64 %p3, i64* %arity.a
%res5 = alloca i64
%res12 = alloca i64
%res24 = alloca i64
%res37 = alloca i64
%s.s44 = alloca i64
%res57 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
store i64 1, i64* %res5
br label %end5
else5:
%t6 = load i64, i64* %h.a
%t7 = icmp slt i64 %t6, 8193
%t8 = zext i1 %t7 to i64
%t9 = shl i64 %t8, 1
%t10 = or i64 %t9, 1
%t11 = icmp ne i64 %t10, 1
br i1 %t11, label %then12, label %else12
then12:
store i64 1, i64* %res12
br label %end12
else12:
%t13 = load i64, i64* %h.a
%t14 = ashr i64 1, 1
%t15 = inttoptr i64 %t13 to i8*
%t16 = getelementptr i8, i8* %t15, i64 %t14
%t17 = bitcast i8* %t16 to i64*
%t18 = load i64, i64* %t17
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = sub i64 %t20, 9
%t22 = add i64 %t21, 1
%t23 = icmp ne i64 %t22, 1
br i1 %t23, label %then24, label %else24
then24:
store i64 1, i64* %res24
br label %end24
else24:
%t25 = load i64, i64* %h.a
%t26 = ashr i64 33, 1
%t27 = inttoptr i64 %t25 to i8*
%t28 = getelementptr i8, i8* %t27, i64 %t26
%t29 = bitcast i8* %t28 to i64*
%t30 = load i64, i64* %t29
%t31 = shl i64 %t30, 1
%t32 = or i64 %t31, 1
%t33 = load i64, i64* %arity.a
%t34 = sub i64 %t32, %t33
%t35 = add i64 %t34, 1
%t36 = icmp ne i64 %t35, 1
br i1 %t36, label %then37, label %else37
then37:
store i64 1, i64* %res37
br label %end37
else37:
%t38 = load i64, i64* %h.a
%t39 = ashr i64 17, 1
%t40 = inttoptr i64 %t38 to i8*
%t41 = getelementptr i8, i8* %t40, i64 %t39
%t42 = bitcast i8* %t41 to i64*
%t43 = load i64, i64* %t42
store i64 %t43, i64* %s.s44
%t45 = load i64, i64* %s.s44
%t46 = ashr i64 17, 1
%t47 = inttoptr i64 %t45 to i8*
%t48 = getelementptr i8, i8* %t47, i64 %t46
%t49 = bitcast i8* %t48 to i64*
%t50 = load i64, i64* %t49
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = load i64, i64* %n.a
%t54 = sub i64 %t52, %t53
%t55 = add i64 %t54, 1
%t56 = icmp ne i64 %t55, 1
br i1 %t56, label %then57, label %else57
then57:
store i64 1, i64* %res57
br label %end57
else57:
%t58 = load i64, i64* %s.s44
%t59 = ashr i64 33, 1
%t60 = inttoptr i64 %t58 to i8*
%t61 = getelementptr i8, i8* %t60, i64 %t59
%t62 = bitcast i8* %t61 to i64*
%t63 = load i64, i64* %t62
%t64 = load i64, i64* %p.a
%t65 = load i64, i64* %n.a
%t66 = call i64 @ax_bytes_eq(i64 %t63, i64 %t64, i64 %t65)
store i64 %t66, i64* %res57
br label %end57
end57:
%t67 = load i64, i64* %res57
store i64 %t67, i64* %res37
br label %end37
end37:
%t68 = load i64, i64* %res37
store i64 %t68, i64* %res24
br label %end24
end24:
%t69 = load i64, i64* %res24
store i64 %t69, i64* %res12
br label %end12
end12:
%t70 = load i64, i64* %res12
store i64 %t70, i64* %res5
br label %end5
end5:
%t71 = load i64, i64* %res5
ret i64 %t71
}
define available_externally i64 @ax_isstr(i64 %p0) inlinehint nounwind {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%res5 = alloca i64
%res12 = alloca i64
%res24 = alloca i64
%t0 = load i64, i64* %v.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
store i64 1, i64* %res5
br label %end5
else5:
%t6 = load i64, i64* %v.a
%t7 = icmp slt i64 %t6, 8193
%t8 = zext i1 %t7 to i64
%t9 = shl i64 %t8, 1
%t10 = or i64 %t9, 1
%t11 = icmp ne i64 %t10, 1
br i1 %t11, label %then12, label %else12
then12:
store i64 1, i64* %res12
br label %end12
else12:
%t13 = load i64, i64* %v.a
%t14 = ashr i64 1, 1
%t15 = inttoptr i64 %t13 to i8*
%t16 = getelementptr i8, i8* %t15, i64 %t14
%t17 = bitcast i8* %t16 to i64*
%t18 = load i64, i64* %t17
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = sub i64 %t20, 3
%t22 = add i64 %t21, 1
%t23 = icmp ne i64 %t22, 1
br i1 %t23, label %then24, label %else24
then24:
store i64 1, i64* %res24
br label %end24
else24:
store i64 3, i64* %res24
br label %end24
end24:
%t25 = load i64, i64* %res24
store i64 %t25, i64* %res12
br label %end12
end12:
%t26 = load i64, i64* %res12
store i64 %t26, i64* %res5
br label %end5
end5:
%t27 = load i64, i64* %res5
ret i64 %t27
}
define available_externally i64 @ax_len(i64 %p0) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%n.s8 = alloca i64
%res15 = alloca i64
%res28 = alloca i64
%nm.s36 = alloca i64
%res48 = alloca i64
%res68 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %n.s8
%t10 = icmp slt i64 %t9, 2097153
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %then15, label %else15
then15:
%t16 = load i64, i64* %n.s8
store i64 %t16, i64* %res15
br label %end15
else15:
%t17 = load i64, i64* %h.a
%t18 = ashr i64 1, 1
%t19 = inttoptr i64 %t17 to i8*
%t20 = getelementptr i8, i8* %t19, i64 %t18
%t21 = bitcast i8* %t20 to i64*
%t22 = load i64, i64* %t21
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = sub i64 %t24, 9
%t26 = add i64 %t25, 1
%t27 = icmp ne i64 %t26, 1
br i1 %t27, label %then28, label %else28
then28:
%t29 = load i64, i64* %n.s8
store i64 %t29, i64* %res28
br label %end28
else28:
%t30 = load i64, i64* %h.a
%t31 = ashr i64 17, 1
%t32 = inttoptr i64 %t30 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
store i64 %t35, i64* %nm.s36
%t37 = load i64, i64* %nm.s36
%t38 = ashr i64 17, 1
%t39 = inttoptr i64 %t37 to i8*
%t40 = getelementptr i8, i8* %t39, i64 %t38
%t41 = bitcast i8* %t40 to i64*
%t42 = load i64, i64* %t41
%t43 = shl i64 %t42, 1
%t44 = or i64 %t43, 1
%t45 = sub i64 %t44, 9
%t46 = add i64 %t45, 1
%t47 = icmp ne i64 %t46, 1
br i1 %t47, label %then48, label %else48
then48:
%t49 = load i64, i64* %nm.s36
%t50 = shl i64 %t49, 1
%t51 = or i64 %t50, 1
store i64 %t51, i64* %res48
br label %end48
else48:
%t52 = load i64, i64* %nm.s36
%t53 = ashr i64 33, 1
%t54 = inttoptr i64 %t52 to i8*
%t55 = getelementptr i8, i8* %t54, i64 %t53
%t56 = bitcast i8* %t55 to i64*
%t57 = load i64, i64* %t56
%t58 = ashr i64 1, 1
%t59 = inttoptr i64 %t57 to i8*
%t60 = getelementptr i8, i8* %t59, i64 %t58
%t61 = load i8, i8* %t60
%t62 = zext i8 %t61 to i64
%t63 = shl i64 %t62, 1
%t64 = or i64 %t63, 1
%t65 = sub i64 %t64, 73
%t66 = add i64 %t65, 1
%t67 = icmp ne i64 %t66, 1
br i1 %t67, label %then68, label %else68
then68:
%t69 = load i64, i64* %nm.s36
%t70 = shl i64 %t69, 1
%t71 = or i64 %t70, 1
store i64 %t71, i64* %res68
br label %end68
else68:
%t72 = load i64, i64* %h.a
%t73 = ashr i64 65, 1
%t74 = inttoptr i64 %t72 to i8*
%t75 = getelementptr i8, i8* %t74, i64 %t73
%t76 = bitcast i8* %t75 to i64*
%t77 = load i64, i64* %t76
store i64 %t77, i64* %res68
br label %end68
end68:
%t78 = load i64, i64* %res68
store i64 %t78, i64* %res48
br label %end48
end48:
%t79 = load i64, i64* %res48
store i64 %t79, i64* %res28
br label %end28
end28:
%t80 = load i64, i64* %res28
store i64 %t80, i64* %res15
br label %end15
end15:
%t81 = load i64, i64* %res15
ret i64 %t81
}
define available_externally i64 @ax_list_get(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%n.s8 = alloca i64
%res15 = alloca i64
%res23 = alloca i64
%t0 = load i64, i64* %c.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %k.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %then15, label %else15
then15:
store i64 1, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %k.a
%t17 = load i64, i64* %n.s8
%t18 = icmp slt i64 %t16, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %c.a
%t25 = ashr i64 49, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %k.a
%t31 = ashr i64 %t30, 1
%t32 = ashr i64 17, 1
%t33 = mul i64 %t31, %t32
%t34 = shl i64 %t33, 1
%t35 = or i64 %t34, 1
%t36 = ashr i64 %t35, 1
%t37 = inttoptr i64 %t29 to i8*
%t38 = getelementptr i8, i8* %t37, i64 %t36
%t39 = bitcast i8* %t38 to i64*
%t40 = load i64, i64* %t39
store i64 %t40, i64* %res23
br label %end23
else23:
store i64 1, i64* %res23
br label %end23
end23:
%t41 = load i64, i64* %res23
store i64 %t41, i64* %res15
br label %end15
end15:
%t42 = load i64, i64* %res15
ret i64 %t42
}
define available_externally i64 @ax_ne(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%res4 = alloca i64
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = call i64 @ax_eq(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
br i1 %t3, label %then4, label %else4
then4:
store i64 1, i64* %res4
br label %end4
else4:
store i64 3, i64* %res4
br label %end4
end4:
%t5 = load i64, i64* %res4
ret i64 %t5
}
define available_externally i64 @ax_ord(i64 %p0) inlinehint nounwind {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%res9 = alloca i64
%t0 = load i64, i64* %p.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = icmp ne i64 %t7, 1
br i1 %t8, label %then9, label %else9
then9:
%t10 = load i64, i64* %p.a
%t11 = ashr i64 33, 1
%t12 = inttoptr i64 %t10 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = ashr i64 1, 1
%t17 = inttoptr i64 %t15 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = load i8, i8* %t18
%t20 = zext i8 %t19 to i64
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
store i64 %t22, i64* %res9
br label %end9
else9:
store i64 1, i64* %res9
br label %end9
end9:
%t23 = load i64, i64* %res9
ret i64 %t23
}
define available_externally i64 @ax_ord_char_at(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.s8 = alloca i64
%res15 = alloca i64
%res23 = alloca i64
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %then15, label %else15
then15:
store i64 1, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %i.a
%t17 = load i64, i64* %n.s8
%t18 = icmp slt i64 %t16, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %h.a
%t25 = ashr i64 33, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %i.a
%t31 = ashr i64 %t30, 1
%t32 = inttoptr i64 %t29 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = load i8, i8* %t33
%t35 = zext i8 %t34 to i64
%t36 = shl i64 %t35, 1
%t37 = or i64 %t36, 1
store i64 %t37, i64* %res23
br label %end23
else23:
store i64 1, i64* %res23
br label %end23
end23:
%t38 = load i64, i64* %res23
store i64 %t38, i64* %res15
br label %end15
end15:
%t39 = load i64, i64* %res15
ret i64 %t39
}
define available_externally i64 @ax_ord_index_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint nounwind {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%sp.a = alloca i64
store i64 %p2, i64* %sp.a
%sn.a = alloca i64
store i64 %p3, i64* %sn.a
%res5 = alloca i64
%res17 = alloca i64
%res34 = alloca i64
%lres44 = alloca i64
%lres56 = alloca i64
%res77 = alloca i64
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %c.a
%t7 = load i64, i64* %k.a
%t8 = load i64, i64* %sp.a
%t9 = load i64, i64* %sn.a
%t10 = call i64 @ax_ord_index_slow(i64 %t6, i64 %t7, i64 %t8, i64 %t9)
store i64 %t10, i64* %res5
br label %end5
else5:
%t11 = load i64, i64* %c.a
%t12 = icmp slt i64 %t11, 8193
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %c.a
%t19 = load i64, i64* %k.a
%t20 = load i64, i64* %sp.a
%t21 = load i64, i64* %sn.a
%t22 = call i64 @ax_ord_index_slow(i64 %t18, i64 %t19, i64 %t20, i64 %t21)
store i64 %t22, i64* %res17
br label %end17
else17:
%t23 = load i64, i64* %c.a
%t24 = ashr i64 1, 1
%t25 = inttoptr i64 %t23 to i8*
%t26 = getelementptr i8, i8* %t25, i64 %t24
%t27 = bitcast i8* %t26 to i64*
%t28 = load i64, i64* %t27
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = sub i64 %t30, 3
%t32 = add i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
br i1 %t33, label %then34, label %else34
then34:
%t35 = load i64, i64* %c.a
%t36 = load i64, i64* %k.a
%t37 = load i64, i64* %sp.a
%t38 = load i64, i64* %sn.a
%t39 = call i64 @ax_ord_index_slow(i64 %t35, i64 %t36, i64 %t37, i64 %t38)
store i64 %t39, i64* %res34
br label %end34
else34:
%t40 = load i64, i64* %k.a
%t41 = and i64 %t40, 1
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t45 = icmp ne i64 %t43, 1
br i1 %t45, label %lb44, label %lsc44
lb44:
%t46 = load i64, i64* %k.a
%t47 = icmp sge i64 %t46, 1
%t48 = zext i1 %t47 to i64
%t49 = shl i64 %t48, 1
%t50 = or i64 %t49, 1
%t51 = icmp ne i64 %t50, 1
%t52 = zext i1 %t51 to i64
%t53 = shl i64 %t52, 1
%t54 = or i64 %t53, 1
store i64 %t54, i64* %lres44
br label %lend44
lsc44:
store i64 1, i64* %lres44
br label %lend44
lend44:
%t55 = load i64, i64* %lres44
%t57 = icmp ne i64 %t55, 1
br i1 %t57, label %lb56, label %lsc56
lb56:
%t58 = load i64, i64* %k.a
%t59 = load i64, i64* %c.a
%t60 = ashr i64 17, 1
%t61 = inttoptr i64 %t59 to i8*
%t62 = getelementptr i8, i8* %t61, i64 %t60
%t63 = bitcast i8* %t62 to i64*
%t64 = load i64, i64* %t63
%t65 = shl i64 %t64, 1
%t66 = or i64 %t65, 1
%t67 = icmp slt i64 %t58, %t66
%t68 = zext i1 %t67 to i64
%t69 = shl i64 %t68, 1
%t70 = or i64 %t69, 1
%t71 = icmp ne i64 %t70, 1
%t72 = zext i1 %t71 to i64
%t73 = shl i64 %t72, 1
%t74 = or i64 %t73, 1
store i64 %t74, i64* %lres56
br label %lend56
lsc56:
store i64 1, i64* %lres56
br label %lend56
lend56:
%t75 = load i64, i64* %lres56
%t76 = icmp ne i64 %t75, 1
br i1 %t76, label %then77, label %else77
then77:
%t78 = load i64, i64* %c.a
%t79 = ashr i64 33, 1
%t80 = inttoptr i64 %t78 to i8*
%t81 = getelementptr i8, i8* %t80, i64 %t79
%t82 = bitcast i8* %t81 to i64*
%t83 = load i64, i64* %t82
%t84 = load i64, i64* %k.a
%t85 = ashr i64 %t84, 1
%t86 = inttoptr i64 %t83 to i8*
%t87 = getelementptr i8, i8* %t86, i64 %t85
%t88 = load i8, i8* %t87
%t89 = zext i8 %t88 to i64
%t90 = shl i64 %t89, 1
%t91 = or i64 %t90, 1
store i64 %t91, i64* %res77
br label %end77
else77:
%t92 = load i64, i64* %c.a
%t93 = load i64, i64* %k.a
%t94 = load i64, i64* %sp.a
%t95 = load i64, i64* %sn.a
%t96 = call i64 @ax_ord_index_slow(i64 %t92, i64 %t93, i64 %t94, i64 %t95)
store i64 %t96, i64* %res77
br label %end77
end77:
%t97 = load i64, i64* %res77
store i64 %t97, i64* %res34
br label %end34
end34:
%t98 = load i64, i64* %res34
store i64 %t98, i64* %res17
br label %end17
end17:
%t99 = load i64, i64* %res17
store i64 %t99, i64* %res5
br label %end5
end5:
%t100 = load i64, i64* %res5
ret i64 %t100
}
define available_externally i64 @ax_push(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%l.a = alloca i64
store i64 %p0, i64* %l.a
%x.a = alloca i64
store i64 %p1, i64* %x.a
%len.s8 = alloca i64
%res23 = alloca i64
%g.s27 = alloca i64
%$stmt$14716.s45 = alloca i64
%$stmt$14731.s55 = alloca i64
%t0 = load i64, i64* %l.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %len.s8
%t9 = load i64, i64* %len.s8
%t10 = load i64, i64* %l.a
%t11 = ashr i64 33, 1
%t12 = inttoptr i64 %t10 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%t18 = icmp slt i64 %t9, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
br i1 %t22, label %then23, label %else23
then23:
store i64 1, i64* %res23
br label %end23
else23:
%t24 = load i64, i64* %l.a
%t25 = call i64 @ax_grow_list(i64 %t24)
store i64 %t25, i64* %res23
br label %end23
end23:
%t26 = load i64, i64* %res23
store i64 %t26, i64* %g.s27
%t28 = load i64, i64* %l.a
%t29 = ashr i64 49, 1
%t30 = inttoptr i64 %t28 to i8*
%t31 = getelementptr i8, i8* %t30, i64 %t29
%t32 = bitcast i8* %t31 to i64*
%t33 = load i64, i64* %t32
%t34 = load i64, i64* %len.s8
%t35 = ashr i64 %t34, 1
%t36 = ashr i64 17, 1
%t37 = mul i64 %t35, %t36
%t38 = shl i64 %t37, 1
%t39 = or i64 %t38, 1
%t40 = load i64, i64* %x.a
%t41 = ashr i64 %t39, 1
%t42 = inttoptr i64 %t33 to i8*
%t43 = getelementptr i8, i8* %t42, i64 %t41
%t44 = bitcast i8* %t43 to i64*
store i64 %t40, i64* %t44
store i64 %t33, i64* %$stmt$14716.s45
%t46 = load i64, i64* %l.a
%t47 = load i64, i64* %len.s8
%t48 = add i64 %t47, 3
%t49 = add i64 %t48, -1
%t50 = ashr i64 %t49, 1
%t51 = ashr i64 17, 1
%t52 = inttoptr i64 %t46 to i8*
%t53 = getelementptr i8, i8* %t52, i64 %t51
%t54 = bitcast i8* %t53 to i64*
store i64 %t50, i64* %t54
store i64 %t46, i64* %$stmt$14731.s55
%t56 = load i64, i64* %l.a
ret i64 %t56
}
define available_externally i64 @ax_set_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) inlinehint nounwind {
entry:
%l.a = alloca i64
store i64 %p0, i64* %l.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%x.a = alloca i64
store i64 %p2, i64* %x.a
%sp.a = alloca i64
store i64 %p3, i64* %sp.a
%sn.a = alloca i64
store i64 %p4, i64* %sn.a
%res5 = alloca i64
%res22 = alloca i64
%lres32 = alloca i64
%lres44 = alloca i64
%res65 = alloca i64
%g.s83 = alloca i64
%t0 = load i64, i64* %l.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %l.a
%t7 = load i64, i64* %i.a
%t8 = load i64, i64* %sp.a
%t9 = load i64, i64* %sn.a
%t10 = call i64 @ax_set_bad(i64 %t6, i64 %t7, i64 %t8, i64 %t9)
store i64 %t10, i64* %res5
br label %end5
else5:
%t11 = load i64, i64* %l.a
%t12 = ashr i64 1, 1
%t13 = inttoptr i64 %t11 to i8*
%t14 = getelementptr i8, i8* %t13, i64 %t12
%t15 = bitcast i8* %t14 to i64*
%t16 = load i64, i64* %t15
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%t19 = sub i64 %t18, 5
%t20 = add i64 %t19, 1
%t21 = icmp ne i64 %t20, 1
br i1 %t21, label %then22, label %else22
then22:
%t23 = load i64, i64* %l.a
%t24 = load i64, i64* %i.a
%t25 = load i64, i64* %sp.a
%t26 = load i64, i64* %sn.a
%t27 = call i64 @ax_set_bad(i64 %t23, i64 %t24, i64 %t25, i64 %t26)
store i64 %t27, i64* %res22
br label %end22
else22:
%t28 = load i64, i64* %i.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t33 = icmp ne i64 %t31, 1
br i1 %t33, label %lb32, label %lsc32
lb32:
%t34 = load i64, i64* %i.a
%t35 = icmp sge i64 %t34, 1
%t36 = zext i1 %t35 to i64
%t37 = shl i64 %t36, 1
%t38 = or i64 %t37, 1
%t39 = icmp ne i64 %t38, 1
%t40 = zext i1 %t39 to i64
%t41 = shl i64 %t40, 1
%t42 = or i64 %t41, 1
store i64 %t42, i64* %lres32
br label %lend32
lsc32:
store i64 1, i64* %lres32
br label %lend32
lend32:
%t43 = load i64, i64* %lres32
%t45 = icmp ne i64 %t43, 1
br i1 %t45, label %lb44, label %lsc44
lb44:
%t46 = load i64, i64* %i.a
%t47 = load i64, i64* %l.a
%t48 = ashr i64 17, 1
%t49 = inttoptr i64 %t47 to i8*
%t50 = getelementptr i8, i8* %t49, i64 %t48
%t51 = bitcast i8* %t50 to i64*
%t52 = load i64, i64* %t51
%t53 = shl i64 %t52, 1
%t54 = or i64 %t53, 1
%t55 = icmp slt i64 %t46, %t54
%t56 = zext i1 %t55 to i64
%t57 = shl i64 %t56, 1
%t58 = or i64 %t57, 1
%t59 = icmp ne i64 %t58, 1
%t60 = zext i1 %t59 to i64
%t61 = shl i64 %t60, 1
%t62 = or i64 %t61, 1
store i64 %t62, i64* %lres44
br label %lend44
lsc44:
store i64 1, i64* %lres44
br label %lend44
lend44:
%t63 = load i64, i64* %lres44
%t64 = icmp ne i64 %t63, 1
br i1 %t64, label %then65, label %else65
then65:
%t66 = load i64, i64* %l.a
%t67 = ashr i64 49, 1
%t68 = inttoptr i64 %t66 to i8*
%t69 = getelementptr i8, i8* %t68, i64 %t67
%t70 = bitcast i8* %t69 to i64*
%t71 = load i64, i64* %t70
%t72 = load i64, i64* %i.a
%t73 = ashr i64 %t72, 1
%t74 = ashr i64 17, 1
%t75 = mul i64 %t73, %t74
%t76 = shl i64 %t75, 1
%t77 = or i64 %t76, 1
%t78 = load i64, i64* %x.a
%t79 = ashr i64 %t77, 1
%t80 = inttoptr i64 %t71 to i8*
%t81 = getelementptr i8, i8* %t80, i64 %t79
%t82 = bitcast i8* %t81 to i64*
store i64 %t78, i64* %t82
store i64 %t71, i64* %g.s83
%t84 = load i64, i64* %l.a
store i64 %t84, i64* %res65
br label %end65
else65:
%t85 = load i64, i64* %l.a
%t86 = load i64, i64* %i.a
%t87 = load i64, i64* %sp.a
%t88 = load i64, i64* %sn.a
%t89 = call i64 @ax_set_bad(i64 %t85, i64 %t86, i64 %t87, i64 %t88)
store i64 %t89, i64* %res65
br label %end65
end65:
%t90 = load i64, i64* %res65
store i64 %t90, i64* %res22
br label %end22
end22:
%t91 = load i64, i64* %res22
store i64 %t91, i64* %res5
br label %end5
end5:
%t92 = load i64, i64* %res5
ret i64 %t92
}
define available_externally i64 @ax_str_eq(i64 %p0, i64 %p1) inlinehint nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%la.s8 = alloca i64
%lb.s17 = alloca i64
%res23 = alloca i64
%t0 = load i64, i64* %a.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
store i64 %t7, i64* %la.s8
%t9 = load i64, i64* %b.a
%t10 = ashr i64 17, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
store i64 %t16, i64* %lb.s17
%t18 = load i64, i64* %la.s8
%t19 = load i64, i64* %lb.s17
%t20 = sub i64 %t18, %t19
%t21 = add i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
br i1 %t22, label %then23, label %else23
then23:
store i64 1, i64* %res23
br label %end23
else23:
%t24 = load i64, i64* %a.a
%t25 = ashr i64 33, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %b.a
%t31 = ashr i64 33, 1
%t32 = inttoptr i64 %t30 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
%t36 = load i64, i64* %la.s8
%t37 = call i64 @ax_bytes_eq(i64 %t29, i64 %t35, i64 %t36)
store i64 %t37, i64* %res23
br label %end23
end23:
%t38 = load i64, i64* %res23
ret i64 %t38
}
define available_externally i64 @ax_streq_bytes(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint nounwind {
entry:
%pa.a = alloca i64
store i64 %p0, i64* %pa.a
%pb.a = alloca i64
store i64 %p1, i64* %pb.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%res7 = alloca i64
%res29 = alloca i64
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %n.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %pa.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = inttoptr i64 %t8 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = load i8, i8* %t12
%t14 = zext i8 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = load i64, i64* %pb.a
%t18 = load i64, i64* %i.a
%t19 = ashr i64 %t18, 1
%t20 = inttoptr i64 %t17 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = load i8, i8* %t21
%t23 = zext i8 %t22 to i64
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%t26 = sub i64 %t16, %t25
%t27 = add i64 %t26, 1
%t28 = icmp ne i64 %t27, 1
br i1 %t28, label %then29, label %else29
then29:
store i64 1, i64* %res29
br label %end29
else29:
%t30 = load i64, i64* %pa.a
%t31 = load i64, i64* %pb.a
%t32 = load i64, i64* %i.a
%t33 = add i64 %t32, 3
%t34 = add i64 %t33, -1
%t35 = load i64, i64* %n.a
%t36 = call i64 @ax_streq_bytes(i64 %t30, i64 %t31, i64 %t34, i64 %t35)
store i64 %t36, i64* %res29
br label %end29
end29:
%t37 = load i64, i64* %res29
store i64 %t37, i64* %res7
br label %end7
else7:
store i64 3, i64* %res7
br label %end7
end7:
%t38 = load i64, i64* %res7
ret i64 %t38
}
define i64 @ax_$fe$k0(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%p0.a = alloca i64
store i64 %p0, i64* %p0.a
%p1.a = alloca i64
store i64 %p1, i64* %p1.a
%p2.a = alloca i64
store i64 %p2, i64* %p2.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%fer3 = alloca i64
%res8 = alloca i64
%res13 = alloca i64
%d.s27 = alloca i64
%fes33 = alloca i64
%$fr.s34 = alloca i64
%t0 = load i64, i64* %p0.a
%t1 = load i64, i64* %p1.a
%t2 = load i64, i64* %p2.a
store i64 1, i64* %fer3
%fea3.0 = and i64 %t0, 7
%feb3.0 = icmp eq i64 %fea3.0, 0
%fec3.0 = icmp sge i64 %t0, 4096
%fed3.0 = and i1 %feb3.0, %fec3.0
br i1 %fed3.0, label %fel3.0, label %feend3
fel3.0:
%fee3.0 = inttoptr i64 %t0 to i64*
%fef3.0 = load i64, i64* %fee3.0
%feg3.0 = sub i64 %fef3.0, 2
%feh3.0 = and i64 %feg3.0, -3
%fei3.0 = icmp eq i64 %feh3.0, 0
br i1 %fei3.0, label %feend3, label %fen3.0
fen3.0:
%fea3.1 = and i64 %t1, 7
%feb3.1 = icmp eq i64 %fea3.1, 0
%fec3.1 = icmp sge i64 %t1, 4096
%fed3.1 = and i1 %feb3.1, %fec3.1
br i1 %fed3.1, label %fel3.1, label %feend3
fel3.1:
%fee3.1 = inttoptr i64 %t1 to i64*
%fef3.1 = load i64, i64* %fee3.1
%feg3.1 = sub i64 %fef3.1, 2
%feh3.1 = and i64 %feg3.1, -3
%fei3.1 = icmp eq i64 %feh3.1, 0
br i1 %fei3.1, label %feend3, label %fen3.1
fen3.1:
%fea3.2 = and i64 %t2, 7
%feb3.2 = icmp eq i64 %fea3.2, 0
%fec3.2 = icmp sge i64 %t2, 4096
%fed3.2 = and i1 %feb3.2, %fec3.2
br i1 %fed3.2, label %fel3.2, label %feend3
fel3.2:
%fee3.2 = inttoptr i64 %t2 to i64*
%fef3.2 = load i64, i64* %fee3.2
%feg3.2 = sub i64 %fef3.2, 2
%feh3.2 = and i64 %feg3.2, -3
%fei3.2 = icmp eq i64 %feh3.2, 0
br i1 %fei3.2, label %feend3, label %fen3.2
fen3.2:
store i64 3, i64* %fer3
br label %feend3
feend3:
%fev3 = load i64, i64* %fer3
%t4 = call i64 @ax_eq(i64 %fev3, i64 3)
%t5 = icmp ne i64 %t4, 1
%t6 = select i1 %t5, i64 6, i64 2
%t7 = icmp eq i64 %t6, 6
br i1 %t7, label %then8, label %else8
then8:
%t9 = load i64, i64* %n.a
%t10 = icmp slt i64 %t9, 3
%t11 = select i1 %t10, i64 6, i64 2
%t12 = icmp eq i64 %t11, 6
br i1 %t12, label %then13, label %else13
then13:
store i64 9, i64* %res13
br label %end13
else13:
%t14 = load i64, i64* %n.a
%t15 = ashr i64 %t14, 1
%t16 = add i64 9, -1
%t17 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t15, i64 %t16)
%t18 = extractvalue {i64, i1} %t17, 0
%t19 = extractvalue {i64, i1} %t17, 1
br i1 %t19, label %axtrap20, label %axok20
axtrap20:
%t21 = call i64 @ax_ovf_die(i64 85)
unreachable
axok20:
%t22 = or i64 %t18, 1
store i64 %t22, i64* %res13
br label %end13
end13:
%t23 = load i64, i64* %res13
%t24 = ashr i64 %t23, 1
%t25 = call i8* @malloc(i64 %t24)
%t26 = ptrtoint i8* %t25 to i64
store i64 %t26, i64* %d.s27
%t28 = load i64, i64* %p0.a
%t29 = load i64, i64* %p1.a
%t30 = load i64, i64* %p2.a
%t31 = load i64, i64* %d.s27
%t32 = load i64, i64* %n.a
%feq33.0 = inttoptr i64 %t28 to i8*
%feq33.1 = inttoptr i64 %t29 to i8*
%feq33.2 = inttoptr i64 %t30 to i8*
%feq33.3 = inttoptr i64 %t31 to i8*
%fen33 = ashr i64 %t32, 1
store i64 0, i64* %fes33
br label %feh33
feh33:
%fei33 = load i64, i64* %fes33
%fec33 = icmp slt i64 %fei33, %fen33
br i1 %fec33, label %feb33, label %fex33
feb33:
%feo33 = mul i64 %fei33, 4
%fe33.0 = getelementptr i8, i8* %feq33.0, i64 %feo33
%fe33.1 = bitcast i8* %fe33.0 to float*
%fe33.2 = load float, float* %fe33.1
%fe33.3 = fpext float %fe33.2 to double
%fe33.4 = getelementptr i8, i8* %feq33.1, i64 %feo33
%fe33.5 = bitcast i8* %fe33.4 to float*
%fe33.6 = load float, float* %fe33.5
%fe33.7 = fpext float %fe33.6 to double
%fe33.8 = getelementptr i8, i8* %feq33.2, i64 %feo33
%fe33.9 = bitcast i8* %fe33.8 to float*
%fe33.10 = load float, float* %fe33.9
%fe33.11 = fpext float %fe33.10 to double
%fe33.12 = fadd double %fe33.3, %fe33.7
%fe33.13 = fptrunc double %fe33.12 to float
%fe33.14 = fpext float %fe33.13 to double
%fe33.15 = fmul double %fe33.14, %fe33.11
%fe33.16 = fptrunc double %fe33.15 to float
%fe33.17 = fpext float %fe33.16 to double
%fe33.18 = fsub double %fe33.17, %fe33.3
%fe33.19 = fptrunc double %fe33.18 to float
%fe33.20 = fpext float %fe33.19 to double
%fe33.21 = fdiv double %fe33.20, %fe33.7
%fe33.22 = fptrunc double %fe33.21 to float
%fe33.23 = getelementptr i8, i8* %feq33.3, i64 %feo33
%fe33.24 = bitcast i8* %fe33.23 to float*
store float %fe33.22, float* %fe33.24
%fe33.25 = add i64 %fei33, 1
store i64 %fe33.25, i64* %fes33
br label %feh33
fex33:
store i64 1, i64* %$fr.s34
%t35 = load i64, i64* %d.s27
store i64 %t35, i64* %res8
br label %end8
else8:
%t36 = load i64, i64* %p0.a
%t37 = load i64, i64* %p1.a
%t38 = load i64, i64* %n.a
%t39 = call i64 @ax_arrf_add(i64 %t36, i64 %t37, i64 %t38)
%t40 = load i64, i64* %p2.a
%t41 = load i64, i64* %n.a
%t42 = call i64 @ax_arrf_mul(i64 %t39, i64 %t40, i64 %t41)
%t43 = load i64, i64* %p0.a
%t44 = load i64, i64* %n.a
%t45 = call i64 @ax_arrf_sub(i64 %t42, i64 %t43, i64 %t44)
%t46 = load i64, i64* %p1.a
%t47 = load i64, i64* %n.a
%t48 = call i64 @ax_arrf_div(i64 %t45, i64 %t46, i64 %t47)
store i64 %t48, i64* %res8
br label %end8
end8:
%t49 = load i64, i64* %res8
ret i64 %t49
}
define i64 @ax_$loop$arrf_add$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%a.a = alloca i64
store i64 %p2, i64* %a.a
%b.a = alloca i64
store i64 %p3, i64* %b.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
%n.a = alloca i64
store i64 %p5, i64* %n.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s120 = alloca i64
%fls0.0 = alloca i64
%fl23 = and i64 %p0, 1
%fl24 = icmp ne i64 %fl23, 0
%fli0 = ashr i64 %p0, 1
%fl25 = icmp ule i64 %fli0, 288230376151711744
%fl26 = and i64 %p1, 1
%fl27 = icmp ne i64 %fl26, 0
%fli1 = ashr i64 %p1, 1
%fl28 = icmp ule i64 %fli1, 288230376151711744
%fl29 = and i64 %p2, 7
%fl30 = icmp eq i64 %fl29, 0
%fl31 = icmp sge i64 %p2, 4096
%fl32 = and i64 %p3, 7
%fl33 = icmp eq i64 %fl32, 0
%fl34 = icmp sge i64 %p3, 4096
%fl35 = and i64 %p4, 7
%fl36 = icmp eq i64 %fl35, 0
%fl37 = icmp sge i64 %p4, 4096
%fl38 = icmp ne i64 %p4, %p2
%fl39 = icmp ne i64 %p4, %p3
%fl40 = and i1 %fl24, %fl25
%fl41 = and i1 %fl40, %fl27
%fl42 = and i1 %fl41, %fl28
%fl43 = and i1 %fl42, %fl30
%fl44 = and i1 %fl43, %fl31
%fl45 = and i1 %fl44, %fl33
%fl46 = and i1 %fl45, %fl34
%fl47 = and i1 %fl46, %fl36
%fl48 = and i1 %fl47, %fl37
%fl49 = and i1 %fl48, %fl38
%fl50 = and i1 %fl49, %fl39
br i1 %fl50, label %flgt, label %flslow
flgt:
%fl51 = inttoptr i64 %p2 to i64*
%fl52 = load i64, i64* %fl51
%fl53 = sub i64 %fl52, 2
%fl54 = and i64 %fl53, -3
%fl55 = icmp ne i64 %fl54, 0
%fl56 = inttoptr i64 %p3 to i64*
%fl57 = load i64, i64* %fl56
%fl58 = sub i64 %fl57, 2
%fl59 = and i64 %fl58, -3
%fl60 = icmp ne i64 %fl59, 0
%fl61 = and i1 %fl55, %fl60
br i1 %fl61, label %flgo, label %flslow
flgo:
%flq2 = inttoptr i64 %p2 to i8*
%flq3 = inttoptr i64 %p3 to i8*
%flq4 = inttoptr i64 %p4 to i8*
store i64 %fli0, i64* %fls0.0
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.0
%fl4 = icmp slt i64 %fl1, %fli1
br i1 %fl4, label %flt3, label %fle3
flt3:
%fl5 = mul i64 %fl1, 4
%fl6 = mul i64 %fl1, 4
%fl7 = getelementptr i8, i8* %flq2, i64 %fl6
%fl8 = bitcast i8* %fl7 to float*
%fl9 = load float, float* %fl8
%fl10 = fpext float %fl9 to double
%fl11 = mul i64 %fl1, 4
%fl12 = getelementptr i8, i8* %flq3, i64 %fl11
%fl13 = bitcast i8* %fl12 to float*
%fl14 = load float, float* %fl13
%fl15 = fpext float %fl14 to double
%fl16 = fadd double %fl10, %fl15
%fl17 = fptrunc double %fl16 to float
%fl18 = getelementptr i8, i8* %flq4, i64 %fl5
%fl19 = bitcast i8* %fl18 to float*
store float %fl17, float* %fl19
%fl20 = add i64 %fl1, 1
store i64 %fl20, i64* %fls0.0
br label %flh0
fle3:
%fl21 = shl i64 0, 1
%fl22 = or i64 %fl21, 1
ret i64 %fl22
flslow:
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %d.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str0c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = load i64, i64* %a.a
%t21 = or i64 %t19, 4
%t22 = icmp ne i64 %t21, 6
br i1 %t22, label %castok20, label %castbad20
castbad20:
%t23 = call i64 @ax_cast_die(i64 %t19, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([165 x i8]* @.str3 to i64), i64 331)
unreachable
castok20:
%t24 = load i64, i64* %i.s7
%t25 = ashr i64 %t24, 1
%t26 = add i64 9, -1
%t27 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t25, i64 %t26)
%t28 = extractvalue {i64, i1} %t27, 0
%t29 = extractvalue {i64, i1} %t27, 1
br i1 %t29, label %axtrap30, label %axok30
axtrap30:
%t31 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str4c, i64 0, i64 1) to i64
%t32 = call i64 @ax_cap_dead(i64 %t31)
unreachable
axok30:
%t33 = or i64 %t28, 1
%t35 = inttoptr i64 %t19 to i64*
%t36 = load i64, i64* %t35
%t37 = sub i64 %t36, 2
%t38 = and i64 %t37, -3
%t39 = icmp eq i64 %t38, 0
br i1 %t39, label %bwgt34, label %bwh34
bwgt34:
%t40 = icmp eq i64 %t36, 4
br i1 %t40, label %bwg34, label %bwgl34
bwgl34:
%t41 = call i64 @ax_buf_elem(i64 %t19, i64 %t33)
%t42 = icmp eq i64 %t41, 0
br i1 %t42, label %bwh34, label %bwg34
bwg34:
%t43 = phi i64 [ %t19, %bwgt34 ], [ %t41, %bwgl34 ]
%t44 = add i64 %t43, 24
%t45 = inttoptr i64 %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = add i64 %t43, 32
%t48 = inttoptr i64 %t47 to i64*
%t49 = load i64, i64* %t48
%t50 = ashr i64 %t49, 1
%t51 = ashr i64 %t33, 1
%t52 = mul i64 %t50, 4
%t53 = icmp slt i64 %t51, 0
%t54 = icmp sge i64 %t51, %t52
%t55 = or i1 %t53, %t54
br i1 %t55, label %bwoob34, label %bwok34
bwoob34:
%t56 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str6c, i64 0, i64 1) to i64
%t57 = call i64 @ax_cap_dead(i64 %t56)
unreachable
bwok34:
br label %bwj34
bwh34:
br label %bwj34
bwj34:
%t58 = phi i64 [ %t46, %bwok34 ], [ %t19, %bwh34 ]
%t59 = ashr i64 %t33, 1
%t60 = inttoptr i64 %t58 to i8*
%t61 = getelementptr i8, i8* %t60, i64 %t59
%t62 = bitcast i8* %t61 to float*
%t63 = load float, float* %t62
%t64 = fpext float %t63 to double
%t65 = call i64 @ax_boxf(double %t64)
%t66 = load i64, i64* %b.a
%t68 = or i64 %t66, 4
%t69 = icmp ne i64 %t68, 6
br i1 %t69, label %castok67, label %castbad67
castbad67:
%t70 = call i64 @ax_cast_die(i64 %t66, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([73 x i8]* @.str8 to i64), i64 147)
unreachable
castok67:
%t71 = load i64, i64* %i.s7
%t72 = ashr i64 %t71, 1
%t73 = add i64 9, -1
%t74 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t72, i64 %t73)
%t75 = extractvalue {i64, i1} %t74, 0
%t76 = extractvalue {i64, i1} %t74, 1
br i1 %t76, label %axtrap77, label %axok77
axtrap77:
%t78 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str9c, i64 0, i64 1) to i64
%t79 = call i64 @ax_cap_dead(i64 %t78)
unreachable
axok77:
%t80 = or i64 %t75, 1
%t82 = inttoptr i64 %t66 to i64*
%t83 = load i64, i64* %t82
%t84 = sub i64 %t83, 2
%t85 = and i64 %t84, -3
%t86 = icmp eq i64 %t85, 0
br i1 %t86, label %bwgt81, label %bwh81
bwgt81:
%t87 = icmp eq i64 %t83, 4
br i1 %t87, label %bwg81, label %bwgl81
bwgl81:
%t88 = call i64 @ax_buf_elem(i64 %t66, i64 %t80)
%t89 = icmp eq i64 %t88, 0
br i1 %t89, label %bwh81, label %bwg81
bwg81:
%t90 = phi i64 [ %t66, %bwgt81 ], [ %t88, %bwgl81 ]
%t91 = add i64 %t90, 24
%t92 = inttoptr i64 %t91 to i64*
%t93 = load i64, i64* %t92
%t94 = add i64 %t90, 32
%t95 = inttoptr i64 %t94 to i64*
%t96 = load i64, i64* %t95
%t97 = ashr i64 %t96, 1
%t98 = ashr i64 %t80, 1
%t99 = mul i64 %t97, 4
%t100 = icmp slt i64 %t98, 0
%t101 = icmp sge i64 %t98, %t99
%t102 = or i1 %t100, %t101
br i1 %t102, label %bwoob81, label %bwok81
bwoob81:
%t103 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str11c, i64 0, i64 1) to i64
%t104 = call i64 @ax_cap_dead(i64 %t103)
unreachable
bwok81:
br label %bwj81
bwh81:
br label %bwj81
bwj81:
%t105 = phi i64 [ %t93, %bwok81 ], [ %t66, %bwh81 ]
%t106 = ashr i64 %t80, 1
%t107 = inttoptr i64 %t105 to i8*
%t108 = getelementptr i8, i8* %t107, i64 %t106
%t109 = bitcast i8* %t108 to float*
%t110 = load float, float* %t109
%t111 = fpext float %t110 to double
%t112 = call i64 @ax_boxf(double %t111)
%t113 = call i64 @ax_fadd(i64 %t65, i64 %t112)
%t114 = call double @ax_unboxf(i64 %t113)
%t115 = fptrunc double %t114 to float
%t116 = ashr i64 %t18, 1
%t117 = inttoptr i64 %t8 to i8*
%t118 = getelementptr i8, i8* %t117, i64 %t116
%t119 = bitcast i8* %t118 to float*
store float %t115, float* %t119
store i64 %t8, i64* %$ld$1.s120
%t121 = load i64, i64* %$i$1.a
%t122 = add i64 %t121, 2
%t123 = load i64, i64* %$b$1.a
%t124 = load i64, i64* %a.a
%t125 = load i64, i64* %b.a
%t126 = load i64, i64* %d.a
%t127 = load i64, i64* %n.a
%t128 = call i64 @ax_$loop$arrf_add$1(i64 %t122, i64 %t123, i64 %t124, i64 %t125, i64 %t126, i64 %t127)
store i64 %t128, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t129 = load i64, i64* %res5
ret i64 %t129
}
define i64 @ax_$loop$arrf_div$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%a.a = alloca i64
store i64 %p2, i64* %a.a
%b.a = alloca i64
store i64 %p3, i64* %b.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
%n.a = alloca i64
store i64 %p5, i64* %n.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s120 = alloca i64
%fls0.0 = alloca i64
%fl23 = and i64 %p0, 1
%fl24 = icmp ne i64 %fl23, 0
%fli0 = ashr i64 %p0, 1
%fl25 = icmp ule i64 %fli0, 288230376151711744
%fl26 = and i64 %p1, 1
%fl27 = icmp ne i64 %fl26, 0
%fli1 = ashr i64 %p1, 1
%fl28 = icmp ule i64 %fli1, 288230376151711744
%fl29 = and i64 %p2, 7
%fl30 = icmp eq i64 %fl29, 0
%fl31 = icmp sge i64 %p2, 4096
%fl32 = and i64 %p3, 7
%fl33 = icmp eq i64 %fl32, 0
%fl34 = icmp sge i64 %p3, 4096
%fl35 = and i64 %p4, 7
%fl36 = icmp eq i64 %fl35, 0
%fl37 = icmp sge i64 %p4, 4096
%fl38 = icmp ne i64 %p4, %p2
%fl39 = icmp ne i64 %p4, %p3
%fl40 = and i1 %fl24, %fl25
%fl41 = and i1 %fl40, %fl27
%fl42 = and i1 %fl41, %fl28
%fl43 = and i1 %fl42, %fl30
%fl44 = and i1 %fl43, %fl31
%fl45 = and i1 %fl44, %fl33
%fl46 = and i1 %fl45, %fl34
%fl47 = and i1 %fl46, %fl36
%fl48 = and i1 %fl47, %fl37
%fl49 = and i1 %fl48, %fl38
%fl50 = and i1 %fl49, %fl39
br i1 %fl50, label %flgt, label %flslow
flgt:
%fl51 = inttoptr i64 %p2 to i64*
%fl52 = load i64, i64* %fl51
%fl53 = sub i64 %fl52, 2
%fl54 = and i64 %fl53, -3
%fl55 = icmp ne i64 %fl54, 0
%fl56 = inttoptr i64 %p3 to i64*
%fl57 = load i64, i64* %fl56
%fl58 = sub i64 %fl57, 2
%fl59 = and i64 %fl58, -3
%fl60 = icmp ne i64 %fl59, 0
%fl61 = and i1 %fl55, %fl60
br i1 %fl61, label %flgo, label %flslow
flgo:
%flq2 = inttoptr i64 %p2 to i8*
%flq3 = inttoptr i64 %p3 to i8*
%flq4 = inttoptr i64 %p4 to i8*
store i64 %fli0, i64* %fls0.0
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.0
%fl4 = icmp slt i64 %fl1, %fli1
br i1 %fl4, label %flt3, label %fle3
flt3:
%fl5 = mul i64 %fl1, 4
%fl6 = mul i64 %fl1, 4
%fl7 = getelementptr i8, i8* %flq2, i64 %fl6
%fl8 = bitcast i8* %fl7 to float*
%fl9 = load float, float* %fl8
%fl10 = fpext float %fl9 to double
%fl11 = mul i64 %fl1, 4
%fl12 = getelementptr i8, i8* %flq3, i64 %fl11
%fl13 = bitcast i8* %fl12 to float*
%fl14 = load float, float* %fl13
%fl15 = fpext float %fl14 to double
%fl16 = fdiv double %fl10, %fl15
%fl17 = fptrunc double %fl16 to float
%fl18 = getelementptr i8, i8* %flq4, i64 %fl5
%fl19 = bitcast i8* %fl18 to float*
store float %fl17, float* %fl19
%fl20 = add i64 %fl1, 1
store i64 %fl20, i64* %fls0.0
br label %flh0
fle3:
%fl21 = shl i64 0, 1
%fl22 = or i64 %fl21, 1
ret i64 %fl22
flslow:
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %d.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str13c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = load i64, i64* %a.a
%t21 = or i64 %t19, 4
%t22 = icmp ne i64 %t21, 6
br i1 %t22, label %castok20, label %castbad20
castbad20:
%t23 = call i64 @ax_cast_die(i64 %t19, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([224 x i8]* @.str15 to i64), i64 449)
unreachable
castok20:
%t24 = load i64, i64* %i.s7
%t25 = ashr i64 %t24, 1
%t26 = add i64 9, -1
%t27 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t25, i64 %t26)
%t28 = extractvalue {i64, i1} %t27, 0
%t29 = extractvalue {i64, i1} %t27, 1
br i1 %t29, label %axtrap30, label %axok30
axtrap30:
%t31 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str16c, i64 0, i64 1) to i64
%t32 = call i64 @ax_cap_dead(i64 %t31)
unreachable
axok30:
%t33 = or i64 %t28, 1
%t35 = inttoptr i64 %t19 to i64*
%t36 = load i64, i64* %t35
%t37 = sub i64 %t36, 2
%t38 = and i64 %t37, -3
%t39 = icmp eq i64 %t38, 0
br i1 %t39, label %bwgt34, label %bwh34
bwgt34:
%t40 = icmp eq i64 %t36, 4
br i1 %t40, label %bwg34, label %bwgl34
bwgl34:
%t41 = call i64 @ax_buf_elem(i64 %t19, i64 %t33)
%t42 = icmp eq i64 %t41, 0
br i1 %t42, label %bwh34, label %bwg34
bwg34:
%t43 = phi i64 [ %t19, %bwgt34 ], [ %t41, %bwgl34 ]
%t44 = add i64 %t43, 24
%t45 = inttoptr i64 %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = add i64 %t43, 32
%t48 = inttoptr i64 %t47 to i64*
%t49 = load i64, i64* %t48
%t50 = ashr i64 %t49, 1
%t51 = ashr i64 %t33, 1
%t52 = mul i64 %t50, 4
%t53 = icmp slt i64 %t51, 0
%t54 = icmp sge i64 %t51, %t52
%t55 = or i1 %t53, %t54
br i1 %t55, label %bwoob34, label %bwok34
bwoob34:
%t56 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str18c, i64 0, i64 1) to i64
%t57 = call i64 @ax_cap_dead(i64 %t56)
unreachable
bwok34:
br label %bwj34
bwh34:
br label %bwj34
bwj34:
%t58 = phi i64 [ %t46, %bwok34 ], [ %t19, %bwh34 ]
%t59 = ashr i64 %t33, 1
%t60 = inttoptr i64 %t58 to i8*
%t61 = getelementptr i8, i8* %t60, i64 %t59
%t62 = bitcast i8* %t61 to float*
%t63 = load float, float* %t62
%t64 = fpext float %t63 to double
%t65 = call i64 @ax_boxf(double %t64)
%t66 = load i64, i64* %b.a
%t68 = or i64 %t66, 4
%t69 = icmp ne i64 %t68, 6
br i1 %t69, label %castok67, label %castbad67
castbad67:
%t70 = call i64 @ax_cast_die(i64 %t66, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([245 x i8]* @.str20 to i64), i64 491)
unreachable
castok67:
%t71 = load i64, i64* %i.s7
%t72 = ashr i64 %t71, 1
%t73 = add i64 9, -1
%t74 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t72, i64 %t73)
%t75 = extractvalue {i64, i1} %t74, 0
%t76 = extractvalue {i64, i1} %t74, 1
br i1 %t76, label %axtrap77, label %axok77
axtrap77:
%t78 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str21c, i64 0, i64 1) to i64
%t79 = call i64 @ax_cap_dead(i64 %t78)
unreachable
axok77:
%t80 = or i64 %t75, 1
%t82 = inttoptr i64 %t66 to i64*
%t83 = load i64, i64* %t82
%t84 = sub i64 %t83, 2
%t85 = and i64 %t84, -3
%t86 = icmp eq i64 %t85, 0
br i1 %t86, label %bwgt81, label %bwh81
bwgt81:
%t87 = icmp eq i64 %t83, 4
br i1 %t87, label %bwg81, label %bwgl81
bwgl81:
%t88 = call i64 @ax_buf_elem(i64 %t66, i64 %t80)
%t89 = icmp eq i64 %t88, 0
br i1 %t89, label %bwh81, label %bwg81
bwg81:
%t90 = phi i64 [ %t66, %bwgt81 ], [ %t88, %bwgl81 ]
%t91 = add i64 %t90, 24
%t92 = inttoptr i64 %t91 to i64*
%t93 = load i64, i64* %t92
%t94 = add i64 %t90, 32
%t95 = inttoptr i64 %t94 to i64*
%t96 = load i64, i64* %t95
%t97 = ashr i64 %t96, 1
%t98 = ashr i64 %t80, 1
%t99 = mul i64 %t97, 4
%t100 = icmp slt i64 %t98, 0
%t101 = icmp sge i64 %t98, %t99
%t102 = or i1 %t100, %t101
br i1 %t102, label %bwoob81, label %bwok81
bwoob81:
%t103 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str23c, i64 0, i64 1) to i64
%t104 = call i64 @ax_cap_dead(i64 %t103)
unreachable
bwok81:
br label %bwj81
bwh81:
br label %bwj81
bwj81:
%t105 = phi i64 [ %t93, %bwok81 ], [ %t66, %bwh81 ]
%t106 = ashr i64 %t80, 1
%t107 = inttoptr i64 %t105 to i8*
%t108 = getelementptr i8, i8* %t107, i64 %t106
%t109 = bitcast i8* %t108 to float*
%t110 = load float, float* %t109
%t111 = fpext float %t110 to double
%t112 = call i64 @ax_boxf(double %t111)
%t113 = call i64 @ax_fdiv(i64 %t65, i64 %t112)
%t114 = call double @ax_unboxf(i64 %t113)
%t115 = fptrunc double %t114 to float
%t116 = ashr i64 %t18, 1
%t117 = inttoptr i64 %t8 to i8*
%t118 = getelementptr i8, i8* %t117, i64 %t116
%t119 = bitcast i8* %t118 to float*
store float %t115, float* %t119
store i64 %t8, i64* %$ld$1.s120
%t121 = load i64, i64* %$i$1.a
%t122 = add i64 %t121, 2
%t123 = load i64, i64* %$b$1.a
%t124 = load i64, i64* %a.a
%t125 = load i64, i64* %b.a
%t126 = load i64, i64* %d.a
%t127 = load i64, i64* %n.a
%t128 = call i64 @ax_$loop$arrf_div$1(i64 %t122, i64 %t123, i64 %t124, i64 %t125, i64 %t126, i64 %t127)
store i64 %t128, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t129 = load i64, i64* %res5
ret i64 %t129
}
define i64 @ax_$loop$arrf_mul$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%a.a = alloca i64
store i64 %p2, i64* %a.a
%b.a = alloca i64
store i64 %p3, i64* %b.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
%n.a = alloca i64
store i64 %p5, i64* %n.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s120 = alloca i64
%fls0.0 = alloca i64
%fl23 = and i64 %p0, 1
%fl24 = icmp ne i64 %fl23, 0
%fli0 = ashr i64 %p0, 1
%fl25 = icmp ule i64 %fli0, 288230376151711744
%fl26 = and i64 %p1, 1
%fl27 = icmp ne i64 %fl26, 0
%fli1 = ashr i64 %p1, 1
%fl28 = icmp ule i64 %fli1, 288230376151711744
%fl29 = and i64 %p2, 7
%fl30 = icmp eq i64 %fl29, 0
%fl31 = icmp sge i64 %p2, 4096
%fl32 = and i64 %p3, 7
%fl33 = icmp eq i64 %fl32, 0
%fl34 = icmp sge i64 %p3, 4096
%fl35 = and i64 %p4, 7
%fl36 = icmp eq i64 %fl35, 0
%fl37 = icmp sge i64 %p4, 4096
%fl38 = icmp ne i64 %p4, %p2
%fl39 = icmp ne i64 %p4, %p3
%fl40 = and i1 %fl24, %fl25
%fl41 = and i1 %fl40, %fl27
%fl42 = and i1 %fl41, %fl28
%fl43 = and i1 %fl42, %fl30
%fl44 = and i1 %fl43, %fl31
%fl45 = and i1 %fl44, %fl33
%fl46 = and i1 %fl45, %fl34
%fl47 = and i1 %fl46, %fl36
%fl48 = and i1 %fl47, %fl37
%fl49 = and i1 %fl48, %fl38
%fl50 = and i1 %fl49, %fl39
br i1 %fl50, label %flgt, label %flslow
flgt:
%fl51 = inttoptr i64 %p2 to i64*
%fl52 = load i64, i64* %fl51
%fl53 = sub i64 %fl52, 2
%fl54 = and i64 %fl53, -3
%fl55 = icmp ne i64 %fl54, 0
%fl56 = inttoptr i64 %p3 to i64*
%fl57 = load i64, i64* %fl56
%fl58 = sub i64 %fl57, 2
%fl59 = and i64 %fl58, -3
%fl60 = icmp ne i64 %fl59, 0
%fl61 = and i1 %fl55, %fl60
br i1 %fl61, label %flgo, label %flslow
flgo:
%flq2 = inttoptr i64 %p2 to i8*
%flq3 = inttoptr i64 %p3 to i8*
%flq4 = inttoptr i64 %p4 to i8*
store i64 %fli0, i64* %fls0.0
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.0
%fl4 = icmp slt i64 %fl1, %fli1
br i1 %fl4, label %flt3, label %fle3
flt3:
%fl5 = mul i64 %fl1, 4
%fl6 = mul i64 %fl1, 4
%fl7 = getelementptr i8, i8* %flq2, i64 %fl6
%fl8 = bitcast i8* %fl7 to float*
%fl9 = load float, float* %fl8
%fl10 = fpext float %fl9 to double
%fl11 = mul i64 %fl1, 4
%fl12 = getelementptr i8, i8* %flq3, i64 %fl11
%fl13 = bitcast i8* %fl12 to float*
%fl14 = load float, float* %fl13
%fl15 = fpext float %fl14 to double
%fl16 = fmul double %fl10, %fl15
%fl17 = fptrunc double %fl16 to float
%fl18 = getelementptr i8, i8* %flq4, i64 %fl5
%fl19 = bitcast i8* %fl18 to float*
store float %fl17, float* %fl19
%fl20 = add i64 %fl1, 1
store i64 %fl20, i64* %fls0.0
br label %flh0
fle3:
%fl21 = shl i64 0, 1
%fl22 = or i64 %fl21, 1
ret i64 %fl22
flslow:
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %d.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str25c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = load i64, i64* %a.a
%t21 = or i64 %t19, 4
%t22 = icmp ne i64 %t21, 6
br i1 %t22, label %castok20, label %castbad20
castbad20:
%t23 = call i64 @ax_cast_die(i64 %t19, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([115 x i8]* @.str27 to i64), i64 231)
unreachable
castok20:
%t24 = load i64, i64* %i.s7
%t25 = ashr i64 %t24, 1
%t26 = add i64 9, -1
%t27 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t25, i64 %t26)
%t28 = extractvalue {i64, i1} %t27, 0
%t29 = extractvalue {i64, i1} %t27, 1
br i1 %t29, label %axtrap30, label %axok30
axtrap30:
%t31 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str28c, i64 0, i64 1) to i64
%t32 = call i64 @ax_cap_dead(i64 %t31)
unreachable
axok30:
%t33 = or i64 %t28, 1
%t35 = inttoptr i64 %t19 to i64*
%t36 = load i64, i64* %t35
%t37 = sub i64 %t36, 2
%t38 = and i64 %t37, -3
%t39 = icmp eq i64 %t38, 0
br i1 %t39, label %bwgt34, label %bwh34
bwgt34:
%t40 = icmp eq i64 %t36, 4
br i1 %t40, label %bwg34, label %bwgl34
bwgl34:
%t41 = call i64 @ax_buf_elem(i64 %t19, i64 %t33)
%t42 = icmp eq i64 %t41, 0
br i1 %t42, label %bwh34, label %bwg34
bwg34:
%t43 = phi i64 [ %t19, %bwgt34 ], [ %t41, %bwgl34 ]
%t44 = add i64 %t43, 24
%t45 = inttoptr i64 %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = add i64 %t43, 32
%t48 = inttoptr i64 %t47 to i64*
%t49 = load i64, i64* %t48
%t50 = ashr i64 %t49, 1
%t51 = ashr i64 %t33, 1
%t52 = mul i64 %t50, 4
%t53 = icmp slt i64 %t51, 0
%t54 = icmp sge i64 %t51, %t52
%t55 = or i1 %t53, %t54
br i1 %t55, label %bwoob34, label %bwok34
bwoob34:
%t56 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str30c, i64 0, i64 1) to i64
%t57 = call i64 @ax_cap_dead(i64 %t56)
unreachable
bwok34:
br label %bwj34
bwh34:
br label %bwj34
bwj34:
%t58 = phi i64 [ %t46, %bwok34 ], [ %t19, %bwh34 ]
%t59 = ashr i64 %t33, 1
%t60 = inttoptr i64 %t58 to i8*
%t61 = getelementptr i8, i8* %t60, i64 %t59
%t62 = bitcast i8* %t61 to float*
%t63 = load float, float* %t62
%t64 = fpext float %t63 to double
%t65 = call i64 @ax_boxf(double %t64)
%t66 = load i64, i64* %b.a
%t68 = or i64 %t66, 4
%t69 = icmp ne i64 %t68, 6
br i1 %t69, label %castok67, label %castbad67
castbad67:
%t70 = call i64 @ax_cast_die(i64 %t66, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([134 x i8]* @.str32 to i64), i64 269)
unreachable
castok67:
%t71 = load i64, i64* %i.s7
%t72 = ashr i64 %t71, 1
%t73 = add i64 9, -1
%t74 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t72, i64 %t73)
%t75 = extractvalue {i64, i1} %t74, 0
%t76 = extractvalue {i64, i1} %t74, 1
br i1 %t76, label %axtrap77, label %axok77
axtrap77:
%t78 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str33c, i64 0, i64 1) to i64
%t79 = call i64 @ax_cap_dead(i64 %t78)
unreachable
axok77:
%t80 = or i64 %t75, 1
%t82 = inttoptr i64 %t66 to i64*
%t83 = load i64, i64* %t82
%t84 = sub i64 %t83, 2
%t85 = and i64 %t84, -3
%t86 = icmp eq i64 %t85, 0
br i1 %t86, label %bwgt81, label %bwh81
bwgt81:
%t87 = icmp eq i64 %t83, 4
br i1 %t87, label %bwg81, label %bwgl81
bwgl81:
%t88 = call i64 @ax_buf_elem(i64 %t66, i64 %t80)
%t89 = icmp eq i64 %t88, 0
br i1 %t89, label %bwh81, label %bwg81
bwg81:
%t90 = phi i64 [ %t66, %bwgt81 ], [ %t88, %bwgl81 ]
%t91 = add i64 %t90, 24
%t92 = inttoptr i64 %t91 to i64*
%t93 = load i64, i64* %t92
%t94 = add i64 %t90, 32
%t95 = inttoptr i64 %t94 to i64*
%t96 = load i64, i64* %t95
%t97 = ashr i64 %t96, 1
%t98 = ashr i64 %t80, 1
%t99 = mul i64 %t97, 4
%t100 = icmp slt i64 %t98, 0
%t101 = icmp sge i64 %t98, %t99
%t102 = or i1 %t100, %t101
br i1 %t102, label %bwoob81, label %bwok81
bwoob81:
%t103 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str35c, i64 0, i64 1) to i64
%t104 = call i64 @ax_cap_dead(i64 %t103)
unreachable
bwok81:
br label %bwj81
bwh81:
br label %bwj81
bwj81:
%t105 = phi i64 [ %t93, %bwok81 ], [ %t66, %bwh81 ]
%t106 = ashr i64 %t80, 1
%t107 = inttoptr i64 %t105 to i8*
%t108 = getelementptr i8, i8* %t107, i64 %t106
%t109 = bitcast i8* %t108 to float*
%t110 = load float, float* %t109
%t111 = fpext float %t110 to double
%t112 = call i64 @ax_boxf(double %t111)
%t113 = call i64 @ax_fmul(i64 %t65, i64 %t112)
%t114 = call double @ax_unboxf(i64 %t113)
%t115 = fptrunc double %t114 to float
%t116 = ashr i64 %t18, 1
%t117 = inttoptr i64 %t8 to i8*
%t118 = getelementptr i8, i8* %t117, i64 %t116
%t119 = bitcast i8* %t118 to float*
store float %t115, float* %t119
store i64 %t8, i64* %$ld$1.s120
%t121 = load i64, i64* %$i$1.a
%t122 = add i64 %t121, 2
%t123 = load i64, i64* %$b$1.a
%t124 = load i64, i64* %a.a
%t125 = load i64, i64* %b.a
%t126 = load i64, i64* %d.a
%t127 = load i64, i64* %n.a
%t128 = call i64 @ax_$loop$arrf_mul$1(i64 %t122, i64 %t123, i64 %t124, i64 %t125, i64 %t126, i64 %t127)
store i64 %t128, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t129 = load i64, i64* %res5
ret i64 %t129
}
define i64 @ax_$loop$arrf_sub$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%a.a = alloca i64
store i64 %p2, i64* %a.a
%b.a = alloca i64
store i64 %p3, i64* %b.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
%n.a = alloca i64
store i64 %p5, i64* %n.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s120 = alloca i64
%fls0.0 = alloca i64
%fl23 = and i64 %p0, 1
%fl24 = icmp ne i64 %fl23, 0
%fli0 = ashr i64 %p0, 1
%fl25 = icmp ule i64 %fli0, 288230376151711744
%fl26 = and i64 %p1, 1
%fl27 = icmp ne i64 %fl26, 0
%fli1 = ashr i64 %p1, 1
%fl28 = icmp ule i64 %fli1, 288230376151711744
%fl29 = and i64 %p2, 7
%fl30 = icmp eq i64 %fl29, 0
%fl31 = icmp sge i64 %p2, 4096
%fl32 = and i64 %p3, 7
%fl33 = icmp eq i64 %fl32, 0
%fl34 = icmp sge i64 %p3, 4096
%fl35 = and i64 %p4, 7
%fl36 = icmp eq i64 %fl35, 0
%fl37 = icmp sge i64 %p4, 4096
%fl38 = icmp ne i64 %p4, %p2
%fl39 = icmp ne i64 %p4, %p3
%fl40 = and i1 %fl24, %fl25
%fl41 = and i1 %fl40, %fl27
%fl42 = and i1 %fl41, %fl28
%fl43 = and i1 %fl42, %fl30
%fl44 = and i1 %fl43, %fl31
%fl45 = and i1 %fl44, %fl33
%fl46 = and i1 %fl45, %fl34
%fl47 = and i1 %fl46, %fl36
%fl48 = and i1 %fl47, %fl37
%fl49 = and i1 %fl48, %fl38
%fl50 = and i1 %fl49, %fl39
br i1 %fl50, label %flgt, label %flslow
flgt:
%fl51 = inttoptr i64 %p2 to i64*
%fl52 = load i64, i64* %fl51
%fl53 = sub i64 %fl52, 2
%fl54 = and i64 %fl53, -3
%fl55 = icmp ne i64 %fl54, 0
%fl56 = inttoptr i64 %p3 to i64*
%fl57 = load i64, i64* %fl56
%fl58 = sub i64 %fl57, 2
%fl59 = and i64 %fl58, -3
%fl60 = icmp ne i64 %fl59, 0
%fl61 = and i1 %fl55, %fl60
br i1 %fl61, label %flgo, label %flslow
flgo:
%flq2 = inttoptr i64 %p2 to i8*
%flq3 = inttoptr i64 %p3 to i8*
%flq4 = inttoptr i64 %p4 to i8*
store i64 %fli0, i64* %fls0.0
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.0
%fl4 = icmp slt i64 %fl1, %fli1
br i1 %fl4, label %flt3, label %fle3
flt3:
%fl5 = mul i64 %fl1, 4
%fl6 = mul i64 %fl1, 4
%fl7 = getelementptr i8, i8* %flq2, i64 %fl6
%fl8 = bitcast i8* %fl7 to float*
%fl9 = load float, float* %fl8
%fl10 = fpext float %fl9 to double
%fl11 = mul i64 %fl1, 4
%fl12 = getelementptr i8, i8* %flq3, i64 %fl11
%fl13 = bitcast i8* %fl12 to float*
%fl14 = load float, float* %fl13
%fl15 = fpext float %fl14 to double
%fl16 = fsub double %fl10, %fl15
%fl17 = fptrunc double %fl16 to float
%fl18 = getelementptr i8, i8* %flq4, i64 %fl5
%fl19 = bitcast i8* %fl18 to float*
store float %fl17, float* %fl19
%fl20 = add i64 %fl1, 1
store i64 %fl20, i64* %fls0.0
br label %flh0
fle3:
%fl21 = shl i64 0, 1
%fl22 = or i64 %fl21, 1
ret i64 %fl22
flslow:
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %d.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str37c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = load i64, i64* %a.a
%t21 = or i64 %t19, 4
%t22 = icmp ne i64 %t21, 6
br i1 %t22, label %castok20, label %castbad20
castbad20:
%t23 = call i64 @ax_cast_die(i64 %t19, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([115 x i8]* @.str39 to i64), i64 231)
unreachable
castok20:
%t24 = load i64, i64* %i.s7
%t25 = ashr i64 %t24, 1
%t26 = add i64 9, -1
%t27 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t25, i64 %t26)
%t28 = extractvalue {i64, i1} %t27, 0
%t29 = extractvalue {i64, i1} %t27, 1
br i1 %t29, label %axtrap30, label %axok30
axtrap30:
%t31 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str40c, i64 0, i64 1) to i64
%t32 = call i64 @ax_cap_dead(i64 %t31)
unreachable
axok30:
%t33 = or i64 %t28, 1
%t35 = inttoptr i64 %t19 to i64*
%t36 = load i64, i64* %t35
%t37 = sub i64 %t36, 2
%t38 = and i64 %t37, -3
%t39 = icmp eq i64 %t38, 0
br i1 %t39, label %bwgt34, label %bwh34
bwgt34:
%t40 = icmp eq i64 %t36, 4
br i1 %t40, label %bwg34, label %bwgl34
bwgl34:
%t41 = call i64 @ax_buf_elem(i64 %t19, i64 %t33)
%t42 = icmp eq i64 %t41, 0
br i1 %t42, label %bwh34, label %bwg34
bwg34:
%t43 = phi i64 [ %t19, %bwgt34 ], [ %t41, %bwgl34 ]
%t44 = add i64 %t43, 24
%t45 = inttoptr i64 %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = add i64 %t43, 32
%t48 = inttoptr i64 %t47 to i64*
%t49 = load i64, i64* %t48
%t50 = ashr i64 %t49, 1
%t51 = ashr i64 %t33, 1
%t52 = mul i64 %t50, 4
%t53 = icmp slt i64 %t51, 0
%t54 = icmp sge i64 %t51, %t52
%t55 = or i1 %t53, %t54
br i1 %t55, label %bwoob34, label %bwok34
bwoob34:
%t56 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str42c, i64 0, i64 1) to i64
%t57 = call i64 @ax_cap_dead(i64 %t56)
unreachable
bwok34:
br label %bwj34
bwh34:
br label %bwj34
bwj34:
%t58 = phi i64 [ %t46, %bwok34 ], [ %t19, %bwh34 ]
%t59 = ashr i64 %t33, 1
%t60 = inttoptr i64 %t58 to i8*
%t61 = getelementptr i8, i8* %t60, i64 %t59
%t62 = bitcast i8* %t61 to float*
%t63 = load float, float* %t62
%t64 = fpext float %t63 to double
%t65 = call i64 @ax_boxf(double %t64)
%t66 = load i64, i64* %b.a
%t68 = or i64 %t66, 4
%t69 = icmp ne i64 %t68, 6
br i1 %t69, label %castok67, label %castbad67
castbad67:
%t70 = call i64 @ax_cast_die(i64 %t66, i64 ptrtoint ([124 x i8]* @.str2 to i64), i64 249, i64 ptrtoint ([101 x i8]* @.str44 to i64), i64 203)
unreachable
castok67:
%t71 = load i64, i64* %i.s7
%t72 = ashr i64 %t71, 1
%t73 = add i64 9, -1
%t74 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t72, i64 %t73)
%t75 = extractvalue {i64, i1} %t74, 0
%t76 = extractvalue {i64, i1} %t74, 1
br i1 %t76, label %axtrap77, label %axok77
axtrap77:
%t78 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str45c, i64 0, i64 1) to i64
%t79 = call i64 @ax_cap_dead(i64 %t78)
unreachable
axok77:
%t80 = or i64 %t75, 1
%t82 = inttoptr i64 %t66 to i64*
%t83 = load i64, i64* %t82
%t84 = sub i64 %t83, 2
%t85 = and i64 %t84, -3
%t86 = icmp eq i64 %t85, 0
br i1 %t86, label %bwgt81, label %bwh81
bwgt81:
%t87 = icmp eq i64 %t83, 4
br i1 %t87, label %bwg81, label %bwgl81
bwgl81:
%t88 = call i64 @ax_buf_elem(i64 %t66, i64 %t80)
%t89 = icmp eq i64 %t88, 0
br i1 %t89, label %bwh81, label %bwg81
bwg81:
%t90 = phi i64 [ %t66, %bwgt81 ], [ %t88, %bwgl81 ]
%t91 = add i64 %t90, 24
%t92 = inttoptr i64 %t91 to i64*
%t93 = load i64, i64* %t92
%t94 = add i64 %t90, 32
%t95 = inttoptr i64 %t94 to i64*
%t96 = load i64, i64* %t95
%t97 = ashr i64 %t96, 1
%t98 = ashr i64 %t80, 1
%t99 = mul i64 %t97, 4
%t100 = icmp slt i64 %t98, 0
%t101 = icmp sge i64 %t98, %t99
%t102 = or i1 %t100, %t101
br i1 %t102, label %bwoob81, label %bwok81
bwoob81:
%t103 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str47c, i64 0, i64 1) to i64
%t104 = call i64 @ax_cap_dead(i64 %t103)
unreachable
bwok81:
br label %bwj81
bwh81:
br label %bwj81
bwj81:
%t105 = phi i64 [ %t93, %bwok81 ], [ %t66, %bwh81 ]
%t106 = ashr i64 %t80, 1
%t107 = inttoptr i64 %t105 to i8*
%t108 = getelementptr i8, i8* %t107, i64 %t106
%t109 = bitcast i8* %t108 to float*
%t110 = load float, float* %t109
%t111 = fpext float %t110 to double
%t112 = call i64 @ax_boxf(double %t111)
%t113 = call i64 @ax_fsub(i64 %t65, i64 %t112)
%t114 = call double @ax_unboxf(i64 %t113)
%t115 = fptrunc double %t114 to float
%t116 = ashr i64 %t18, 1
%t117 = inttoptr i64 %t8 to i8*
%t118 = getelementptr i8, i8* %t117, i64 %t116
%t119 = bitcast i8* %t118 to float*
store float %t115, float* %t119
store i64 %t8, i64* %$ld$1.s120
%t121 = load i64, i64* %$i$1.a
%t122 = add i64 %t121, 2
%t123 = load i64, i64* %$b$1.a
%t124 = load i64, i64* %a.a
%t125 = load i64, i64* %b.a
%t126 = load i64, i64* %d.a
%t127 = load i64, i64* %n.a
%t128 = call i64 @ax_$loop$arrf_sub$1(i64 %t122, i64 %t123, i64 %t124, i64 %t125, i64 %t126, i64 %t127)
store i64 %t128, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t129 = load i64, i64* %res5
ret i64 %t129
}
define i64 @ax_$loop$mat_tabulate$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%f.a = alloca i64
store i64 %p2, i64* %f.a
%m.a = alloca i64
store i64 %p3, i64* %m.a
%n.a = alloca i64
store i64 %p4, i64* %n.a
%p.a = alloca i64
store i64 %p5, i64* %p.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s65 = alloca i64
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %p.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str49c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = load i64, i64* %f.a
%t20 = call i64 @ax_closure_fn(i64 %t19)
%t21 = call i64 @ax_closure_chk(i64 %t19, i64 7)
%t22 = inttoptr i64 %t20 to i64 (i64, i64, i64)*
%t23 = load i64, i64* %i.s7
%t24 = load i64, i64* %n.a
%t25 = ashr i64 %t23, 1
%t26 = ashr i64 %t24, 1
%t27 = icmp eq i64 %t26, 0
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str51c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
%t31 = sdiv i64 %t25, %t26
%t32 = icmp eq i64 %t31, 4611686018427387904
br i1 %t32, label %axtrap33, label %axok33
axtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str53c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axok33:
%t36 = shl i64 %t31, 1
%t37 = or i64 %t36, 1
%t38 = load i64, i64* %i.s7
%t39 = load i64, i64* %n.a
%t40 = ashr i64 %t38, 1
%t41 = ashr i64 %t39, 1
%t42 = icmp eq i64 %t41, 0
br i1 %t42, label %axtrap43, label %axok43
axtrap43:
%t44 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str55c, i64 0, i64 1) to i64
%t45 = call i64 @ax_cap_dead(i64 %t44)
unreachable
axok43:
%t46 = srem i64 %t40, %t41
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
%t49 = call i64 %t22(i64 %t19, i64 %t37, i64 %t48)
%t51 = and i64 %t49, 1
%t52 = icmp eq i64 %t51, 0
%t53 = icmp sge i64 %t49, 4096
%t54 = and i1 %t52, %t53
br i1 %t54, label %castld50, label %castbad50
castld50:
%t55 = inttoptr i64 %t49 to i64*
%t56 = load i64, i64* %t55
%t57 = icmp eq i64 %t56, 6
br i1 %t57, label %castok50, label %castbad50
castbad50:
%t58 = call i64 @ax_cast_die(i64 %t49, i64 ptrtoint ([117 x i8]* @.str57 to i64), i64 235, i64 ptrtoint ([215 x i8]* @.str58 to i64), i64 431)
unreachable
castok50:
%t59 = call double @ax_unboxf(i64 %t49)
%t60 = fptrunc double %t59 to float
%t61 = ashr i64 %t18, 1
%t62 = inttoptr i64 %t8 to i8*
%t63 = getelementptr i8, i8* %t62, i64 %t61
%t64 = bitcast i8* %t63 to float*
store float %t60, float* %t64
store i64 %t8, i64* %$ld$1.s65
%t66 = load i64, i64* %$i$1.a
%t67 = add i64 %t66, 2
%t68 = load i64, i64* %$b$1.a
%t69 = load i64, i64* %f.a
%t70 = load i64, i64* %m.a
%t71 = load i64, i64* %n.a
%t72 = load i64, i64* %p.a
%t73 = call i64 @ax_$loop$mat_tabulate$1(i64 %t67, i64 %t68, i64 %t69, i64 %t70, i64 %t71, i64 %t72)
store i64 %t73, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t74 = load i64, i64* %res5
ret i64 %t74
}
define i64 @ax_$loop$t_add$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) nounwind {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%N.a = alloca i64
store i64 %p1, i64* %N.a
%a.a = alloca i64
store i64 %p2, i64* %a.a
%b.a = alloca i64
store i64 %p3, i64* %b.a
%reps.a = alloca i64
store i64 %p4, i64* %reps.a
%res5 = alloca i64
%d.s10 = alloca i64
%i.s13 = alloca i64
%$ld$1.s14 = alloca i64
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %reps.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %a.a
%t7 = load i64, i64* %b.a
%t8 = load i64, i64* %N.a
%t9 = call i64 @ax_addv(i64 %t6, i64 %t7, i64 %t8)
store i64 %t9, i64* %d.s10
%t11 = load i64, i64* %i.a
%t12 = add i64 %t11, 2
store i64 %t12, i64* %i.s13
store i64 1, i64* %$ld$1.s14
%t15 = load i64, i64* %i.s13
%t16 = load i64, i64* %N.a
%t17 = load i64, i64* %a.a
%t18 = load i64, i64* %b.a
%t19 = load i64, i64* %reps.a
%t20 = call i64 @ax_$loop$t_add$1(i64 %t15, i64 %t16, i64 %t17, i64 %t18, i64 %t19)
store i64 %t20, i64* %res5
br label %end5
else5:
%t21 = load i64, i64* %i.a
store i64 %t21, i64* %res5
br label %end5
end5:
%t22 = load i64, i64* %res5
ret i64 %t22
}
define i64 @ax_$loop$t_chain$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) nounwind {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%N.a = alloca i64
store i64 %p1, i64* %N.a
%a.a = alloca i64
store i64 %p2, i64* %a.a
%b.a = alloca i64
store i64 %p3, i64* %b.a
%reps.a = alloca i64
store i64 %p4, i64* %reps.a
%res5 = alloca i64
%d.s11 = alloca i64
%i.s14 = alloca i64
%$ld$1.s15 = alloca i64
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %reps.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %a.a
%t7 = load i64, i64* %b.a
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %N.a
%t10 = call i64 @ax_chainv(i64 %t6, i64 %t7, i64 %t8, i64 %t9)
store i64 %t10, i64* %d.s11
%t12 = load i64, i64* %i.a
%t13 = add i64 %t12, 2
store i64 %t13, i64* %i.s14
store i64 1, i64* %$ld$1.s15
%t16 = load i64, i64* %i.s14
%t17 = load i64, i64* %N.a
%t18 = load i64, i64* %a.a
%t19 = load i64, i64* %b.a
%t20 = load i64, i64* %reps.a
%t21 = call i64 @ax_$loop$t_chain$1(i64 %t16, i64 %t17, i64 %t18, i64 %t19, i64 %t20)
store i64 %t21, i64* %res5
br label %end5
else5:
%t22 = load i64, i64* %i.a
store i64 %t22, i64* %res5
br label %end5
end5:
%t23 = load i64, i64* %res5
ret i64 %t23
}
define i64 @ax_$loop$t_dot$1(i64 %p0, double %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%s.a = alloca double
store double %p1, double* %s.a
%N.a = alloca i64
store i64 %p2, i64* %N.a
%a.a = alloca i64
store i64 %p3, i64* %a.a
%b.a = alloca i64
store i64 %p4, i64* %b.a
%reps.a = alloca i64
store i64 %p5, i64* %reps.a
%res5 = alloca i64
%s.s13 = alloca double
%i.s16 = alloca i64
%$ld$1.s17 = alloca i64
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %reps.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load double, double* %s.a
%t7 = load i64, i64* %a.a
%t8 = load i64, i64* %b.a
%t9 = load i64, i64* %N.a
%t10 = call i64 @ax_vdot(i64 %t7, i64 %t8, i64 %t9)
%t11 = call double @ax_unboxf(i64 %t10)
%t12 = fadd double %t6, %t11
store double %t12, double* %s.s13
%t14 = load i64, i64* %i.a
%t15 = add i64 %t14, 2
store i64 %t15, i64* %i.s16
store i64 1, i64* %$ld$1.s17
%t18 = load i64, i64* %i.s16
%t19 = load double, double* %s.s13
%t20 = load i64, i64* %N.a
%t21 = load i64, i64* %a.a
%t22 = load i64, i64* %b.a
%t23 = load i64, i64* %reps.a
%t24 = call i64 @ax_$loop$t_dot$1(i64 %t18, double %t19, i64 %t20, i64 %t21, i64 %t22, i64 %t23)
store i64 %t24, i64* %res5
br label %end5
else5:
%t25 = load i64, i64* %i.a
%t26 = load double, double* %s.a
%t27 = call i64 @ax_boxf(double %t26)
store i64 %t25, i64* getelementptr inbounds ([2 x i64], [2 x i64]* @lvr.ax_$loop$t_dot$1, i64 0, i64 0)
store i64 %t27, i64* getelementptr inbounds ([2 x i64], [2 x i64]* @lvr.ax_$loop$t_dot$1, i64 0, i64 1)
store i64 1, i64* %res5
br label %end5
end5:
%t28 = load i64, i64* %res5
ret i64 %t28
}
define i64 @ax_$loop$vdot$1(i64 %p0, i64 %p1, double %p2, i64 %p3, i64 %p4, i64 %p5) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%acc.a = alloca double
store double %p2, double* %acc.a
%N.a = alloca i64
store i64 %p3, i64* %N.a
%a.a = alloca i64
store i64 %p4, i64* %a.a
%b.a = alloca i64
store i64 %p5, i64* %b.a
%res5 = alloca i64
%i.s7 = alloca i64
%acc.s99 = alloca double
%$ld$1.s100 = alloca i64
%fls0.0 = alloca i64
%fls0.2 = alloca double
%fl20 = and i64 %p0, 1
%fl21 = icmp ne i64 %fl20, 0
%fli0 = ashr i64 %p0, 1
%fl22 = icmp ule i64 %fli0, 288230376151711744
%fl23 = and i64 %p1, 1
%fl24 = icmp ne i64 %fl23, 0
%fli1 = ashr i64 %p1, 1
%fl25 = icmp ule i64 %fli1, 288230376151711744
%fl26 = and i64 %p4, 7
%fl27 = icmp eq i64 %fl26, 0
%fl28 = icmp sge i64 %p4, 4096
%fl29 = and i64 %p5, 7
%fl30 = icmp eq i64 %fl29, 0
%fl31 = icmp sge i64 %p5, 4096
%fl32 = and i1 %fl21, %fl22
%fl33 = and i1 %fl32, %fl24
%fl34 = and i1 %fl33, %fl25
%fl35 = and i1 %fl34, %fl27
%fl36 = and i1 %fl35, %fl28
%fl37 = and i1 %fl36, %fl30
%fl38 = and i1 %fl37, %fl31
br i1 %fl38, label %flgt, label %flslow
flgt:
%fl39 = inttoptr i64 %p4 to i64*
%fl40 = load i64, i64* %fl39
%fl41 = sub i64 %fl40, 2
%fl42 = and i64 %fl41, -3
%fl43 = icmp ne i64 %fl42, 0
%fl44 = inttoptr i64 %p5 to i64*
%fl45 = load i64, i64* %fl44
%fl46 = sub i64 %fl45, 2
%fl47 = and i64 %fl46, -3
%fl48 = icmp ne i64 %fl47, 0
%fl49 = and i1 %fl43, %fl48
br i1 %fl49, label %flgo, label %flslow
flgo:
%flq4 = inttoptr i64 %p4 to i8*
%flq5 = inttoptr i64 %p5 to i8*
store i64 %fli0, i64* %fls0.0
store double %p2, double* %fls0.2
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.0
%fl2 = load double, double* %fls0.2
%fl5 = icmp slt i64 %fl1, %fli1
br i1 %fl5, label %flt4, label %fle4
flt4:
%fl6 = mul i64 %fl1, 4
%fl7 = getelementptr i8, i8* %flq4, i64 %fl6
%fl8 = bitcast i8* %fl7 to float*
%fl9 = load float, float* %fl8
%fl10 = fpext float %fl9 to double
%fl11 = mul i64 %fl1, 4
%fl12 = getelementptr i8, i8* %flq5, i64 %fl11
%fl13 = bitcast i8* %fl12 to float*
%fl14 = load float, float* %fl13
%fl15 = fpext float %fl14 to double
%fl16 = fmul double %fl10, %fl15
%fl17 = fadd double %fl2, %fl16
%fl18 = add i64 %fl1, 1
store i64 %fl18, i64* %fls0.0
store double %fl17, double* %fls0.2
br label %flh0
fle4:
%fl19 = call i64 @ax_boxf(double %fl2)
ret i64 %fl19
flslow:
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load double, double* %acc.a
%t9 = load i64, i64* %a.a
%t10 = load i64, i64* %i.s7
%t11 = ashr i64 %t10, 1
%t12 = add i64 9, -1
%t13 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t11, i64 %t12)
%t14 = extractvalue {i64, i1} %t13, 0
%t15 = extractvalue {i64, i1} %t13, 1
br i1 %t15, label %axtrap16, label %axok16
axtrap16:
%t17 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str60c, i64 0, i64 1) to i64
%t18 = call i64 @ax_cap_dead(i64 %t17)
unreachable
axok16:
%t19 = or i64 %t14, 1
%t21 = inttoptr i64 %t9 to i64*
%t22 = load i64, i64* %t21
%t23 = sub i64 %t22, 2
%t24 = and i64 %t23, -3
%t25 = icmp eq i64 %t24, 0
br i1 %t25, label %bwgt20, label %bwh20
bwgt20:
%t26 = icmp eq i64 %t22, 4
br i1 %t26, label %bwg20, label %bwgl20
bwgl20:
%t27 = call i64 @ax_buf_elem(i64 %t9, i64 %t19)
%t28 = icmp eq i64 %t27, 0
br i1 %t28, label %bwh20, label %bwg20
bwg20:
%t29 = phi i64 [ %t9, %bwgt20 ], [ %t27, %bwgl20 ]
%t30 = add i64 %t29, 24
%t31 = inttoptr i64 %t30 to i64*
%t32 = load i64, i64* %t31
%t33 = add i64 %t29, 32
%t34 = inttoptr i64 %t33 to i64*
%t35 = load i64, i64* %t34
%t36 = ashr i64 %t35, 1
%t37 = ashr i64 %t19, 1
%t38 = mul i64 %t36, 4
%t39 = icmp slt i64 %t37, 0
%t40 = icmp sge i64 %t37, %t38
%t41 = or i1 %t39, %t40
br i1 %t41, label %bwoob20, label %bwok20
bwoob20:
%t42 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str62c, i64 0, i64 1) to i64
%t43 = call i64 @ax_cap_dead(i64 %t42)
unreachable
bwok20:
br label %bwj20
bwh20:
br label %bwj20
bwj20:
%t44 = phi i64 [ %t32, %bwok20 ], [ %t9, %bwh20 ]
%t45 = ashr i64 %t19, 1
%t46 = inttoptr i64 %t44 to i8*
%t47 = getelementptr i8, i8* %t46, i64 %t45
%t48 = bitcast i8* %t47 to float*
%t49 = load float, float* %t48
%t50 = fpext float %t49 to double
%t51 = call i64 @ax_boxf(double %t50)
%t52 = call double @ax_unboxf(i64 %t51)
%t53 = load i64, i64* %b.a
%t54 = load i64, i64* %i.s7
%t55 = ashr i64 %t54, 1
%t56 = add i64 9, -1
%t57 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t55, i64 %t56)
%t58 = extractvalue {i64, i1} %t57, 0
%t59 = extractvalue {i64, i1} %t57, 1
br i1 %t59, label %axtrap60, label %axok60
axtrap60:
%t61 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str64c, i64 0, i64 1) to i64
%t62 = call i64 @ax_cap_dead(i64 %t61)
unreachable
axok60:
%t63 = or i64 %t58, 1
%t65 = inttoptr i64 %t53 to i64*
%t66 = load i64, i64* %t65
%t67 = sub i64 %t66, 2
%t68 = and i64 %t67, -3
%t69 = icmp eq i64 %t68, 0
br i1 %t69, label %bwgt64, label %bwh64
bwgt64:
%t70 = icmp eq i64 %t66, 4
br i1 %t70, label %bwg64, label %bwgl64
bwgl64:
%t71 = call i64 @ax_buf_elem(i64 %t53, i64 %t63)
%t72 = icmp eq i64 %t71, 0
br i1 %t72, label %bwh64, label %bwg64
bwg64:
%t73 = phi i64 [ %t53, %bwgt64 ], [ %t71, %bwgl64 ]
%t74 = add i64 %t73, 24
%t75 = inttoptr i64 %t74 to i64*
%t76 = load i64, i64* %t75
%t77 = add i64 %t73, 32
%t78 = inttoptr i64 %t77 to i64*
%t79 = load i64, i64* %t78
%t80 = ashr i64 %t79, 1
%t81 = ashr i64 %t63, 1
%t82 = mul i64 %t80, 4
%t83 = icmp slt i64 %t81, 0
%t84 = icmp sge i64 %t81, %t82
%t85 = or i1 %t83, %t84
br i1 %t85, label %bwoob64, label %bwok64
bwoob64:
%t86 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str66c, i64 0, i64 1) to i64
%t87 = call i64 @ax_cap_dead(i64 %t86)
unreachable
bwok64:
br label %bwj64
bwh64:
br label %bwj64
bwj64:
%t88 = phi i64 [ %t76, %bwok64 ], [ %t53, %bwh64 ]
%t89 = ashr i64 %t63, 1
%t90 = inttoptr i64 %t88 to i8*
%t91 = getelementptr i8, i8* %t90, i64 %t89
%t92 = bitcast i8* %t91 to float*
%t93 = load float, float* %t92
%t94 = fpext float %t93 to double
%t95 = call i64 @ax_boxf(double %t94)
%t96 = call double @ax_unboxf(i64 %t95)
%t97 = fmul double %t52, %t96
%t98 = fadd double %t8, %t97
store double %t98, double* %acc.s99
store i64 1, i64* %$ld$1.s100
%t101 = load i64, i64* %$i$1.a
%t102 = add i64 %t101, 2
%t103 = load i64, i64* %$b$1.a
%t104 = load double, double* %acc.s99
%t105 = load i64, i64* %N.a
%t106 = load i64, i64* %a.a
%t107 = load i64, i64* %b.a
%t108 = call i64 @ax_$loop$vdot$1(i64 %t102, i64 %t103, double %t104, i64 %t105, i64 %t106, i64 %t107)
store i64 %t108, i64* %res5
br label %end5
else5:
%t109 = load double, double* %acc.a
%t110 = call i64 @ax_boxf(double %t109)
store i64 %t110, i64* %res5
br label %end5
end5:
%t111 = load i64, i64* %res5
ret i64 %t111
}
define i64 @ax_$loop$vec_new$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%p.a = alloca i64
store i64 %p3, i64* %p.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s27 = alloca i64
%fls0.0 = alloca i64
%fll0 = alloca double
%t36 = load i1, i1* @.fvc72.k
br i1 %t36, label %fvh35, label %fvm35
fvm35:
%t37 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str74c, i64 0, i64 1) to i64
%t38 = call i64 @ax_fval(i64 %t37)
%t39 = call double @ax_unboxf(i64 %t38)
store double %t39, double* @.fvc72
store i1 true, i1* @.fvc72.k
br label %fve35
fve35:
br label %fvj35
fvh35:
%t40 = load double, double* @.fvc72
br label %fvj35
fvj35:
%t41 = phi double [ %t39, %fve35 ], [ %t40, %fvh35 ]
store double %t41, double* %fll0
%fl13 = and i64 %p0, 1
%fl14 = icmp ne i64 %fl13, 0
%fli0 = ashr i64 %p0, 1
%fl15 = icmp ule i64 %fli0, 288230376151711744
%fl16 = and i64 %p1, 1
%fl17 = icmp ne i64 %fl16, 0
%fli1 = ashr i64 %p1, 1
%fl18 = icmp ule i64 %fli1, 288230376151711744
%fl19 = and i64 %p3, 7
%fl20 = icmp eq i64 %fl19, 0
%fl21 = icmp sge i64 %p3, 4096
%fl22 = and i1 %fl14, %fl15
%fl23 = and i1 %fl22, %fl17
%fl24 = and i1 %fl23, %fl18
%fl25 = and i1 %fl24, %fl20
%fl26 = and i1 %fl25, %fl21
br i1 %fl26, label %flgo, label %flslow
flgo:
%flq3 = inttoptr i64 %p3 to i8*
store i64 %fli0, i64* %fls0.0
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.0
%fl4 = icmp slt i64 %fl1, %fli1
br i1 %fl4, label %flt3, label %fle3
flt3:
%fl5 = mul i64 %fl1, 4
%fl6 = load double, double* %fll0
%fl7 = fptrunc double %fl6 to float
%fl8 = getelementptr i8, i8* %flq3, i64 %fl5
%fl9 = bitcast i8* %fl8 to float*
store float %fl7, float* %fl9
%fl10 = add i64 %fl1, 1
store i64 %fl10, i64* %fls0.0
br label %flh0
fle3:
%fl11 = shl i64 0, 1
%fl12 = or i64 %fl11, 1
ret i64 %fl12
flslow:
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %p.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str68c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str70c, i64 0, i64 1) to i64
%t20 = call i64 @ax_fval(i64 %t19)
%t21 = call double @ax_unboxf(i64 %t20)
%t22 = fptrunc double %t21 to float
%t23 = ashr i64 %t18, 1
%t24 = inttoptr i64 %t8 to i8*
%t25 = getelementptr i8, i8* %t24, i64 %t23
%t26 = bitcast i8* %t25 to float*
store float %t22, float* %t26
store i64 %t8, i64* %$ld$1.s27
%t28 = load i64, i64* %$i$1.a
%t29 = add i64 %t28, 2
%t30 = load i64, i64* %$b$1.a
%t31 = load i64, i64* %n.a
%t32 = load i64, i64* %p.a
%t33 = call i64 @ax_$loop$vec_new$1(i64 %t29, i64 %t30, i64 %t31, i64 %t32)
store i64 %t33, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t34 = load i64, i64* %res5
ret i64 %t34
}
define i64 @ax_$loop$vec_tabulate$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) nounwind {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%f.a = alloca i64
store i64 %p2, i64* %f.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%p.a = alloca i64
store i64 %p4, i64* %p.a
%res5 = alloca i64
%i.s7 = alloca i64
%$ld$1.s40 = alloca i64
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %$i$1.a
store i64 %t6, i64* %i.s7
%t8 = load i64, i64* %p.a
%t9 = load i64, i64* %i.s7
%t10 = ashr i64 %t9, 1
%t11 = add i64 9, -1
%t12 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t10, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str76c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
%t18 = or i64 %t13, 1
%t19 = load i64, i64* %f.a
%t20 = call i64 @ax_closure_fn(i64 %t19)
%t21 = call i64 @ax_closure_chk(i64 %t19, i64 5)
%t22 = inttoptr i64 %t20 to i64 (i64, i64)*
%t23 = load i64, i64* %i.s7
%t24 = call i64 %t22(i64 %t19, i64 %t23)
%t26 = and i64 %t24, 1
%t27 = icmp eq i64 %t26, 0
%t28 = icmp sge i64 %t24, 4096
%t29 = and i1 %t27, %t28
br i1 %t29, label %castld25, label %castbad25
castld25:
%t30 = inttoptr i64 %t24 to i64*
%t31 = load i64, i64* %t30
%t32 = icmp eq i64 %t31, 6
br i1 %t32, label %castok25, label %castbad25
castbad25:
%t33 = call i64 @ax_cast_die(i64 %t24, i64 ptrtoint ([117 x i8]* @.str57 to i64), i64 235, i64 ptrtoint ([157 x i8]* @.str78 to i64), i64 315)
unreachable
castok25:
%t34 = call double @ax_unboxf(i64 %t24)
%t35 = fptrunc double %t34 to float
%t36 = ashr i64 %t18, 1
%t37 = inttoptr i64 %t8 to i8*
%t38 = getelementptr i8, i8* %t37, i64 %t36
%t39 = bitcast i8* %t38 to float*
store float %t35, float* %t39
store i64 %t8, i64* %$ld$1.s40
%t41 = load i64, i64* %$i$1.a
%t42 = add i64 %t41, 2
%t43 = load i64, i64* %$b$1.a
%t44 = load i64, i64* %f.a
%t45 = load i64, i64* %n.a
%t46 = load i64, i64* %p.a
%t47 = call i64 @ax_$loop$vec_tabulate$1(i64 %t42, i64 %t43, i64 %t44, i64 %t45, i64 %t46)
store i64 %t47, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t48 = load i64, i64* %res5
ret i64 %t48
}
define i64 @ax_addv(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%N.a = alloca i64
store i64 %p2, i64* %N.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = load i64, i64* %N.a
%t3 = call i64 @ax_arrf_add(i64 %t0, i64 %t1, i64 %t2)
ret i64 %t3
}
define i64 @ax_arrf_add(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%res4 = alloca i64
%d.s19 = alloca i64
%$lv$1.s26 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = select i1 %t1, i64 6, i64 2
%t3 = icmp eq i64 %t2, 6
br i1 %t3, label %then4, label %else4
then4:
store i64 9, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %n.a
%t6 = ashr i64 %t5, 1
%t7 = add i64 9, -1
%t8 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str79c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
%t14 = or i64 %t9, 1
store i64 %t14, i64* %res4
br label %end4
end4:
%t15 = load i64, i64* %res4
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
store i64 %t18, i64* %d.s19
%t20 = load i64, i64* %n.a
%t21 = load i64, i64* %a.a
%t22 = load i64, i64* %b.a
%t23 = load i64, i64* %d.s19
%t24 = load i64, i64* %n.a
%t25 = call i64 @ax_$loop$arrf_add$1(i64 1, i64 %t20, i64 %t21, i64 %t22, i64 %t23, i64 %t24)
store i64 %t25, i64* %$lv$1.s26
%t27 = load i64, i64* %d.s19
ret i64 %t27
}
define i64 @ax_arrf_div(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%res4 = alloca i64
%d.s19 = alloca i64
%$lv$1.s26 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = select i1 %t1, i64 6, i64 2
%t3 = icmp eq i64 %t2, 6
br i1 %t3, label %then4, label %else4
then4:
store i64 9, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %n.a
%t6 = ashr i64 %t5, 1
%t7 = add i64 9, -1
%t8 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str81c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
%t14 = or i64 %t9, 1
store i64 %t14, i64* %res4
br label %end4
end4:
%t15 = load i64, i64* %res4
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
store i64 %t18, i64* %d.s19
%t20 = load i64, i64* %n.a
%t21 = load i64, i64* %a.a
%t22 = load i64, i64* %b.a
%t23 = load i64, i64* %d.s19
%t24 = load i64, i64* %n.a
%t25 = call i64 @ax_$loop$arrf_div$1(i64 1, i64 %t20, i64 %t21, i64 %t22, i64 %t23, i64 %t24)
store i64 %t25, i64* %$lv$1.s26
%t27 = load i64, i64* %d.s19
ret i64 %t27
}
define i64 @ax_arrf_mul(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%res4 = alloca i64
%d.s19 = alloca i64
%$lv$1.s26 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = select i1 %t1, i64 6, i64 2
%t3 = icmp eq i64 %t2, 6
br i1 %t3, label %then4, label %else4
then4:
store i64 9, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %n.a
%t6 = ashr i64 %t5, 1
%t7 = add i64 9, -1
%t8 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str83c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
%t14 = or i64 %t9, 1
store i64 %t14, i64* %res4
br label %end4
end4:
%t15 = load i64, i64* %res4
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
store i64 %t18, i64* %d.s19
%t20 = load i64, i64* %n.a
%t21 = load i64, i64* %a.a
%t22 = load i64, i64* %b.a
%t23 = load i64, i64* %d.s19
%t24 = load i64, i64* %n.a
%t25 = call i64 @ax_$loop$arrf_mul$1(i64 1, i64 %t20, i64 %t21, i64 %t22, i64 %t23, i64 %t24)
store i64 %t25, i64* %$lv$1.s26
%t27 = load i64, i64* %d.s19
ret i64 %t27
}
define i64 @ax_arrf_oob(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%pos.a = alloca i64
store i64 %p2, i64* %pos.a
%w.s20 = alloca i64
%t0 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str85c, i64 0, i64 1) to i64
%t1 = load i64, i64* %i.a
%t2 = call i64 @ax_int_to_str(i64 %t1)
%t3 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str87c, i64 0, i64 1) to i64
%t4 = load i64, i64* %n.a
%t5 = call i64 @ax_int_to_str(i64 %t4)
%t6 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str89c, i64 0, i64 1) to i64
%t7 = load i64, i64* %pos.a
%t9 = and i64 %t7, 1
%t10 = icmp eq i64 %t9, 0
%t11 = icmp sge i64 %t7, 4096
%t12 = and i1 %t10, %t11
br i1 %t12, label %castld8, label %castbad8
castld8:
%t13 = inttoptr i64 %t7 to i64*
%t14 = load i64, i64* %t13
%t15 = icmp eq i64 %t14, 1
br i1 %t15, label %castok8, label %castbad8
castbad8:
%t16 = call i64 @ax_cast_die(i64 %t7, i64 ptrtoint ([114 x i8]* @.str91 to i64), i64 229, i64 ptrtoint ([127 x i8]* @.str92 to i64), i64 255)
unreachable
castok8:
%t17 = call i64 @ax_rt_concat8(i64 %t0, i64 %t2, i64 %t3, i64 %t5, i64 %t6, i64 %t7, i64 1, i64 1)
%t18 = call i64 @ax_display(i64 %t17)
%t19 = call i64 @ax_print(i64 %t18)
store i64 %t17, i64* %w.s20
%t21 = ashr i64 3, 1
%t22 = trunc i64 %t21 to i32
call void @exit(i32 %t22)
unreachable
sxd23:
ret i64 1
}
define i64 @ax_arrf_sub(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%res4 = alloca i64
%d.s19 = alloca i64
%$lv$1.s26 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = select i1 %t1, i64 6, i64 2
%t3 = icmp eq i64 %t2, 6
br i1 %t3, label %then4, label %else4
then4:
store i64 9, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %n.a
%t6 = ashr i64 %t5, 1
%t7 = add i64 9, -1
%t8 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str93c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
%t14 = or i64 %t9, 1
store i64 %t14, i64* %res4
br label %end4
end4:
%t15 = load i64, i64* %res4
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
store i64 %t18, i64* %d.s19
%t20 = load i64, i64* %n.a
%t21 = load i64, i64* %a.a
%t22 = load i64, i64* %b.a
%t23 = load i64, i64* %d.s19
%t24 = load i64, i64* %n.a
%t25 = call i64 @ax_$loop$arrf_sub$1(i64 1, i64 %t20, i64 %t21, i64 %t22, i64 %t23, i64 %t24)
store i64 %t25, i64* %$lv$1.s26
%t27 = load i64, i64* %d.s19
ret i64 %t27
}
define i64 @ax_chainv(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%c.a = alloca i64
store i64 %p2, i64* %c.a
%N.a = alloca i64
store i64 %p3, i64* %N.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = load i64, i64* %c.a
%t3 = load i64, i64* %N.a
%t4 = call i64 @ax_$fe$k0(i64 %t0, i64 %t1, i64 %t2, i64 %t3)
ret i64 %t4
}
define i64 @ax_gen(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%s.a = alloca i64
store i64 %p1, i64* %s.a
%t0 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str95c, i64 0, i64 1) to i64
%t1 = call i64 @ax_fval(i64 %t0)
%t2 = load i64, i64* %i.a
%t3 = ashr i64 %t2, 1
%t4 = add i64 15839, -1
%t5 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t3, i64 %t4)
%t6 = extractvalue {i64, i1} %t5, 0
%t7 = extractvalue {i64, i1} %t5, 1
br i1 %t7, label %axtrap8, label %axok8
axtrap8:
%t9 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str97c, i64 0, i64 1) to i64
%t10 = call i64 @ax_cap_dead(i64 %t9)
unreachable
axok8:
%t11 = or i64 %t6, 1
%t12 = load i64, i64* %s.a
%t13 = ashr i64 %t12, 1
%t14 = add i64 209459, -1
%t15 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t13, i64 %t14)
%t16 = extractvalue {i64, i1} %t15, 0
%t17 = extractvalue {i64, i1} %t15, 1
br i1 %t17, label %axtrap18, label %axok18
axtrap18:
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str99c, i64 0, i64 1) to i64
%t20 = call i64 @ax_cap_dead(i64 %t19)
unreachable
axok18:
%t21 = or i64 %t16, 1
%t22 = add i64 %t21, -1
%t23 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t11, i64 %t22)
%t24 = extractvalue {i64, i1} %t23, 0
%t25 = extractvalue {i64, i1} %t23, 1
br i1 %t25, label %axtrap26, label %axok26
axtrap26:
%t27 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str101c, i64 0, i64 1) to i64
%t28 = call i64 @ax_cap_dead(i64 %t27)
unreachable
axok26:
%t29 = ashr i64 %t24, 1
%t30 = ashr i64 131073, 1
%t31 = srem i64 %t29, %t30
%t32 = shl i64 %t31, 1
%t33 = or i64 %t32, 1
%t34 = call i64 @ax_itof(i64 %t33)
%t35 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str103c, i64 0, i64 1) to i64
%t36 = call i64 @ax_fval(i64 %t35)
%t37 = call i64 @ax_fdiv(i64 %t34, i64 %t36)
%t38 = call i64 @ax_fadd(i64 %t1, i64 %t37)
ret i64 %t38
}
define i64 @ax_main() nounwind {
entry:
%$stmt$3445.s5 = alloca i64
%$stmt$3485.s11 = alloca i64
%$stmt$3525.s17 = alloca i64
%$stmt$3565.s23 = alloca i64
%$stmt$3619.s29 = alloca i64
%t0 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$1 to i64), i64 1, i64 5)
%t1 = call i64 @ax_vec_tabulate(i64 2049, i64 %t0)
%t2 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$2 to i64), i64 1, i64 5)
%t3 = call i64 @ax_vec_tabulate(i64 2049, i64 %t2)
%t4 = call i64 @ax_vecs(i64 %t1, i64 %t3, i64 2001, i64 2049)
store i64 %t4, i64* %$stmt$3445.s5
%t6 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$3 to i64), i64 1, i64 5)
%t7 = call i64 @ax_vec_tabulate(i64 131073, i64 %t6)
%t8 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$4 to i64), i64 1, i64 5)
%t9 = call i64 @ax_vec_tabulate(i64 131073, i64 %t8)
%t10 = call i64 @ax_vecs(i64 %t7, i64 %t9, i64 33, i64 131073)
store i64 %t10, i64* %$stmt$3485.s11
%t12 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$5 to i64), i64 1, i64 5)
%t13 = call i64 @ax_vec_tabulate(i64 8388609, i64 %t12)
%t14 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$6 to i64), i64 1, i64 5)
%t15 = call i64 @ax_vec_tabulate(i64 8388609, i64 %t14)
%t16 = call i64 @ax_vecs(i64 %t13, i64 %t15, i64 3, i64 8388609)
store i64 %t16, i64* %$stmt$3525.s17
%t18 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64, i64)* @ax_lam$7 to i64), i64 1, i64 7)
%t19 = call i64 @ax_mat_tabulate(i64 33, i64 33, i64 %t18)
%t20 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64, i64)* @ax_lam$8 to i64), i64 1, i64 7)
%t21 = call i64 @ax_mat_tabulate(i64 33, i64 33, i64 %t20)
%t22 = call i64 @ax_mats(i64 %t19, i64 %t21, i64 33)
store i64 %t22, i64* %$stmt$3565.s23
%t24 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64, i64)* @ax_lam$9 to i64), i64 1, i64 7)
%t25 = call i64 @ax_mat_tabulate(i64 129, i64 129, i64 %t24)
%t26 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64, i64)* @ax_lam$10 to i64), i64 1, i64 7)
%t27 = call i64 @ax_mat_tabulate(i64 129, i64 129, i64 %t26)
%t28 = call i64 @ax_mats(i64 %t25, i64 %t27, i64 129)
store i64 %t28, i64* %$stmt$3619.s29
%t30 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64, i64)* @ax_lam$11 to i64), i64 1, i64 7)
%t31 = call i64 @ax_mat_tabulate(i64 501, i64 501, i64 %t30)
%t32 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64, i64)* @ax_lam$12 to i64), i64 1, i64 7)
%t33 = call i64 @ax_mat_tabulate(i64 501, i64 501, i64 %t32)
%t34 = call i64 @ax_mats(i64 %t31, i64 %t33, i64 501)
ret i64 %t34
}
define i64 @ax_mat_new(i64 %p0, i64 %p1) nounwind {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %m.a
%t1 = load i64, i64* %n.a
%t2 = ashr i64 %t0, 1
%t3 = add i64 %t1, -1
%t4 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t2, i64 %t3)
%t5 = extractvalue {i64, i1} %t4, 0
%t6 = extractvalue {i64, i1} %t4, 1
br i1 %t6, label %axtrap7, label %axok7
axtrap7:
%t8 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str167c, i64 0, i64 1) to i64
%t9 = call i64 @ax_cap_dead(i64 %t8)
unreachable
axok7:
%t10 = or i64 %t5, 1
%t11 = call i64 @ax_vec_new(i64 %t10)
ret i64 %t11
}
define i64 @ax_mat_tabulate(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%f.a = alloca i64
store i64 %p2, i64* %f.a
%res14 = alloca i64
%p.s39 = alloca i64
%$lv$1.s56 = alloca i64
%t0 = load i64, i64* %m.a
%t1 = load i64, i64* %n.a
%t2 = ashr i64 %t0, 1
%t3 = add i64 %t1, -1
%t4 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t2, i64 %t3)
%t5 = extractvalue {i64, i1} %t4, 0
%t6 = extractvalue {i64, i1} %t4, 1
br i1 %t6, label %axtrap7, label %axok7
axtrap7:
%t8 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str169c, i64 0, i64 1) to i64
%t9 = call i64 @ax_cap_dead(i64 %t8)
unreachable
axok7:
%t10 = or i64 %t5, 1
%t11 = icmp slt i64 %t10, 3
%t12 = select i1 %t11, i64 6, i64 2
%t13 = icmp eq i64 %t12, 6
br i1 %t13, label %then14, label %else14
then14:
store i64 9, i64* %res14
br label %end14
else14:
%t15 = load i64, i64* %m.a
%t16 = load i64, i64* %n.a
%t17 = ashr i64 %t15, 1
%t18 = add i64 %t16, -1
%t19 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t17, i64 %t18)
%t20 = extractvalue {i64, i1} %t19, 0
%t21 = extractvalue {i64, i1} %t19, 1
br i1 %t21, label %axtrap22, label %axok22
axtrap22:
%t23 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str171c, i64 0, i64 1) to i64
%t24 = call i64 @ax_cap_dead(i64 %t23)
unreachable
axok22:
%t25 = or i64 %t20, 1
%t26 = ashr i64 %t25, 1
%t27 = add i64 9, -1
%t28 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t26, i64 %t27)
%t29 = extractvalue {i64, i1} %t28, 0
%t30 = extractvalue {i64, i1} %t28, 1
br i1 %t30, label %axtrap31, label %axok31
axtrap31:
%t32 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str173c, i64 0, i64 1) to i64
%t33 = call i64 @ax_cap_dead(i64 %t32)
unreachable
axok31:
%t34 = or i64 %t29, 1
store i64 %t34, i64* %res14
br label %end14
end14:
%t35 = load i64, i64* %res14
%t36 = ashr i64 %t35, 1
%t37 = call i8* @malloc(i64 %t36)
%t38 = ptrtoint i8* %t37 to i64
store i64 %t38, i64* %p.s39
%t40 = load i64, i64* %m.a
%t41 = load i64, i64* %n.a
%t42 = ashr i64 %t40, 1
%t43 = add i64 %t41, -1
%t44 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t42, i64 %t43)
%t45 = extractvalue {i64, i1} %t44, 0
%t46 = extractvalue {i64, i1} %t44, 1
br i1 %t46, label %axtrap47, label %axok47
axtrap47:
%t48 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str175c, i64 0, i64 1) to i64
%t49 = call i64 @ax_cap_dead(i64 %t48)
unreachable
axok47:
%t50 = or i64 %t45, 1
%t51 = load i64, i64* %f.a
%t52 = load i64, i64* %m.a
%t53 = load i64, i64* %n.a
%t54 = load i64, i64* %p.s39
%t55 = call i64 @ax_$loop$mat_tabulate$1(i64 1, i64 %t50, i64 %t51, i64 %t52, i64 %t53, i64 %t54)
store i64 %t55, i64* %$lv$1.s56
%t57 = load i64, i64* %p.s39
ret i64 %t57
}
define i64 @ax_matmul(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%M.a = alloca i64
store i64 %p2, i64* %M.a
%K.a = alloca i64
store i64 %p3, i64* %K.a
%N.a = alloca i64
store i64 %p4, i64* %N.a
%c.s3 = alloca i64
%u.s11 = alloca i64
%t0 = load i64, i64* %M.a
%t1 = load i64, i64* %N.a
%t2 = call i64 @ax_mat_new(i64 %t0, i64 %t1)
store i64 %t2, i64* %c.s3
%t4 = load i64, i64* %a.a
%t5 = load i64, i64* %b.a
%t6 = load i64, i64* %c.s3
%t7 = load i64, i64* %M.a
%t8 = load i64, i64* %K.a
%t9 = load i64, i64* %N.a
%t10 = call i64 @ax_mm_fill(i64 %t4, i64 %t5, i64 %t6, i64 1, i64 1, i64 %t7, i64 %t8, i64 %t9)
store i64 %t10, i64* %u.s11
%t12 = load i64, i64* %c.s3
ret i64 %t12
}
define i64 @ax_mats(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%N.a = alloca i64
store i64 %p2, i64* %N.a
%n.s1 = alloca i64
%x.s15 = alloca i64
%t0 = load i64, i64* %N.a
store i64 %t0, i64* %n.s1
%t2 = load i64, i64* %a.a
%t3 = load i64, i64* %b.a
%t4 = load i64, i64* %N.a
%t5 = call i64 @ax_t_mat(i64 %t2, i64 %t3, i64 %t4)
%t6 = load i64, i64* %a.a
%t7 = load i64, i64* %b.a
%t8 = load i64, i64* %N.a
%t9 = call i64 @ax_t_mat(i64 %t6, i64 %t7, i64 %t8)
%t10 = load i64, i64* %a.a
%t11 = load i64, i64* %b.a
%t12 = load i64, i64* %N.a
%t13 = call i64 @ax_t_mat(i64 %t10, i64 %t11, i64 %t12)
%t14 = call i64 @ax_min3(i64 %t5, i64 %t9, i64 %t13)
store i64 %t14, i64* %x.s15
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str177c, i64 0, i64 1) to i64
%t17 = load i64, i64* %n.s1
%t18 = call i64 @ax_to_str(i64 %t17)
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str179c, i64 0, i64 1) to i64
%t20 = call i64 @ax_rt_concat3(i64 %t16, i64 %t18, i64 %t19)
%t21 = load i64, i64* %x.s15
%t22 = load i64, i64* %n.s1
%t23 = load i64, i64* %n.s1
%t24 = ashr i64 %t22, 1
%t25 = add i64 %t23, -1
%t26 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t24, i64 %t25)
%t27 = extractvalue {i64, i1} %t26, 0
%t28 = extractvalue {i64, i1} %t26, 1
br i1 %t28, label %axtrap29, label %axok29
axtrap29:
%t30 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str181c, i64 0, i64 1) to i64
%t31 = call i64 @ax_cap_dead(i64 %t30)
unreachable
axok29:
%t32 = or i64 %t27, 1
%t33 = load i64, i64* %n.s1
%t34 = ashr i64 %t32, 1
%t35 = add i64 %t33, -1
%t36 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t34, i64 %t35)
%t37 = extractvalue {i64, i1} %t36, 0
%t38 = extractvalue {i64, i1} %t36, 1
br i1 %t38, label %axtrap39, label %axok39
axtrap39:
%t40 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str183c, i64 0, i64 1) to i64
%t41 = call i64 @ax_cap_dead(i64 %t40)
unreachable
axok39:
%t42 = or i64 %t37, 1
%t43 = call i64 @ax_show(i64 %t20, i64 %t21, i64 %t42)
ret i64 %t43
}
define i64 @ax_min3(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%c.a = alloca i64
store i64 %p2, i64* %c.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = load i64, i64* %c.a
%t3 = call i64 @ax_min(i64 %t1, i64 %t2)
%t4 = call i64 @ax_min(i64 %t0, i64 %t3)
%t6 = and i64 %t4, 1
%t7 = icmp ne i64 %t6, 0
br i1 %t7, label %castok5, label %castbad5
castbad5:
%t8 = call i64 @ax_cast_dieh(i64 %t4, i64 ptrtoint ([118 x i8]* @.str185 to i64), i64 237, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([151 x i8]* @.str186 to i64), i64 303)
unreachable
castok5:
ret i64 %t4
}
define i64 @ax_mm_cell(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7, i64 %p8) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%j.a = alloca i64
store i64 %p3, i64* %j.a
%k.a = alloca i64
store i64 %p4, i64* %k.a
%acc.a = alloca i64
store i64 %p5, i64* %acc.a
%M.a = alloca i64
store i64 %p6, i64* %M.a
%K.a = alloca i64
store i64 %p7, i64* %K.a
%N.a = alloca i64
store i64 %p8, i64* %N.a
%res5 = alloca i64
%fls0.4 = alloca i64
%fls0.5 = alloca double
%fl30 = and i64 %p0, 7
%fl31 = icmp eq i64 %fl30, 0
%fl32 = icmp sge i64 %p0, 4096
%fl33 = and i64 %p1, 7
%fl34 = icmp eq i64 %fl33, 0
%fl35 = icmp sge i64 %p1, 4096
%fl36 = and i64 %p2, 1
%fl37 = icmp ne i64 %fl36, 0
%fli2 = ashr i64 %p2, 1
%fl38 = icmp ule i64 %fli2, 268435456
%fl39 = and i64 %p3, 1
%fl40 = icmp ne i64 %fl39, 0
%fli3 = ashr i64 %p3, 1
%fl41 = icmp ule i64 %fli3, 268435456
%fl42 = and i64 %p4, 1
%fl43 = icmp ne i64 %fl42, 0
%fli4 = ashr i64 %p4, 1
%fl44 = icmp ule i64 %fli4, 268435456
%fl45 = and i64 %p5, 7
%fl46 = icmp eq i64 %fl45, 0
%fl47 = icmp sge i64 %p5, 4096
%fl48 = and i64 %p6, 1
%fl49 = icmp ne i64 %fl48, 0
%fli6 = ashr i64 %p6, 1
%fl50 = icmp ule i64 %fli6, 268435456
%fl51 = and i64 %p7, 1
%fl52 = icmp ne i64 %fl51, 0
%fli7 = ashr i64 %p7, 1
%fl53 = icmp ule i64 %fli7, 268435456
%fl54 = and i64 %p8, 1
%fl55 = icmp ne i64 %fl54, 0
%fli8 = ashr i64 %p8, 1
%fl56 = icmp ule i64 %fli8, 268435456
%fl57 = and i1 %fl31, %fl32
%fl58 = and i1 %fl57, %fl34
%fl59 = and i1 %fl58, %fl35
%fl60 = and i1 %fl59, %fl37
%fl61 = and i1 %fl60, %fl38
%fl62 = and i1 %fl61, %fl40
%fl63 = and i1 %fl62, %fl41
%fl64 = and i1 %fl63, %fl43
%fl65 = and i1 %fl64, %fl44
%fl66 = and i1 %fl65, %fl46
%fl67 = and i1 %fl66, %fl47
%fl68 = and i1 %fl67, %fl49
%fl69 = and i1 %fl68, %fl50
%fl70 = and i1 %fl69, %fl52
%fl71 = and i1 %fl70, %fl53
%fl72 = and i1 %fl71, %fl55
%fl73 = and i1 %fl72, %fl56
br i1 %fl73, label %flgt, label %flslow
flgt:
%fl74 = inttoptr i64 %p0 to i64*
%fl75 = load i64, i64* %fl74
%fl76 = sub i64 %fl75, 2
%fl77 = and i64 %fl76, -3
%fl78 = icmp ne i64 %fl77, 0
%fl79 = inttoptr i64 %p1 to i64*
%fl80 = load i64, i64* %fl79
%fl81 = sub i64 %fl80, 2
%fl82 = and i64 %fl81, -3
%fl83 = icmp ne i64 %fl82, 0
%fl84 = inttoptr i64 %p5 to i64*
%fl85 = load i64, i64* %fl84
%fl86 = icmp eq i64 %fl85, 6
%fl87 = and i1 %fl78, %fl83
%fl88 = and i1 %fl87, %fl86
br i1 %fl88, label %flgo, label %flslow
flgo:
%flq0 = inttoptr i64 %p0 to i8*
%flq1 = inttoptr i64 %p1 to i8*
%fl89 = add i64 %p5, 8
%fl90 = inttoptr i64 %fl89 to double*
%fld5 = load double, double* %fl90
store i64 %fli4, i64* %fls0.4
store double %fld5, double* %fls0.5
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.4
%fl2 = load double, double* %fls0.5
%fl5 = icmp slt i64 %fl1, %fli7
br i1 %fl5, label %flt4, label %fle4
flt4:
%fl6 = add i64 %fl1, 1
%fl7 = mul i64 %fli2, %fli7
%fl8 = add i64 %fl7, %fl1
%fl9 = mul i64 %fli6, %fli7
%fl10 = icmp ult i64 %fl8, %fl9
br i1 %fl10, label %flok11, label %flbail
flok11:
%fl12 = mul i64 %fl8, 4
%fl13 = getelementptr i8, i8* %flq0, i64 %fl12
%fl14 = bitcast i8* %fl13 to float*
%fl15 = load float, float* %fl14
%fl16 = fpext float %fl15 to double
%fl17 = mul i64 %fl1, %fli8
%fl18 = add i64 %fl17, %fli3
%fl19 = mul i64 %fli7, %fli8
%fl20 = icmp ult i64 %fl18, %fl19
br i1 %fl20, label %flok21, label %flbail
flok21:
%fl22 = mul i64 %fl18, 4
%fl23 = getelementptr i8, i8* %flq1, i64 %fl22
%fl24 = bitcast i8* %fl23 to float*
%fl25 = load float, float* %fl24
%fl26 = fpext float %fl25 to double
%fl27 = fmul double %fl16, %fl26
%fl28 = fadd double %fl2, %fl27
store i64 %fl6, i64* %fls0.4
store double %fl28, double* %fls0.5
br label %flh0
fle4:
%fl29 = call i64 @ax_boxf(double %fl2)
ret i64 %fl29
flbail:
%fl91 = load i64, i64* %fls0.4
%fl92 = shl i64 %fl91, 1
%fl93 = or i64 %fl92, 1
store i64 %fl93, i64* %k.a
%fl94 = load double, double* %fls0.5
%fl95 = call i64 @ax_boxf(double %fl94)
store i64 %fl95, i64* %acc.a
br label %flslow
flslow:
%t0 = load i64, i64* %k.a
%t1 = load i64, i64* %K.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %a.a
%t7 = load i64, i64* %b.a
%t8 = load i64, i64* %i.a
%t9 = load i64, i64* %j.a
%t10 = load i64, i64* %k.a
%t11 = add i64 %t10, 2
%t12 = load i64, i64* %acc.a
%t13 = load i64, i64* %a.a
%t14 = load i64, i64* %i.a
%t15 = load i64, i64* %K.a
%t16 = ashr i64 %t14, 1
%t17 = add i64 %t15, -1
%t18 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t16, i64 %t17)
%t19 = extractvalue {i64, i1} %t18, 0
%t20 = extractvalue {i64, i1} %t18, 1
br i1 %t20, label %axtrap21, label %axok21
axtrap21:
%t22 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str187c, i64 0, i64 1) to i64
%t23 = call i64 @ax_cap_dead(i64 %t22)
unreachable
axok21:
%t24 = or i64 %t19, 1
%t25 = load i64, i64* %k.a
%t26 = add i64 %t25, -1
%t27 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t24, i64 %t26)
%t28 = extractvalue {i64, i1} %t27, 0
%t29 = extractvalue {i64, i1} %t27, 1
br i1 %t29, label %axtrap30, label %axok30
axtrap30:
%t31 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str189c, i64 0, i64 1) to i64
%t32 = call i64 @ax_cap_dead(i64 %t31)
unreachable
axok30:
%t33 = load i64, i64* %M.a
%t34 = load i64, i64* %K.a
%t35 = ashr i64 %t33, 1
%t36 = add i64 %t34, -1
%t37 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t35, i64 %t36)
%t38 = extractvalue {i64, i1} %t37, 0
%t39 = extractvalue {i64, i1} %t37, 1
br i1 %t39, label %axtrap40, label %axok40
axtrap40:
%t41 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str191c, i64 0, i64 1) to i64
%t42 = call i64 @ax_cap_dead(i64 %t41)
unreachable
axok40:
%t43 = or i64 %t38, 1
%t44 = ashr i64 %t28, 1
%t45 = ashr i64 %t43, 1
%t46 = icmp slt i64 %t44, 0
%t47 = icmp sge i64 %t44, %t45
%t48 = or i1 %t46, %t47
br i1 %t48, label %oobdie49, label %oobok49
oobdie49:
%t50 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str193c, i64 0, i64 1) to i64
%t51 = call i64 @ax_arrf_oob(i64 %t28, i64 %t43, i64 %t50)
unreachable
oobok49:
%t52 = mul i64 %t44, 4
%t53 = shl i64 %t52, 1
%t54 = or i64 %t53, 1
%t56 = inttoptr i64 %t13 to i64*
%t57 = load i64, i64* %t56
%t58 = sub i64 %t57, 2
%t59 = and i64 %t58, -3
%t60 = icmp eq i64 %t59, 0
br i1 %t60, label %bwgt55, label %bwh55
bwgt55:
%t61 = icmp eq i64 %t57, 4
br i1 %t61, label %bwg55, label %bwgl55
bwgl55:
%t62 = call i64 @ax_buf_elem(i64 %t13, i64 %t54)
%t63 = icmp eq i64 %t62, 0
br i1 %t63, label %bwh55, label %bwg55
bwg55:
%t64 = phi i64 [ %t13, %bwgt55 ], [ %t62, %bwgl55 ]
%t65 = add i64 %t64, 24
%t66 = inttoptr i64 %t65 to i64*
%t67 = load i64, i64* %t66
%t68 = add i64 %t64, 32
%t69 = inttoptr i64 %t68 to i64*
%t70 = load i64, i64* %t69
%t71 = ashr i64 %t70, 1
%t72 = ashr i64 %t54, 1
%t73 = mul i64 %t71, 4
%t74 = icmp slt i64 %t72, 0
%t75 = icmp sge i64 %t72, %t73
%t76 = or i1 %t74, %t75
br i1 %t76, label %bwoob55, label %bwok55
bwoob55:
%t77 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str195c, i64 0, i64 1) to i64
%t78 = call i64 @ax_cap_dead(i64 %t77)
unreachable
bwok55:
br label %bwj55
bwh55:
br label %bwj55
bwj55:
%t79 = phi i64 [ %t67, %bwok55 ], [ %t13, %bwh55 ]
%t80 = inttoptr i64 %t79 to i8*
%t81 = getelementptr i8, i8* %t80, i64 %t52
%t82 = bitcast i8* %t81 to float*
%t83 = load float, float* %t82
%t84 = fpext float %t83 to double
%t85 = call i64 @ax_boxf(double %t84)
%t87 = and i64 %t85, 1
%t88 = icmp eq i64 %t87, 0
%t89 = icmp sge i64 %t85, 4096
%t90 = and i1 %t88, %t89
br i1 %t90, label %castld86, label %castbad86
castld86:
%t91 = inttoptr i64 %t85 to i64*
%t92 = load i64, i64* %t91
%t93 = icmp eq i64 %t92, 6
br i1 %t93, label %castok86, label %castbad86
castbad86:
%t94 = call i64 @ax_cast_die(i64 %t85, i64 ptrtoint ([112 x i8]* @.str197 to i64), i64 225, i64 ptrtoint ([227 x i8]* @.str198 to i64), i64 455)
unreachable
castok86:
%t95 = load i64, i64* %b.a
%t96 = load i64, i64* %k.a
%t97 = load i64, i64* %N.a
%t98 = ashr i64 %t96, 1
%t99 = add i64 %t97, -1
%t100 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t98, i64 %t99)
%t101 = extractvalue {i64, i1} %t100, 0
%t102 = extractvalue {i64, i1} %t100, 1
br i1 %t102, label %axtrap103, label %axok103
axtrap103:
%t104 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str199c, i64 0, i64 1) to i64
%t105 = call i64 @ax_cap_dead(i64 %t104)
unreachable
axok103:
%t106 = or i64 %t101, 1
%t107 = load i64, i64* %j.a
%t108 = add i64 %t107, -1
%t109 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t106, i64 %t108)
%t110 = extractvalue {i64, i1} %t109, 0
%t111 = extractvalue {i64, i1} %t109, 1
br i1 %t111, label %axtrap112, label %axok112
axtrap112:
%t113 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str201c, i64 0, i64 1) to i64
%t114 = call i64 @ax_cap_dead(i64 %t113)
unreachable
axok112:
%t115 = load i64, i64* %K.a
%t116 = load i64, i64* %N.a
%t117 = ashr i64 %t115, 1
%t118 = add i64 %t116, -1
%t119 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t117, i64 %t118)
%t120 = extractvalue {i64, i1} %t119, 0
%t121 = extractvalue {i64, i1} %t119, 1
br i1 %t121, label %axtrap122, label %axok122
axtrap122:
%t123 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str203c, i64 0, i64 1) to i64
%t124 = call i64 @ax_cap_dead(i64 %t123)
unreachable
axok122:
%t125 = or i64 %t120, 1
%t126 = ashr i64 %t110, 1
%t127 = ashr i64 %t125, 1
%t128 = icmp slt i64 %t126, 0
%t129 = icmp sge i64 %t126, %t127
%t130 = or i1 %t128, %t129
br i1 %t130, label %oobdie131, label %oobok131
oobdie131:
%t132 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str205c, i64 0, i64 1) to i64
%t133 = call i64 @ax_arrf_oob(i64 %t110, i64 %t125, i64 %t132)
unreachable
oobok131:
%t134 = mul i64 %t126, 4
%t135 = shl i64 %t134, 1
%t136 = or i64 %t135, 1
%t138 = inttoptr i64 %t95 to i64*
%t139 = load i64, i64* %t138
%t140 = sub i64 %t139, 2
%t141 = and i64 %t140, -3
%t142 = icmp eq i64 %t141, 0
br i1 %t142, label %bwgt137, label %bwh137
bwgt137:
%t143 = icmp eq i64 %t139, 4
br i1 %t143, label %bwg137, label %bwgl137
bwgl137:
%t144 = call i64 @ax_buf_elem(i64 %t95, i64 %t136)
%t145 = icmp eq i64 %t144, 0
br i1 %t145, label %bwh137, label %bwg137
bwg137:
%t146 = phi i64 [ %t95, %bwgt137 ], [ %t144, %bwgl137 ]
%t147 = add i64 %t146, 24
%t148 = inttoptr i64 %t147 to i64*
%t149 = load i64, i64* %t148
%t150 = add i64 %t146, 32
%t151 = inttoptr i64 %t150 to i64*
%t152 = load i64, i64* %t151
%t153 = ashr i64 %t152, 1
%t154 = ashr i64 %t136, 1
%t155 = mul i64 %t153, 4
%t156 = icmp slt i64 %t154, 0
%t157 = icmp sge i64 %t154, %t155
%t158 = or i1 %t156, %t157
br i1 %t158, label %bwoob137, label %bwok137
bwoob137:
%t159 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str207c, i64 0, i64 1) to i64
%t160 = call i64 @ax_cap_dead(i64 %t159)
unreachable
bwok137:
br label %bwj137
bwh137:
br label %bwj137
bwj137:
%t161 = phi i64 [ %t149, %bwok137 ], [ %t95, %bwh137 ]
%t162 = inttoptr i64 %t161 to i8*
%t163 = getelementptr i8, i8* %t162, i64 %t134
%t164 = bitcast i8* %t163 to float*
%t165 = load float, float* %t164
%t166 = fpext float %t165 to double
%t167 = call i64 @ax_boxf(double %t166)
%t169 = and i64 %t167, 1
%t170 = icmp eq i64 %t169, 0
%t171 = icmp sge i64 %t167, 4096
%t172 = and i1 %t170, %t171
br i1 %t172, label %castld168, label %castbad168
castld168:
%t173 = inttoptr i64 %t167 to i64*
%t174 = load i64, i64* %t173
%t175 = icmp eq i64 %t174, 6
br i1 %t175, label %castok168, label %castbad168
castbad168:
%t176 = call i64 @ax_cast_die(i64 %t167, i64 ptrtoint ([112 x i8]* @.str209 to i64), i64 225, i64 ptrtoint ([241 x i8]* @.str210 to i64), i64 483)
unreachable
castok168:
%t177 = call i64 @ax_fmul(i64 %t85, i64 %t167)
%t178 = call i64 @ax_fadd(i64 %t12, i64 %t177)
%t179 = load i64, i64* %M.a
%t180 = load i64, i64* %K.a
%t181 = load i64, i64* %N.a
%t182 = call i64 @ax_mm_cell(i64 %t6, i64 %t7, i64 %t8, i64 %t9, i64 %t11, i64 %t178, i64 %t179, i64 %t180, i64 %t181)
store i64 %t182, i64* %res5
br label %end5
else5:
%t183 = load i64, i64* %acc.a
store i64 %t183, i64* %res5
br label %end5
end5:
%t184 = load i64, i64* %res5
ret i64 %t184
}
define i64 @ax_mm_fill(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%c.a = alloca i64
store i64 %p2, i64* %c.a
%i.a = alloca i64
store i64 %p3, i64* %i.a
%j.a = alloca i64
store i64 %p4, i64* %j.a
%M.a = alloca i64
store i64 %p5, i64* %M.a
%K.a = alloca i64
store i64 %p6, i64* %K.a
%N.a = alloca i64
store i64 %p7, i64* %N.a
%res5 = alloca i64
%res11 = alloca i64
%s.s61 = alloca i64
%fls0.3 = alloca i64
%fls0.4 = alloca i64
%fls12.4 = alloca i64
%fls12.5 = alloca double
%flr15 = alloca double
%fll0 = alloca double
%t84 = load i1, i1* @.fvc221.k
br i1 %t84, label %fvh83, label %fvm83
fvm83:
%t85 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str223c, i64 0, i64 1) to i64
%t86 = call i64 @ax_fval(i64 %t85)
%t87 = call double @ax_unboxf(i64 %t86)
store double %t87, double* @.fvc221
store i1 true, i1* @.fvc221.k
br label %fve83
fve83:
br label %fvj83
fvh83:
%t88 = load double, double* @.fvc221
br label %fvj83
fvj83:
%t89 = phi double [ %t87, %fve83 ], [ %t88, %fvh83 ]
store double %t89, double* %fll0
%fl45 = and i64 %p0, 7
%fl46 = icmp eq i64 %fl45, 0
%fl47 = icmp sge i64 %p0, 4096
%fl48 = and i64 %p1, 7
%fl49 = icmp eq i64 %fl48, 0
%fl50 = icmp sge i64 %p1, 4096
%fl51 = and i64 %p2, 7
%fl52 = icmp eq i64 %fl51, 0
%fl53 = icmp sge i64 %p2, 4096
%fl54 = and i64 %p3, 1
%fl55 = icmp ne i64 %fl54, 0
%fli3 = ashr i64 %p3, 1
%fl56 = icmp ule i64 %fli3, 268435456
%fl57 = and i64 %p4, 1
%fl58 = icmp ne i64 %fl57, 0
%fli4 = ashr i64 %p4, 1
%fl59 = icmp ule i64 %fli4, 268435456
%fl60 = and i64 %p5, 1
%fl61 = icmp ne i64 %fl60, 0
%fli5 = ashr i64 %p5, 1
%fl62 = icmp ule i64 %fli5, 268435456
%fl63 = and i64 %p6, 1
%fl64 = icmp ne i64 %fl63, 0
%fli6 = ashr i64 %p6, 1
%fl65 = icmp ule i64 %fli6, 268435456
%fl66 = and i64 %p7, 1
%fl67 = icmp ne i64 %fl66, 0
%fli7 = ashr i64 %p7, 1
%fl68 = icmp ule i64 %fli7, 268435456
%fl69 = icmp ne i64 %p2, %p0
%fl70 = icmp ne i64 %p2, %p1
%fl71 = and i1 %fl46, %fl47
%fl72 = and i1 %fl71, %fl49
%fl73 = and i1 %fl72, %fl50
%fl74 = and i1 %fl73, %fl52
%fl75 = and i1 %fl74, %fl53
%fl76 = and i1 %fl75, %fl55
%fl77 = and i1 %fl76, %fl56
%fl78 = and i1 %fl77, %fl58
%fl79 = and i1 %fl78, %fl59
%fl80 = and i1 %fl79, %fl61
%fl81 = and i1 %fl80, %fl62
%fl82 = and i1 %fl81, %fl64
%fl83 = and i1 %fl82, %fl65
%fl84 = and i1 %fl83, %fl67
%fl85 = and i1 %fl84, %fl68
%fl86 = and i1 %fl85, %fl69
%fl87 = and i1 %fl86, %fl70
br i1 %fl87, label %flgt, label %flslow
flgt:
%fl88 = inttoptr i64 %p0 to i64*
%fl89 = load i64, i64* %fl88
%fl90 = sub i64 %fl89, 2
%fl91 = and i64 %fl90, -3
%fl92 = icmp ne i64 %fl91, 0
%fl93 = inttoptr i64 %p1 to i64*
%fl94 = load i64, i64* %fl93
%fl95 = sub i64 %fl94, 2
%fl96 = and i64 %fl95, -3
%fl97 = icmp ne i64 %fl96, 0
%fl98 = and i1 %fl92, %fl97
br i1 %fl98, label %flgo, label %flslow
flgo:
%flq0 = inttoptr i64 %p0 to i8*
%flq1 = inttoptr i64 %p1 to i8*
%flq2 = inttoptr i64 %p2 to i8*
store i64 %fli3, i64* %fls0.3
store i64 %fli4, i64* %fls0.4
br label %flh0
flh0:
%fl1 = load i64, i64* %fls0.3
%fl2 = load i64, i64* %fls0.4
%fl5 = icmp slt i64 %fl1, %fli5
br i1 %fl5, label %flt4, label %fle4
flt4:
%fl7 = icmp slt i64 %fl2, %fli7
br i1 %fl7, label %flt6, label %fle6
flt6:
%fl8 = mul i64 %fl1, %fli7
%fl9 = add i64 %fl8, %fl2
%fl10 = mul i64 %fl9, 4
%fl11 = load double, double* %fll0
store i64 0, i64* %fls12.4
store double %fl11, double* %fls12.5
br label %flh12
flh12:
%fl13 = load i64, i64* %fls12.4
%fl14 = load double, double* %fls12.5
%fl17 = icmp slt i64 %fl13, %fli6
br i1 %fl17, label %flt16, label %fle16
flt16:
%fl18 = add i64 %fl13, 1
%fl19 = mul i64 %fl1, %fli6
%fl20 = add i64 %fl19, %fl13
%fl21 = mul i64 %fli5, %fli6
%fl22 = mul i64 %fl20, 4
%fl23 = getelementptr i8, i8* %flq0, i64 %fl22
%fl24 = bitcast i8* %fl23 to float*
%fl25 = load float, float* %fl24
%fl26 = fpext float %fl25 to double
%fl27 = mul i64 %fl13, %fli7
%fl28 = add i64 %fl27, %fl2
%fl29 = mul i64 %fli6, %fli7
%fl30 = mul i64 %fl28, 4
%fl31 = getelementptr i8, i8* %flq1, i64 %fl30
%fl32 = bitcast i8* %fl31 to float*
%fl33 = load float, float* %fl32
%fl34 = fpext float %fl33 to double
%fl35 = fmul double %fl26, %fl34
%fl36 = fadd double %fl14, %fl35
store i64 %fl18, i64* %fls12.4
store double %fl36, double* %fls12.5
br label %flh12
fle16:
store double %fl14, double* %flr15
br label %flx15
flx15:
%fl37 = load double, double* %flr15
%fl38 = fptrunc double %fl37 to float
%fl39 = getelementptr i8, i8* %flq2, i64 %fl10
%fl40 = bitcast i8* %fl39 to float*
store float %fl38, float* %fl40
%fl41 = add i64 %fl2, 1
store i64 %fl41, i64* %fls0.4
br label %flh0
fle6:
%fl42 = add i64 %fl1, 1
store i64 %fl42, i64* %fls0.3
store i64 0, i64* %fls0.4
br label %flh0
fle4:
%fl43 = shl i64 0, 1
%fl44 = or i64 %fl43, 1
ret i64 %fl44
flslow:
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %M.a
%t2 = icmp slt i64 %t0, %t1
%t3 = select i1 %t2, i64 6, i64 2
%t4 = icmp eq i64 %t3, 6
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %j.a
%t7 = load i64, i64* %N.a
%t8 = icmp slt i64 %t6, %t7
%t9 = select i1 %t8, i64 6, i64 2
%t10 = icmp eq i64 %t9, 6
br i1 %t10, label %then11, label %else11
then11:
%t12 = load i64, i64* %c.a
%t14 = or i64 %t12, 4
%t15 = icmp ne i64 %t14, 6
br i1 %t15, label %castok13, label %castbad13
castbad13:
%t16 = call i64 @ax_cast_die(i64 %t12, i64 ptrtoint ([125 x i8]* @.str211 to i64), i64 251, i64 ptrtoint ([176 x i8]* @.str212 to i64), i64 353)
unreachable
castok13:
%t17 = load i64, i64* %i.a
%t18 = load i64, i64* %N.a
%t19 = ashr i64 %t17, 1
%t20 = add i64 %t18, -1
%t21 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t19, i64 %t20)
%t22 = extractvalue {i64, i1} %t21, 0
%t23 = extractvalue {i64, i1} %t21, 1
br i1 %t23, label %axtrap24, label %axok24
axtrap24:
%t25 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str213c, i64 0, i64 1) to i64
%t26 = call i64 @ax_cap_dead(i64 %t25)
unreachable
axok24:
%t27 = or i64 %t22, 1
%t28 = load i64, i64* %j.a
%t29 = add i64 %t28, -1
%t30 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t27, i64 %t29)
%t31 = extractvalue {i64, i1} %t30, 0
%t32 = extractvalue {i64, i1} %t30, 1
br i1 %t32, label %axtrap33, label %axok33
axtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str215c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axok33:
%t36 = ashr i64 %t31, 1
%t37 = add i64 9, -1
%t38 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t36, i64 %t37)
%t39 = extractvalue {i64, i1} %t38, 0
%t40 = extractvalue {i64, i1} %t38, 1
br i1 %t40, label %axtrap41, label %axok41
axtrap41:
%t42 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str217c, i64 0, i64 1) to i64
%t43 = call i64 @ax_cap_dead(i64 %t42)
unreachable
axok41:
%t44 = or i64 %t39, 1
%t45 = load i64, i64* %a.a
%t46 = load i64, i64* %b.a
%t47 = load i64, i64* %i.a
%t48 = load i64, i64* %j.a
%t49 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str219c, i64 0, i64 1) to i64
%t50 = call i64 @ax_fval(i64 %t49)
%t51 = load i64, i64* %M.a
%t52 = load i64, i64* %K.a
%t53 = load i64, i64* %N.a
%t54 = call i64 @ax_mm_cell(i64 %t45, i64 %t46, i64 %t47, i64 %t48, i64 1, i64 %t50, i64 %t51, i64 %t52, i64 %t53)
%t55 = call double @ax_unboxf(i64 %t54)
%t56 = fptrunc double %t55 to float
%t57 = ashr i64 %t44, 1
%t58 = inttoptr i64 %t12 to i8*
%t59 = getelementptr i8, i8* %t58, i64 %t57
%t60 = bitcast i8* %t59 to float*
store float %t56, float* %t60
store i64 %t12, i64* %s.s61
%t62 = load i64, i64* %a.a
%t63 = load i64, i64* %b.a
%t64 = load i64, i64* %c.a
%t65 = load i64, i64* %i.a
%t66 = load i64, i64* %j.a
%t67 = add i64 %t66, 2
%t68 = load i64, i64* %M.a
%t69 = load i64, i64* %K.a
%t70 = load i64, i64* %N.a
%t71 = call i64 @ax_mm_fill(i64 %t62, i64 %t63, i64 %t64, i64 %t65, i64 %t67, i64 %t68, i64 %t69, i64 %t70)
store i64 %t71, i64* %res11
br label %end11
else11:
%t72 = load i64, i64* %a.a
%t73 = load i64, i64* %b.a
%t74 = load i64, i64* %c.a
%t75 = load i64, i64* %i.a
%t76 = add i64 %t75, 2
%t77 = load i64, i64* %M.a
%t78 = load i64, i64* %K.a
%t79 = load i64, i64* %N.a
%t80 = call i64 @ax_mm_fill(i64 %t72, i64 %t73, i64 %t74, i64 %t76, i64 1, i64 %t77, i64 %t78, i64 %t79)
store i64 %t80, i64* %res11
br label %end11
end11:
%t81 = load i64, i64* %res11
store i64 %t81, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t82 = load i64, i64* %res5
ret i64 %t82
}
define i64 @ax_mono_ns() nounwind {
entry:
%t0 = call i64 @ax_time_clock_ns(i64 6)
ret i64 %t0
}
define i64 @ax_show(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%name.a = alloca i64
store i64 %p0, i64* %name.a
%best.a = alloca i64
store i64 %p1, i64* %best.a
%count.a = alloca i64
store i64 %p2, i64* %count.a
%p.s13 = alloca i64
%t0 = load i64, i64* %name.a
%t1 = call i64 @ax_to_str(i64 %t0)
%t2 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str225c, i64 0, i64 1) to i64
%t3 = load i64, i64* %best.a
%t4 = call i64 @ax_itof(i64 %t3)
%t5 = load i64, i64* %count.a
%t6 = call i64 @ax_itof(i64 %t5)
%t7 = call i64 @ax_fdiv(i64 %t4, i64 %t6)
%t8 = call i64 @ax_fstr(i64 %t7)
%t9 = call i64 @ax_to_str(i64 %t8)
%t10 = call i64 @ax_rt_concat3(i64 %t1, i64 %t2, i64 %t9)
%t11 = call i64 @ax_display(i64 %t10)
%t12 = call i64 @ax_print(i64 %t11)
store i64 %t10, i64* %p.s13
ret i64 1
}
define i64 @ax_t_add(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%reps.a = alloca i64
store i64 %p2, i64* %reps.a
%N.a = alloca i64
store i64 %p3, i64* %N.a
%t.s1 = alloca i64
%i.s2 = alloca i64
%i.s9 = alloca i64
%t0 = call i64 @ax_mono_ns()
store i64 %t0, i64* %t.s1
store i64 1, i64* %i.s2
%t3 = load i64, i64* %i.s2
%t4 = load i64, i64* %N.a
%t5 = load i64, i64* %a.a
%t6 = load i64, i64* %b.a
%t7 = load i64, i64* %reps.a
%t8 = call i64 @ax_$loop$t_add$1(i64 %t3, i64 %t4, i64 %t5, i64 %t6, i64 %t7)
store i64 %t8, i64* %i.s9
%t10 = call i64 @ax_mono_ns()
%t11 = load i64, i64* %t.s1
%t12 = add i64 %t11, -1
%t13 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t10, i64 %t12)
%t14 = extractvalue {i64, i1} %t13, 0
%t15 = extractvalue {i64, i1} %t13, 1
br i1 %t15, label %axtrap16, label %axok16
axtrap16:
%t17 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str227c, i64 0, i64 1) to i64
%t18 = call i64 @ax_cap_dead(i64 %t17)
unreachable
axok16:
ret i64 %t14
}
define i64 @ax_t_chain(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%reps.a = alloca i64
store i64 %p2, i64* %reps.a
%N.a = alloca i64
store i64 %p3, i64* %N.a
%t.s1 = alloca i64
%i.s2 = alloca i64
%i.s9 = alloca i64
%t0 = call i64 @ax_mono_ns()
store i64 %t0, i64* %t.s1
store i64 1, i64* %i.s2
%t3 = load i64, i64* %i.s2
%t4 = load i64, i64* %N.a
%t5 = load i64, i64* %a.a
%t6 = load i64, i64* %b.a
%t7 = load i64, i64* %reps.a
%t8 = call i64 @ax_$loop$t_chain$1(i64 %t3, i64 %t4, i64 %t5, i64 %t6, i64 %t7)
store i64 %t8, i64* %i.s9
%t10 = call i64 @ax_mono_ns()
%t11 = load i64, i64* %t.s1
%t12 = add i64 %t11, -1
%t13 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t10, i64 %t12)
%t14 = extractvalue {i64, i1} %t13, 0
%t15 = extractvalue {i64, i1} %t13, 1
br i1 %t15, label %axtrap16, label %axok16
axtrap16:
%t17 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str229c, i64 0, i64 1) to i64
%t18 = call i64 @ax_cap_dead(i64 %t17)
unreachable
axok16:
ret i64 %t14
}
define i64 @ax_t_dot(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%reps.a = alloca i64
store i64 %p2, i64* %reps.a
%N.a = alloca i64
store i64 %p3, i64* %N.a
%t.s1 = alloca i64
%i.s2 = alloca i64
%s.s5 = alloca i64
%lps14_0 = alloca i64
%lps14_1 = alloca i64
%i.s18 = alloca i64
%s.s20 = alloca i64
%u.s30 = alloca i64
%res36 = alloca i64
%t0 = call i64 @ax_mono_ns()
store i64 %t0, i64* %t.s1
store i64 1, i64* %i.s2
%t3 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str231c, i64 0, i64 1) to i64
%t4 = call i64 @ax_fval(i64 %t3)
store i64 %t4, i64* %s.s5
%t6 = load i64, i64* %i.s2
%t7 = load i64, i64* %s.s5
%t8 = call double @ax_unboxf(i64 %t7)
%t9 = load i64, i64* %N.a
%t10 = load i64, i64* %a.a
%t11 = load i64, i64* %b.a
%t12 = load i64, i64* %reps.a
%t13 = call i64 @ax_$loop$t_dot$1(i64 %t6, double %t8, i64 %t9, i64 %t10, i64 %t11, i64 %t12)
store i64 1, i64* %lps14_0
store i64 1, i64* %lps14_1
%t15 = load i64, i64* getelementptr inbounds ([2 x i64], [2 x i64]* @lvr.ax_$loop$t_dot$1, i64 0, i64 0)
store i64 %t15, i64* %lps14_0
%t16 = load i64, i64* getelementptr inbounds ([2 x i64], [2 x i64]* @lvr.ax_$loop$t_dot$1, i64 0, i64 1)
store i64 %t16, i64* %lps14_1
%t17 = load i64, i64* %lps14_0
store i64 %t17, i64* %i.s18
%t19 = load i64, i64* %lps14_1
store i64 %t19, i64* %s.s20
%t21 = call i64 @ax_mono_ns()
%t22 = load i64, i64* %t.s1
%t23 = add i64 %t22, -1
%t24 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t21, i64 %t23)
%t25 = extractvalue {i64, i1} %t24, 0
%t26 = extractvalue {i64, i1} %t24, 1
br i1 %t26, label %axtrap27, label %axok27
axtrap27:
%t28 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str233c, i64 0, i64 1) to i64
%t29 = call i64 @ax_cap_dead(i64 %t28)
unreachable
axok27:
store i64 %t25, i64* %u.s30
%t31 = load i64, i64* %s.s20
%t32 = call i64 @ax_ftoi(i64 %t31)
%t33 = icmp eq i64 %t32, 1
%t34 = select i1 %t33, i64 6, i64 2
%t35 = icmp eq i64 %t34, 6
br i1 %t35, label %then36, label %else36
then36:
store i64 1, i64* %res36
br label %end36
else36:
%t37 = load i64, i64* %u.s30
store i64 %t37, i64* %res36
br label %end36
end36:
%t38 = load i64, i64* %res36
ret i64 %t38
}
define i64 @ax_t_mat(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%N.a = alloca i64
store i64 %p2, i64* %N.a
%t.s1 = alloca i64
%d.s8 = alloca i64
%t0 = call i64 @ax_mono_ns()
store i64 %t0, i64* %t.s1
%t2 = load i64, i64* %a.a
%t3 = load i64, i64* %b.a
%t4 = load i64, i64* %N.a
%t5 = load i64, i64* %N.a
%t6 = load i64, i64* %N.a
%t7 = call i64 @ax_matmul(i64 %t2, i64 %t3, i64 %t4, i64 %t5, i64 %t6)
store i64 %t7, i64* %d.s8
%t9 = call i64 @ax_mono_ns()
%t10 = load i64, i64* %t.s1
%t11 = add i64 %t10, -1
%t12 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t9, i64 %t11)
%t13 = extractvalue {i64, i1} %t12, 0
%t14 = extractvalue {i64, i1} %t12, 1
br i1 %t14, label %axtrap15, label %axok15
axtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str235c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axok15:
ret i64 %t13
}
define i64 @ax_time_clock_ns(i64 %p0) nounwind {
entry:
%monotonic.a = alloca i64
store i64 %p0, i64* %monotonic.a
%libc.s6 = alloca i64
%res15 = alloca i64
%$stmt$2484.s19 = alloca i64
%$stmt$2488.s23 = alloca i64
%res26 = alloca i64
%res37 = alloca i64
%clk.s40 = alloca i64
%ts.s44 = alloca i64
%r.s53 = alloca i64
%res65 = alloca i64
%$stmt$2563.s69 = alloca i64
%$stmt$2567.s73 = alloca i64
%sec.s82 = alloca i64
%nsec.s91 = alloca i64
%f.s94 = alloca i64
%t0 = ashr i64 1, 1
%t1 = call i64 @ax_gc_loader_enter()
%t2 = inttoptr i64 %t0 to i8*
%t3 = call i8* @dlopen(i8* %t2, i32 2)
%t4 = call i64 @ax_gc_loader_exit()
%t5 = ptrtoint i8* %t3 to i64
store i64 %t5, i64* %libc.s6
%t7 = load i64, i64* %libc.s6
%t8 = icmp eq i64 %t7, 0
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%t13 = select i1 %t12, i64 6, i64 2
%t14 = icmp eq i64 %t13, 6
br i1 %t14, label %then15, label %else15
then15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str237c, i64 0, i64 1) to i64
%t17 = call i64 @ax_display(i64 %t16)
%t18 = call i64 @ax_print(i64 %t17)
store i64 %t16, i64* %$stmt$2484.s19
%t20 = ashr i64 159, 1
%t21 = trunc i64 %t20 to i32
call void @exit(i32 %t21)
unreachable
sxd22:
store i64 1, i64* %$stmt$2488.s23
store i64 1, i64* %res15
br label %end15
else15:
%t24 = load i64, i64* %monotonic.a
%t25 = icmp eq i64 %t24, 6
br i1 %t25, label %then26, label %else26
then26:
%t27 = load i64, i64* %libc.s6
%t28 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str239c, i64 0, i64 1) to i64
%t29 = call i64 @ax_dlsym(i64 %t27, i64 %t28)
%t30 = icmp eq i64 %t29, 0
%t31 = zext i1 %t30 to i64
%t32 = shl i64 %t31, 1
%t33 = or i64 %t32, 1
%t34 = icmp ne i64 %t33, 1
%t35 = select i1 %t34, i64 6, i64 2
%t36 = icmp eq i64 %t35, 6
br i1 %t36, label %then37, label %else37
then37:
store i64 3, i64* %res37
br label %end37
else37:
store i64 13, i64* %res37
br label %end37
end37:
%t38 = load i64, i64* %res37
store i64 %t38, i64* %res26
br label %end26
else26:
store i64 1, i64* %res26
br label %end26
end26:
%t39 = load i64, i64* %res26
store i64 %t39, i64* %clk.s40
%t41 = ashr i64 33, 1
%t42 = call i8* @malloc(i64 %t41)
%t43 = ptrtoint i8* %t42 to i64
store i64 %t43, i64* %ts.s44
%t45 = load i64, i64* %libc.s6
%t46 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str241c, i64 0, i64 1) to i64
%t47 = call i64 @ax_dlsym(i64 %t45, i64 %t46)
%t48 = load i64, i64* %clk.s40
%t49 = ashr i64 %t48, 1
%t50 = load i64, i64* %ts.s44
%t51 = inttoptr i64 %t47 to i64 (i64, i64, i64)*
%t52 = call i64 %t51(i64 %t49, i64 %t50, i64 1)
store i64 %t52, i64* %r.s53
%t54 = load i64, i64* %r.s53
%t55 = shl i64 %t54, 1
%t56 = or i64 %t55, 1
%t57 = ashr i64 %t56, 1
%t58 = ashr i64 8589934593, 1
%t59 = srem i64 %t57, %t58
%t60 = shl i64 %t59, 1
%t61 = or i64 %t60, 1
%t62 = icmp ne i64 %t61, 1
%t63 = select i1 %t62, i64 6, i64 2
%t64 = icmp eq i64 %t63, 6
br i1 %t64, label %then65, label %else65
then65:
%t66 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str243c, i64 0, i64 1) to i64
%t67 = call i64 @ax_display(i64 %t66)
%t68 = call i64 @ax_print(i64 %t67)
store i64 %t66, i64* %$stmt$2563.s69
%t70 = ashr i64 161, 1
%t71 = trunc i64 %t70 to i32
call void @exit(i32 %t71)
unreachable
sxd72:
store i64 1, i64* %$stmt$2567.s73
store i64 1, i64* %res65
br label %end65
else65:
%t74 = load i64, i64* %ts.s44
%t75 = ashr i64 1, 1
%t76 = inttoptr i64 %t74 to i8*
%t77 = getelementptr i8, i8* %t76, i64 %t75
%t78 = bitcast i8* %t77 to i64*
%t79 = load i64, i64* %t78
%t80 = shl i64 %t79, 1
%t81 = or i64 %t80, 1
store i64 %t81, i64* %sec.s82
%t83 = load i64, i64* %ts.s44
%t84 = ashr i64 17, 1
%t85 = inttoptr i64 %t83 to i8*
%t86 = getelementptr i8, i8* %t85, i64 %t84
%t87 = bitcast i8* %t86 to i64*
%t88 = load i64, i64* %t87
%t89 = shl i64 %t88, 1
%t90 = or i64 %t89, 1
store i64 %t90, i64* %nsec.s91
%t92 = load i64, i64* %ts.s44
%t93 = inttoptr i64 %t92 to i8*
call void @free(i8* %t93)
store i64 1, i64* %f.s94
%t95 = load i64, i64* %sec.s82
%t96 = ashr i64 %t95, 1
%t97 = add i64 2000000001, -1
%t98 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t96, i64 %t97)
%t99 = extractvalue {i64, i1} %t98, 0
%t100 = extractvalue {i64, i1} %t98, 1
br i1 %t100, label %axtrap101, label %axok101
axtrap101:
%t102 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str245c, i64 0, i64 1) to i64
%t103 = call i64 @ax_cap_dead(i64 %t102)
unreachable
axok101:
%t104 = or i64 %t99, 1
%t105 = load i64, i64* %nsec.s91
%t106 = add i64 %t105, -1
%t107 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t104, i64 %t106)
%t108 = extractvalue {i64, i1} %t107, 0
%t109 = extractvalue {i64, i1} %t107, 1
br i1 %t109, label %axtrap110, label %axok110
axtrap110:
%t111 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str247c, i64 0, i64 1) to i64
%t112 = call i64 @ax_cap_dead(i64 %t111)
unreachable
axok110:
store i64 %t108, i64* %res65
br label %end65
end65:
%t113 = load i64, i64* %res65
store i64 %t113, i64* %res15
br label %end15
end15:
%t114 = load i64, i64* %res15
ret i64 %t114
}
define i64 @ax_vdot(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%N.a = alloca i64
store i64 %p2, i64* %N.a
%acc.s2 = alloca i64
%acc.s10 = alloca i64
%t0 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str249c, i64 0, i64 1) to i64
%t1 = call i64 @ax_fval(i64 %t0)
store i64 %t1, i64* %acc.s2
%t3 = load i64, i64* %N.a
%t4 = load i64, i64* %acc.s2
%t5 = call double @ax_unboxf(i64 %t4)
%t6 = load i64, i64* %N.a
%t7 = load i64, i64* %a.a
%t8 = load i64, i64* %b.a
%t9 = call i64 @ax_$loop$vdot$1(i64 1, i64 %t3, double %t5, i64 %t6, i64 %t7, i64 %t8)
store i64 %t9, i64* %acc.s10
%t11 = load i64, i64* %acc.s10
ret i64 %t11
}
define i64 @ax_vec_new(i64 %p0) nounwind {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%res4 = alloca i64
%p.s19 = alloca i64
%$lv$1.s24 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = select i1 %t1, i64 6, i64 2
%t3 = icmp eq i64 %t2, 6
br i1 %t3, label %then4, label %else4
then4:
store i64 9, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %n.a
%t6 = ashr i64 %t5, 1
%t7 = add i64 9, -1
%t8 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str251c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
%t14 = or i64 %t9, 1
store i64 %t14, i64* %res4
br label %end4
end4:
%t15 = load i64, i64* %res4
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
store i64 %t18, i64* %p.s19
%t20 = load i64, i64* %n.a
%t21 = load i64, i64* %n.a
%t22 = load i64, i64* %p.s19
%t23 = call i64 @ax_$loop$vec_new$1(i64 1, i64 %t20, i64 %t21, i64 %t22)
store i64 %t23, i64* %$lv$1.s24
%t25 = load i64, i64* %p.s19
ret i64 %t25
}
define i64 @ax_vec_tabulate(i64 %p0, i64 %p1) nounwind {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%f.a = alloca i64
store i64 %p1, i64* %f.a
%res4 = alloca i64
%p.s19 = alloca i64
%$lv$1.s25 = alloca i64
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = select i1 %t1, i64 6, i64 2
%t3 = icmp eq i64 %t2, 6
br i1 %t3, label %then4, label %else4
then4:
store i64 9, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %n.a
%t6 = ashr i64 %t5, 1
%t7 = add i64 9, -1
%t8 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str253c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
%t14 = or i64 %t9, 1
store i64 %t14, i64* %res4
br label %end4
end4:
%t15 = load i64, i64* %res4
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
store i64 %t18, i64* %p.s19
%t20 = load i64, i64* %n.a
%t21 = load i64, i64* %f.a
%t22 = load i64, i64* %n.a
%t23 = load i64, i64* %p.s19
%t24 = call i64 @ax_$loop$vec_tabulate$1(i64 1, i64 %t20, i64 %t21, i64 %t22, i64 %t23)
store i64 %t24, i64* %$lv$1.s25
%t26 = load i64, i64* %p.s19
ret i64 %t26
}
define i64 @ax_vecs(i64 %p0, i64 %p1, i64 %p2, i64 %p3) nounwind {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%reps.a = alloca i64
store i64 %p2, i64* %reps.a
%N.a = alloca i64
store i64 %p3, i64* %N.a
%n.s1 = alloca i64
%x.s18 = alloca i64
%y.s35 = alloca i64
%z.s52 = alloca i64
%$stmt$3331.s71 = alloca i64
%$stmt$3341.s90 = alloca i64
%t0 = load i64, i64* %N.a
store i64 %t0, i64* %n.s1
%t2 = load i64, i64* %a.a
%t3 = load i64, i64* %b.a
%t4 = load i64, i64* %reps.a
%t5 = load i64, i64* %N.a
%t6 = call i64 @ax_t_add(i64 %t2, i64 %t3, i64 %t4, i64 %t5)
%t7 = load i64, i64* %a.a
%t8 = load i64, i64* %b.a
%t9 = load i64, i64* %reps.a
%t10 = load i64, i64* %N.a
%t11 = call i64 @ax_t_add(i64 %t7, i64 %t8, i64 %t9, i64 %t10)
%t12 = load i64, i64* %a.a
%t13 = load i64, i64* %b.a
%t14 = load i64, i64* %reps.a
%t15 = load i64, i64* %N.a
%t16 = call i64 @ax_t_add(i64 %t12, i64 %t13, i64 %t14, i64 %t15)
%t17 = call i64 @ax_min3(i64 %t6, i64 %t11, i64 %t16)
store i64 %t17, i64* %x.s18
%t19 = load i64, i64* %a.a
%t20 = load i64, i64* %b.a
%t21 = load i64, i64* %reps.a
%t22 = load i64, i64* %N.a
%t23 = call i64 @ax_t_chain(i64 %t19, i64 %t20, i64 %t21, i64 %t22)
%t24 = load i64, i64* %a.a
%t25 = load i64, i64* %b.a
%t26 = load i64, i64* %reps.a
%t27 = load i64, i64* %N.a
%t28 = call i64 @ax_t_chain(i64 %t24, i64 %t25, i64 %t26, i64 %t27)
%t29 = load i64, i64* %a.a
%t30 = load i64, i64* %b.a
%t31 = load i64, i64* %reps.a
%t32 = load i64, i64* %N.a
%t33 = call i64 @ax_t_chain(i64 %t29, i64 %t30, i64 %t31, i64 %t32)
%t34 = call i64 @ax_min3(i64 %t23, i64 %t28, i64 %t33)
store i64 %t34, i64* %y.s35
%t36 = load i64, i64* %a.a
%t37 = load i64, i64* %b.a
%t38 = load i64, i64* %reps.a
%t39 = load i64, i64* %N.a
%t40 = call i64 @ax_t_dot(i64 %t36, i64 %t37, i64 %t38, i64 %t39)
%t41 = load i64, i64* %a.a
%t42 = load i64, i64* %b.a
%t43 = load i64, i64* %reps.a
%t44 = load i64, i64* %N.a
%t45 = call i64 @ax_t_dot(i64 %t41, i64 %t42, i64 %t43, i64 %t44)
%t46 = load i64, i64* %a.a
%t47 = load i64, i64* %b.a
%t48 = load i64, i64* %reps.a
%t49 = load i64, i64* %N.a
%t50 = call i64 @ax_t_dot(i64 %t46, i64 %t47, i64 %t48, i64 %t49)
%t51 = call i64 @ax_min3(i64 %t40, i64 %t45, i64 %t50)
store i64 %t51, i64* %z.s52
%t53 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str255c, i64 0, i64 1) to i64
%t54 = load i64, i64* %n.s1
%t55 = call i64 @ax_to_str(i64 %t54)
%t56 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str257c, i64 0, i64 1) to i64
%t57 = call i64 @ax_rt_concat3(i64 %t53, i64 %t55, i64 %t56)
%t58 = load i64, i64* %x.s18
%t59 = load i64, i64* %n.s1
%t60 = load i64, i64* %reps.a
%t61 = ashr i64 %t59, 1
%t62 = add i64 %t60, -1
%t63 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t61, i64 %t62)
%t64 = extractvalue {i64, i1} %t63, 0
%t65 = extractvalue {i64, i1} %t63, 1
br i1 %t65, label %axtrap66, label %axok66
axtrap66:
%t67 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str259c, i64 0, i64 1) to i64
%t68 = call i64 @ax_cap_dead(i64 %t67)
unreachable
axok66:
%t69 = or i64 %t64, 1
%t70 = call i64 @ax_show(i64 %t57, i64 %t58, i64 %t69)
store i64 %t70, i64* %$stmt$3331.s71
%t72 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str261c, i64 0, i64 1) to i64
%t73 = load i64, i64* %n.s1
%t74 = call i64 @ax_to_str(i64 %t73)
%t75 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str263c, i64 0, i64 1) to i64
%t76 = call i64 @ax_rt_concat3(i64 %t72, i64 %t74, i64 %t75)
%t77 = load i64, i64* %y.s35
%t78 = load i64, i64* %n.s1
%t79 = load i64, i64* %reps.a
%t80 = ashr i64 %t78, 1
%t81 = add i64 %t79, -1
%t82 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t80, i64 %t81)
%t83 = extractvalue {i64, i1} %t82, 0
%t84 = extractvalue {i64, i1} %t82, 1
br i1 %t84, label %axtrap85, label %axok85
axtrap85:
%t86 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str265c, i64 0, i64 1) to i64
%t87 = call i64 @ax_cap_dead(i64 %t86)
unreachable
axok85:
%t88 = or i64 %t83, 1
%t89 = call i64 @ax_show(i64 %t76, i64 %t77, i64 %t88)
store i64 %t89, i64* %$stmt$3341.s90
%t91 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str267c, i64 0, i64 1) to i64
%t92 = load i64, i64* %n.s1
%t93 = call i64 @ax_to_str(i64 %t92)
%t94 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str269c, i64 0, i64 1) to i64
%t95 = call i64 @ax_rt_concat3(i64 %t91, i64 %t93, i64 %t94)
%t96 = load i64, i64* %z.s52
%t97 = load i64, i64* %n.s1
%t98 = load i64, i64* %reps.a
%t99 = ashr i64 %t97, 1
%t100 = add i64 %t98, -1
%t101 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t99, i64 %t100)
%t102 = extractvalue {i64, i1} %t101, 0
%t103 = extractvalue {i64, i1} %t101, 1
br i1 %t103, label %axtrap104, label %axok104
axtrap104:
%t105 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str271c, i64 0, i64 1) to i64
%t106 = call i64 @ax_cap_dead(i64 %t105)
unreachable
axok104:
%t107 = or i64 %t102, 1
%t108 = call i64 @ax_show(i64 %t95, i64 %t96, i64 %t107)
ret i64 %t108
}
@g_argc = global i64 0
@g_argv = global i8** null
define i64 @ax_args_n() nounwind {
%v = load i64, i64* @g_argc
ret i64 %v
}
define i64 @ax_args_p() nounwind {
%v = load i8**, i8*** @g_argv
%r = ptrtoint i8** %v to i64
ret i64 %r
}
define void @ax_set_args(i32 %argc, i8** %argv) nounwind {
%w = sext i32 %argc to i64
store i64 %w, i64* @g_argc
store i8** %argv, i8*** @g_argv
ret void
}
declare void @abort()
define i64 @ax_run_bytecode(i64 %x) nounwind {
call void @abort()
unreachable
}
define i64 @ax_native_run(i64 %x) nounwind {
call void @abort()
unreachable
}
define i64 @ax_native_run_program(i64 %x) nounwind {
call void @abort()
unreachable
}
define i64 @ax_vm_run_program(i64 %x) nounwind {
call void @abort()
unreachable
}
define i32 @main(i32 %argc, i8** %argv) nounwind {
call void @ax_set_args(i32 %argc, i8** %argv)
%r = call i64 @ax_main()
%bm = or i64 %r, 4
%isbool = icmp eq i64 %bm, 6
br i1 %isbool, label %exit_bool, label %exit_val
exit_bool:
%bt = icmp eq i64 %r, 6
%bs = zext i1 %bt to i32
ret i32 %bs
exit_val:
%b = and i64 %r, 1
%isfix = icmp eq i64 %b, 1
br i1 %isfix, label %exit_fix, label %exit_show
exit_fix:
%u = ashr i64 %r, 1
%tt = trunc i64 %u to i32
ret i32 %tt
exit_show:
%d = call i64 @ax_display(i64 %r)
%p = call i64 @ax_print(i64 %d)
ret i32 0
}
define i64 @ax_lam$1(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_dieh(i64 %t0, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([185 x i8]* @.str107 to i64), i64 371)
unreachable
castok1:
%t5 = call i64 @ax_gen(i64 %t0, i64 3)
ret i64 %t5
}
define i64 @ax_lam$2(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_dieh(i64 %t0, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([225 x i8]* @.str108 to i64), i64 451)
unreachable
castok1:
%t5 = call i64 @ax_gen(i64 %t0, i64 5)
ret i64 %t5
}
define i64 @ax_lam$3(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_dieh(i64 %t0, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([186 x i8]* @.str109 to i64), i64 373)
unreachable
castok1:
%t5 = call i64 @ax_gen(i64 %t0, i64 3)
ret i64 %t5
}
define i64 @ax_lam$4(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_dieh(i64 %t0, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([227 x i8]* @.str110 to i64), i64 455)
unreachable
castok1:
%t5 = call i64 @ax_gen(i64 %t0, i64 5)
ret i64 %t5
}
define i64 @ax_lam$5(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_dieh(i64 %t0, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([191 x i8]* @.str111 to i64), i64 383)
unreachable
castok1:
%t5 = call i64 @ax_gen(i64 %t0, i64 3)
ret i64 %t5
}
define i64 @ax_lam$6(i64 %p0, i64 %p1) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_dieh(i64 %t0, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([234 x i8]* @.str112 to i64), i64 469)
unreachable
castok1:
%t5 = call i64 @ax_gen(i64 %t0, i64 5)
ret i64 %t5
}
define i64 @ax_lam$7(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 33
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = ashr i64 %t0, 1
%t5 = add i64 33, -1
%t6 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t4, i64 %t5)
%t7 = extractvalue {i64, i1} %t6, 0
%t8 = extractvalue {i64, i1} %t6, 1
br i1 %t8, label %axtrap9, label %axok9
axtrap9:
%t10 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str113c, i64 0, i64 1) to i64
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok9:
%t12 = or i64 %t7, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t13 = call i64 @ax_arith_ok(i64 3, i64 %t0, i64 33)
%t14 = icmp eq i64 %t13, 1
br i1 %t14, label %axdtrap15, label %axdok15
axdtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str115c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axdok15:
%t18 = call i64 @ax_arith_mul(i64 %t0, i64 33)
br label %gde1
gde1:
br label %gj1
gj1:
%t19 = phi i64 [ %t12, %gfe1 ], [ %t18, %gde1 ]
%t20 = load i64, i64* %j.a
%t22 = and i64 %t19, %t20
%t23 = trunc i64 %t22 to i1
br i1 %t23, label %gfx21, label %gdy21
gfx21:
%t24 = add i64 %t20, -1
%t25 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t19, i64 %t24)
%t26 = extractvalue {i64, i1} %t25, 0
%t27 = extractvalue {i64, i1} %t25, 1
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str117c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
br label %gfe21
gfe21:
br label %gj21
gdy21:
%t31 = call i64 @ax_arith_ok(i64 1, i64 %t19, i64 %t20)
%t32 = icmp eq i64 %t31, 1
br i1 %t32, label %axdtrap33, label %axdok33
axdtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str119c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axdok33:
%t36 = call i64 @ax_arith_add(i64 %t19, i64 %t20)
br label %gde21
gde21:
br label %gj21
gj21:
%t37 = phi i64 [ %t26, %gfe21 ], [ %t36, %gde21 ]
%t39 = and i64 %t37, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok38, label %castbad38
castbad38:
%t41 = call i64 @ax_cast_dieh(i64 %t37, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([212 x i8]* @.str121 to i64), i64 425)
unreachable
castok38:
%t42 = call i64 @ax_gen(i64 %t37, i64 3)
ret i64 %t42
}
define i64 @ax_lam$8(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 33
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = ashr i64 %t0, 1
%t5 = add i64 33, -1
%t6 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t4, i64 %t5)
%t7 = extractvalue {i64, i1} %t6, 0
%t8 = extractvalue {i64, i1} %t6, 1
br i1 %t8, label %axtrap9, label %axok9
axtrap9:
%t10 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str122c, i64 0, i64 1) to i64
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok9:
%t12 = or i64 %t7, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t13 = call i64 @ax_arith_ok(i64 3, i64 %t0, i64 33)
%t14 = icmp eq i64 %t13, 1
br i1 %t14, label %axdtrap15, label %axdok15
axdtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str124c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axdok15:
%t18 = call i64 @ax_arith_mul(i64 %t0, i64 33)
br label %gde1
gde1:
br label %gj1
gj1:
%t19 = phi i64 [ %t12, %gfe1 ], [ %t18, %gde1 ]
%t20 = load i64, i64* %j.a
%t22 = and i64 %t19, %t20
%t23 = trunc i64 %t22 to i1
br i1 %t23, label %gfx21, label %gdy21
gfx21:
%t24 = add i64 %t20, -1
%t25 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t19, i64 %t24)
%t26 = extractvalue {i64, i1} %t25, 0
%t27 = extractvalue {i64, i1} %t25, 1
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str126c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
br label %gfe21
gfe21:
br label %gj21
gdy21:
%t31 = call i64 @ax_arith_ok(i64 1, i64 %t19, i64 %t20)
%t32 = icmp eq i64 %t31, 1
br i1 %t32, label %axdtrap33, label %axdok33
axdtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str128c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axdok33:
%t36 = call i64 @ax_arith_add(i64 %t19, i64 %t20)
br label %gde21
gde21:
br label %gj21
gj21:
%t37 = phi i64 [ %t26, %gfe21 ], [ %t36, %gde21 ]
%t39 = and i64 %t37, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok38, label %castbad38
castbad38:
%t41 = call i64 @ax_cast_dieh(i64 %t37, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([267 x i8]* @.str130 to i64), i64 535)
unreachable
castok38:
%t42 = call i64 @ax_gen(i64 %t37, i64 5)
ret i64 %t42
}
define i64 @ax_lam$9(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 129
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = ashr i64 %t0, 1
%t5 = add i64 129, -1
%t6 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t4, i64 %t5)
%t7 = extractvalue {i64, i1} %t6, 0
%t8 = extractvalue {i64, i1} %t6, 1
br i1 %t8, label %axtrap9, label %axok9
axtrap9:
%t10 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str131c, i64 0, i64 1) to i64
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok9:
%t12 = or i64 %t7, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t13 = call i64 @ax_arith_ok(i64 3, i64 %t0, i64 129)
%t14 = icmp eq i64 %t13, 1
br i1 %t14, label %axdtrap15, label %axdok15
axdtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str133c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axdok15:
%t18 = call i64 @ax_arith_mul(i64 %t0, i64 129)
br label %gde1
gde1:
br label %gj1
gj1:
%t19 = phi i64 [ %t12, %gfe1 ], [ %t18, %gde1 ]
%t20 = load i64, i64* %j.a
%t22 = and i64 %t19, %t20
%t23 = trunc i64 %t22 to i1
br i1 %t23, label %gfx21, label %gdy21
gfx21:
%t24 = add i64 %t20, -1
%t25 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t19, i64 %t24)
%t26 = extractvalue {i64, i1} %t25, 0
%t27 = extractvalue {i64, i1} %t25, 1
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str135c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
br label %gfe21
gfe21:
br label %gj21
gdy21:
%t31 = call i64 @ax_arith_ok(i64 1, i64 %t19, i64 %t20)
%t32 = icmp eq i64 %t31, 1
br i1 %t32, label %axdtrap33, label %axdok33
axdtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str137c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axdok33:
%t36 = call i64 @ax_arith_add(i64 %t19, i64 %t20)
br label %gde21
gde21:
br label %gj21
gj21:
%t37 = phi i64 [ %t26, %gfe21 ], [ %t36, %gde21 ]
%t39 = and i64 %t37, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok38, label %castbad38
castbad38:
%t41 = call i64 @ax_cast_dieh(i64 %t37, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([212 x i8]* @.str139 to i64), i64 425)
unreachable
castok38:
%t42 = call i64 @ax_gen(i64 %t37, i64 3)
ret i64 %t42
}
define i64 @ax_lam$10(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 129
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = ashr i64 %t0, 1
%t5 = add i64 129, -1
%t6 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t4, i64 %t5)
%t7 = extractvalue {i64, i1} %t6, 0
%t8 = extractvalue {i64, i1} %t6, 1
br i1 %t8, label %axtrap9, label %axok9
axtrap9:
%t10 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str140c, i64 0, i64 1) to i64
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok9:
%t12 = or i64 %t7, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t13 = call i64 @ax_arith_ok(i64 3, i64 %t0, i64 129)
%t14 = icmp eq i64 %t13, 1
br i1 %t14, label %axdtrap15, label %axdok15
axdtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str142c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axdok15:
%t18 = call i64 @ax_arith_mul(i64 %t0, i64 129)
br label %gde1
gde1:
br label %gj1
gj1:
%t19 = phi i64 [ %t12, %gfe1 ], [ %t18, %gde1 ]
%t20 = load i64, i64* %j.a
%t22 = and i64 %t19, %t20
%t23 = trunc i64 %t22 to i1
br i1 %t23, label %gfx21, label %gdy21
gfx21:
%t24 = add i64 %t20, -1
%t25 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t19, i64 %t24)
%t26 = extractvalue {i64, i1} %t25, 0
%t27 = extractvalue {i64, i1} %t25, 1
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str144c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
br label %gfe21
gfe21:
br label %gj21
gdy21:
%t31 = call i64 @ax_arith_ok(i64 1, i64 %t19, i64 %t20)
%t32 = icmp eq i64 %t31, 1
br i1 %t32, label %axdtrap33, label %axdok33
axdtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str146c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axdok33:
%t36 = call i64 @ax_arith_add(i64 %t19, i64 %t20)
br label %gde21
gde21:
br label %gj21
gj21:
%t37 = phi i64 [ %t26, %gfe21 ], [ %t36, %gde21 ]
%t39 = and i64 %t37, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok38, label %castbad38
castbad38:
%t41 = call i64 @ax_cast_dieh(i64 %t37, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([267 x i8]* @.str148 to i64), i64 535)
unreachable
castok38:
%t42 = call i64 @ax_gen(i64 %t37, i64 5)
ret i64 %t42
}
define i64 @ax_lam$11(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 501
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = ashr i64 %t0, 1
%t5 = add i64 501, -1
%t6 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t4, i64 %t5)
%t7 = extractvalue {i64, i1} %t6, 0
%t8 = extractvalue {i64, i1} %t6, 1
br i1 %t8, label %axtrap9, label %axok9
axtrap9:
%t10 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str149c, i64 0, i64 1) to i64
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok9:
%t12 = or i64 %t7, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t13 = call i64 @ax_arith_ok(i64 3, i64 %t0, i64 501)
%t14 = icmp eq i64 %t13, 1
br i1 %t14, label %axdtrap15, label %axdok15
axdtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str151c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axdok15:
%t18 = call i64 @ax_arith_mul(i64 %t0, i64 501)
br label %gde1
gde1:
br label %gj1
gj1:
%t19 = phi i64 [ %t12, %gfe1 ], [ %t18, %gde1 ]
%t20 = load i64, i64* %j.a
%t22 = and i64 %t19, %t20
%t23 = trunc i64 %t22 to i1
br i1 %t23, label %gfx21, label %gdy21
gfx21:
%t24 = add i64 %t20, -1
%t25 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t19, i64 %t24)
%t26 = extractvalue {i64, i1} %t25, 0
%t27 = extractvalue {i64, i1} %t25, 1
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str153c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
br label %gfe21
gfe21:
br label %gj21
gdy21:
%t31 = call i64 @ax_arith_ok(i64 1, i64 %t19, i64 %t20)
%t32 = icmp eq i64 %t31, 1
br i1 %t32, label %axdtrap33, label %axdok33
axdtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str155c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axdok33:
%t36 = call i64 @ax_arith_add(i64 %t19, i64 %t20)
br label %gde21
gde21:
br label %gj21
gj21:
%t37 = phi i64 [ %t26, %gfe21 ], [ %t36, %gde21 ]
%t39 = and i64 %t37, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok38, label %castbad38
castbad38:
%t41 = call i64 @ax_cast_dieh(i64 %t37, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([220 x i8]* @.str157 to i64), i64 441)
unreachable
castok38:
%t42 = call i64 @ax_gen(i64 %t37, i64 3)
ret i64 %t42
}
define i64 @ax_lam$12(i64 %p0, i64 %p1, i64 %p2) nounwind {
entry:
%i.a = alloca i64
store i64 %p1, i64* %i.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %i.a
%t2 = and i64 %t0, 501
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = ashr i64 %t0, 1
%t5 = add i64 501, -1
%t6 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t4, i64 %t5)
%t7 = extractvalue {i64, i1} %t6, 0
%t8 = extractvalue {i64, i1} %t6, 1
br i1 %t8, label %axtrap9, label %axok9
axtrap9:
%t10 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str158c, i64 0, i64 1) to i64
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok9:
%t12 = or i64 %t7, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t13 = call i64 @ax_arith_ok(i64 3, i64 %t0, i64 501)
%t14 = icmp eq i64 %t13, 1
br i1 %t14, label %axdtrap15, label %axdok15
axdtrap15:
%t16 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str160c, i64 0, i64 1) to i64
%t17 = call i64 @ax_cap_dead(i64 %t16)
unreachable
axdok15:
%t18 = call i64 @ax_arith_mul(i64 %t0, i64 501)
br label %gde1
gde1:
br label %gj1
gj1:
%t19 = phi i64 [ %t12, %gfe1 ], [ %t18, %gde1 ]
%t20 = load i64, i64* %j.a
%t22 = and i64 %t19, %t20
%t23 = trunc i64 %t22 to i1
br i1 %t23, label %gfx21, label %gdy21
gfx21:
%t24 = add i64 %t20, -1
%t25 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t19, i64 %t24)
%t26 = extractvalue {i64, i1} %t25, 0
%t27 = extractvalue {i64, i1} %t25, 1
br i1 %t27, label %axtrap28, label %axok28
axtrap28:
%t29 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str162c, i64 0, i64 1) to i64
%t30 = call i64 @ax_cap_dead(i64 %t29)
unreachable
axok28:
br label %gfe21
gfe21:
br label %gj21
gdy21:
%t31 = call i64 @ax_arith_ok(i64 1, i64 %t19, i64 %t20)
%t32 = icmp eq i64 %t31, 1
br i1 %t32, label %axdtrap33, label %axdok33
axdtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str164c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axdok33:
%t36 = call i64 @ax_arith_add(i64 %t19, i64 %t20)
br label %gde21
gde21:
br label %gj21
gj21:
%t37 = phi i64 [ %t26, %gfe21 ], [ %t36, %gde21 ]
%t39 = and i64 %t37, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok38, label %castbad38
castbad38:
%t41 = call i64 @ax_cast_dieh(i64 %t37, i64 ptrtoint ([111 x i8]* @.str105 to i64), i64 223, i64 ptrtoint ([24 x i8]* @.str106 to i64), i64 49, i64 ptrtoint ([278 x i8]* @.str166 to i64), i64 557)
unreachable
castok38:
%t42 = call i64 @ax_gen(i64 %t37, i64 5)
ret i64 %t42
}
