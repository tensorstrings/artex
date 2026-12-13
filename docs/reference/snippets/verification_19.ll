@.str0 = private constant [208 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:252:11\0a    |\0a252 |     while j >= 0 {\0a    |           ^\0a"
@.str1 = private constant [143 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:253:26\0a    |\0a253 |         rev := push(rev, get(states, j))\0a    |                          ^"
@.str2 = private constant [118 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:254:14\0a    |\0a254 |         j := get(parent, j)\0a    |              ^"
@.str3 = private constant [140 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:259:26\0a    |\0a259 |         out := push(out, get(rev, k))\0a    |                          ^"
@.str4 = private constant [264 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:260:14\0a    |\0a260 |         k := k - 1\0a    |              ^\0a"
@.str5 = private constant [100 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:316:5\0a    |\0a316 |     for p in invs {\0a    |     ^"
@.str6 = private constant [155 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:317:35\0a    |\0a317 |         let pred: (Dyn) -> Bool = get(p, 1)\0a    |                                   ^"
@.str7 = private constant [177 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:318:42\0a    |\0a318 |         out := push(out, mc_judge_inv(g, get(p, 0), pred))\0a    |                                          ^"
@.str8 = private constant [120 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 2 of `mc_judge_inv` expects `Str`, but the Dyn value is "
@.str9 = private constant [177 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:318:42\0a    |\0a318 |         out := push(out, mc_judge_inv(g, get(p, 0), pred))\0a    |                                          ^"
@.str10 = private constant [130 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 3 of `mc_judge_inv` expects `fn(Dyn)->Bool`, but the Dyn value is "
@.str11 = private constant [188 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:318:53\0a    |\0a318 |         out := push(out, mc_judge_inv(g, get(p, 0), pred))\0a    |                                                     ^"
@.str12 = private constant [117 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:160:9\0a    |\0a160 |         for i in get(index, k) {\0a    |         ^"
@.str13 = private constant [259 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:161:16\0a    |\0a161 |             if found < 0 && get(g_states, i) == s { found := i }\0a    |                ^\0a"
@.str14 = private constant [170 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:161:29\0a    |\0a161 |             if found < 0 && get(g_states, i) == s { found := i }\0a    |                             ^"
@.str15 = private constant [101 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:197:5\0a    |\0a197 |     for s in inits {\0a    |     ^"
@.str16 = private constant [0 x i8] c""
@.str17 = private constant [242 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:200:16\0a    |\0a200 |             if len(states) >= opts.max_states {\0a    |                ^\0a"
@.str18 = private constant [10 x i8] c"state cap "
@.str19 = private constant [391 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:203:77\0a    |\0a203 |                 mc_add(states, parent, depth, succs, expanded, index, s, k, -1, 0)\0a    |                                                                             ^\0a"
@.str20 = private constant [106 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:218:9\0a    |\0a218 |         for t in nx {\0a    |         ^"
@.str21 = private constant [0 x i8] c""
@.str22 = private constant [253 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:224:27\0a    |\0a224 |                 } else if d >= opts.max_depth {\0a    |                           ^\0a"
@.str23 = private constant [264 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:230:27\0a    |\0a230 |                 } else if len(states) >= opts.max_states {\0a    |                           ^\0a"
@.str24 = private constant [10 x i8] c"state cap "
@.str25 = private constant [114 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 9 of `mc_add` expects `i64`, but the Dyn value is "
@.str26 = private constant [268 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:234:90\0a    |\0a234 |                     let j2 = mc_add(states, parent, depth, succs, expanded, index, t, k, head, d + 1)\0a    |                                                                                          ^"
@.str27 = private constant [429 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:234:96\0a    |\0a234 |                     let j2 = mc_add(states, parent, depth, succs, expanded, index, t, k, head, d + 1)\0a    |                                                                                                ^\0a"
@.str28 = private constant [432 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a   --> docs/reference/snippets/verification_19.ax:234:96\0a    |\0a234 |                     let j2 = mc_add(states, parent, depth, succs, expanded, index, t, k, head, d + 1)\0a    |                                                                                                ^\0a"
@.str29 = private constant [115 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 10 of `mc_add` expects `i64`, but the Dyn value is "
@.str30 = private constant [274 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:234:96\0a    |\0a234 |                     let j2 = mc_add(states, parent, depth, succs, expanded, index, t, k, head, d + 1)\0a    |                                                                                                ^"
@.str31 = private constant [309 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:236:24\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                        ^\0a"
@.str32 = private constant [312 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a   --> docs/reference/snippets/verification_19.ax:236:24\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                        ^\0a"
@.str33 = private constant [256 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:236:24\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                        ^\0a"
@.str34 = private constant [332 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:236:47\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                                               ^\0a"
@.str35 = private constant [335 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a   --> docs/reference/snippets/verification_19.ax:236:47\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                                               ^\0a"
@.str36 = private constant [154 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:236:24\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                        ^"
@.str37 = private constant [154 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:236:24\0a    |\0a236 |                     if d + 1 > maxd { maxd := d + 1 }\0a    |                        ^"
@.str38 = private constant [124 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:222:20\0a    |\0a222 |                 if j >= 0 {\0a    |                    ^"
@.str39 = private constant [124 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:222:20\0a    |\0a222 |                 if j >= 0 {\0a    |                    ^"
@.str40 = private constant [124 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:222:20\0a    |\0a222 |                 if j >= 0 {\0a    |                    ^"
@.str41 = private constant [124 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:222:20\0a    |\0a222 |                 if j >= 0 {\0a    |                    ^"
@.str42 = private constant [135 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:220:25\0a    |\0a220 |                 let k = to_str(t)\0a    |                         ^"
@.str43 = private constant [135 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:220:25\0a    |\0a220 |                 let k = to_str(t)\0a    |                         ^"
@.str44 = private constant [135 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:220:25\0a    |\0a220 |                 let k = to_str(t)\0a    |                         ^"
@.str45 = private constant [135 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:220:25\0a    |\0a220 |                 let k = to_str(t)\0a    |                         ^"
@.str46 = private constant [120 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:219:16\0a    |\0a219 |             if stop == \22\22 {\0a    |                ^"
@.str47 = private constant [120 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:219:16\0a    |\0a219 |             if stop == \22\22 {\0a    |                ^"
@.str48 = private constant [120 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:219:16\0a    |\0a219 |             if stop == \22\22 {\0a    |                ^"
@.str49 = private constant [120 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:219:16\0a    |\0a219 |             if stop == \22\22 {\0a    |                ^"
@.str50 = private constant [0 x i8] c""
@.str51 = private constant [248 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:208:25\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |                         ^\0a"
@.str52 = private constant [240 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:209:12\0a    |\0a209 |         if opts.max_ms > 0 && head % 256 == 255 {\0a    |            ^\0a"
@.str53 = private constant [315 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a   --> docs/reference/snippets/verification_19.ax:209:31\0a    |\0a209 |         if opts.max_ms > 0 && head % 256 == 255 {\0a    |                               ^\0a"
@.str54 = private constant [332 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:210:16\0a    |\0a210 |             if mono_ms() - t0 > opts.max_ms { stop := \22time cap ${opts.max_ms} ms\22 }\0a    |                ^\0a"
@.str55 = private constant [279 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:210:16\0a    |\0a210 |             if mono_ms() - t0 > opts.max_ms { stop := \22time cap ${opts.max_ms} ms\22 }\0a    |                ^\0a"
@.str56 = private constant [9 x i8] c"time cap "
@.str57 = private constant [3 x i8] c" ms"
@.str58 = private constant [0 x i8] c""
@.str59 = private constant [127 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:213:17\0a    |\0a213 |         let s = get(states, head)\0a    |                 ^"
@.str60 = private constant [126 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:214:17\0a    |\0a214 |         let d = get(depth, head)\0a    |                 ^"
@.str61 = private constant [132 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:216:20\0a    |\0a216 |         let mine = get(succs, head)\0a    |                    ^"
@.str62 = private constant [106 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:218:9\0a    |\0a218 |         for t in nx {\0a    |         ^"
@.str63 = private constant [106 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:218:9\0a    |\0a218 |         for t in nx {\0a    |         ^"
@.str64 = private constant [106 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:218:9\0a    |\0a218 |         for t in nx {\0a    |         ^"
@.str65 = private constant [273 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:240:17\0a    |\0a240 |         head := head + 1\0a    |                 ^\0a"
@.str66 = private constant [276 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a   --> docs/reference/snippets/verification_19.ax:240:17\0a    |\0a240 |         head := head + 1\0a    |                 ^\0a"
@.str67 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str68 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str69 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str70 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str71 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str72 = private constant [161 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:300:12\0a    |\0a300 |         if get(expanded, i) == 1 && len(get(succs, i)) == 0 { bad := i }\0a    |            ^"
@.str73 = private constant [190 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:300:41\0a    |\0a300 |         if get(expanded, i) == 1 && len(get(succs, i)) == 0 { bad := i }\0a    |                                         ^"
@.str74 = private constant [264 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:301:14\0a    |\0a301 |         i := i + 1\0a    |              ^\0a"
@.str75 = private constant [149 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:286:17\0a    |\0a286 |         if pred(get(states, i)) { 0 } else { bad := i }\0a    |                 ^"
@.str76 = private constant [264 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:287:14\0a    |\0a287 |         i := i + 1\0a    |              ^\0a"
@.str77 = private constant [98 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:474:5\0a    |\0a474 |     for x in rs {\0a    |     ^"
@.str78 = private constant [10 x i8] c"\08\01McResult"
@.str79 = private constant [114 x i8] c"error: type mismatch at the dynamic-to-typed boundary: `let r: McResult` expects `McResult`, but the Dyn value is "
@.str80 = private constant [131 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:475:27\0a    |\0a475 |         let r: McResult = x\0a    |                           ^"
@.str81 = private constant [8 x i8] c"VIOLATED"
@.str82 = private constant [278 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:478:20\0a    |\0a478 |             bad := bad + 1\0a    |                    ^\0a"
@.str83 = private constant [282 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:485:16\0a    |\0a485 |             if r.loop_at >= 0 { print(\22  (step ${len(r.trace) - 1} -> ${r.loop_at})\22) }\0a    |                ^\0a"
@.str84 = private constant [8 x i8] c"  (step "
@.str85 = private constant [358 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:485:39\0a    |\0a485 |             if r.loop_at >= 0 { print(\22  (step ${len(r.trace) - 1} -> ${r.loop_at})\22) }\0a    |                                       ^\0a"
@.str86 = private constant [4 x i8] c" -> "
@.str87 = private constant [1 x i8] c")"
@.str88 = private constant [120 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:480:13\0a    |\0a480 |             for s in r.trace {\0a    |             ^"
@.str89 = private constant [16 x i8] c"  <- loop target"
@.str90 = private constant [0 x i8] c""
@.str91 = private constant [2 x i8] c"  "
@.str92 = private constant [2 x i8] c": "
@.str93 = private constant [280 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:483:22\0a    |\0a483 |                 i := i + 1\0a    |                      ^\0a"
@.str94 = private constant [2 x i8] c"St"
@.str95 = private constant [125 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 2 of `mc_check` expects `fn(Dyn)->Dyn`, but the Dyn value is "
@.str96 = private constant [208 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:546:37\0a    |\0a546 |     let results = mc_check([start], next, [[\22mutual_exclusion\22, mutual_exclusion]], mc_opts())\0a    |                                     ^"
@.str97 = private constant [16 x i8] c"mutual_exclusion"
@.str98 = private constant [121 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:175:14\0a    |\0a175 |         push(get(index, k), i)\0a    |              ^"
@.str99 = private constant [99 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:252:5\0a    |\0a252 |     while j >= 0 {\0a    |     ^"
@.str100 = private constant [99 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:252:5\0a    |\0a252 |     while j >= 0 {\0a    |     ^"
@.str101 = private constant [271 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:257:14\0a    |\0a257 |     var k := len(rev) - 1\0a    |              ^\0a"
@.str102 = private constant [99 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:258:5\0a    |\0a258 |     while k >= 0 {\0a    |     ^"
@.str103 = private constant [99 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:258:5\0a    |\0a258 |     while k >= 0 {\0a    |     ^"
@.str104 = private constant [193 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:277:8\0a    |\0a277 |     if get(g, 5) == \22\22 { mc_res(g, prop, \22HOLDS\22, list(), -1) } else { mc_res(g, prop, \22BOUND\22, list(), -1) }\0a    |        ^"
@.str105 = private constant [0 x i8] c""
@.str106 = private constant [5 x i8] c"HOLDS"
@.str107 = private constant [400 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:277:59\0a    |\0a277 |     if get(g, 5) == \22\22 { mc_res(g, prop, \22HOLDS\22, list(), -1) } else { mc_res(g, prop, \22BOUND\22, list(), -1) }\0a    |                                                           ^\0a"
@.str108 = private constant [5 x i8] c"BOUND"
@.str109 = private constant [447 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:277:105\0a    |\0a277 |     if get(g, 5) == \22\22 { mc_res(g, prop, \22HOLDS\22, list(), -1) } else { mc_res(g, prop, \22BOUND\22, list(), -1) }\0a    |                                                                                                         ^\0a"
@.str110 = private constant [269 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:158:18\0a    |\0a158 |     var found := -1\0a    |                  ^\0a"
@.str111 = private constant [127 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:160:18\0a    |\0a160 |         for i in get(index, k) {\0a    |                  ^"
@.str112 = private constant [121 x i8] c"error: type mismatch at the dynamic-to-typed boundary: the return value of `mc_find` expects `i64`, but the Dyn value is "
@.str113 = private constant [90 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:164:5\0a    |\0a164 |     found\0a    |     ^"
@.str114 = private constant [0 x i8] c""
@.str115 = private constant [252 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:196:17\0a    |\0a196 |     let t0 = if opts.max_ms > 0 { mono_ms() } else { 0 }\0a    |                 ^\0a"
@.str116 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str117 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str118 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str119 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:208:5\0a    |\0a208 |     while stop == \22\22 && head < len(states) {\0a    |     ^"
@.str120 = private constant [0 x i8] c""
@.str121 = private constant [10 x i8] c"depth cap "
@.str122 = private constant [119 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:295:17\0a    |\0a295 |     let succs = get(g, 3)\0a    |                 ^"
@.str123 = private constant [125 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:296:20\0a    |\0a296 |     let expanded = get(g, 4)\0a    |                    ^"
@.str124 = private constant [265 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:297:16\0a    |\0a297 |     var bad := -1\0a    |                ^\0a"
@.str125 = private constant [118 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:299:5\0a    |\0a299 |     while bad < 0 && i < len(succs) {\0a    |     ^"
@.str126 = private constant [118 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:299:5\0a    |\0a299 |     while bad < 0 && i < len(succs) {\0a    |     ^"
@.str127 = private constant [8 x i8] c"deadlock"
@.str128 = private constant [8 x i8] c"VIOLATED"
@.str129 = private constant [115 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 2 of `mc_path` expects `i64`, but the Dyn value is "
@.str130 = private constant [248 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:303:64\0a    |\0a303 |     if bad >= 0 { mc_res(g, \22deadlock\22, \22VIOLATED\22, mc_path(g, bad), -1) } else { mc_clean(g, \22deadlock\22) }\0a    |                                                                ^"
@.str131 = private constant [409 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:303:70\0a    |\0a303 |     if bad >= 0 { mc_res(g, \22deadlock\22, \22VIOLATED\22, mc_path(g, bad), -1) } else { mc_clean(g, \22deadlock\22) }\0a    |                                                                      ^\0a"
@.str132 = private constant [8 x i8] c"deadlock"
@.str133 = private constant [121 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:282:18\0a    |\0a282 |     let states = get(g, 0)\0a    |                  ^"
@.str134 = private constant [265 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:283:16\0a    |\0a283 |     var bad := -1\0a    |                ^\0a"
@.str135 = private constant [119 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:285:5\0a    |\0a285 |     while bad < 0 && i < len(states) {\0a    |     ^"
@.str136 = private constant [119 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:285:5\0a    |\0a285 |     while bad < 0 && i < len(states) {\0a    |     ^"
@.str137 = private constant [8 x i8] c"VIOLATED"
@.str138 = private constant [230 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:289:58\0a    |\0a289 |     if bad >= 0 { mc_res(g, name, \22VIOLATED\22, mc_path(g, bad), -1) } else { mc_clean(g, name) }\0a    |                                                          ^"
@.str139 = private constant [391 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:289:64\0a    |\0a289 |     if bad >= 0 { mc_res(g, name, \22VIOLATED\22, mc_path(g, bad), -1) } else { mc_clean(g, name) }\0a    |                                                                ^\0a"
@.str140 = private constant [5 x i8] c"HOLDS"
@.str141 = private constant [6 x i8] c"HOLDS "
@.str142 = private constant [2 x i8] c" ("
@.str143 = private constant [15 x i8] c" states, depth "
@.str144 = private constant [12 x i8] c", exhausted)"
@.str145 = private constant [8 x i8] c"VIOLATED"
@.str146 = private constant [281 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a   --> docs/reference/snippets/verification_19.ax:465:17\0a    |\0a465 |         let d = len(r.trace) - 1\0a    |                 ^\0a"
@.str147 = private constant [341 x i8] c"error: `<`/`<=`/`>`/`>=` on a compound value is not defined - ordering is a future session (ADR-0151)\0a   --> docs/reference/snippets/verification_19.ax:466:12\0a    |\0a466 |         if r.loop_at >= 0 { \22VIOLATED ${r.property}: lasso of ${len(r.trace)} states, loops back to step ${r.loop_at} (${r.states} states explored)\22 }\0a    |            ^\0a"
@.str148 = private constant [9 x i8] c"VIOLATED "
@.str149 = private constant [11 x i8] c": lasso of "
@.str150 = private constant [28 x i8] c" states, loops back to step "
@.str151 = private constant [2 x i8] c" ("
@.str152 = private constant [17 x i8] c" states explored)"
@.str153 = private constant [9 x i8] c"VIOLATED "
@.str154 = private constant [10 x i8] c" at depth "
@.str155 = private constant [2 x i8] c" ("
@.str156 = private constant [17 x i8] c" states explored)"
@.str157 = private constant [6 x i8] c"BOUND "
@.str158 = private constant [2 x i8] c": "
@.str159 = private constant [6 x i8] c" hit ("
@.str160 = private constant [15 x i8] c" states, depth "
@.str161 = private constant [30 x i8] c") - not exhausted, not a proof"
@.str162 = private constant [6 x i8] c"McOpts"
@.str163 = private constant [128 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:267:14\0a    |\0a267 |     mc_chain(get(g, 0), get(g, 1), i)\0a    |              ^"
@.str164 = private constant [139 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:267:25\0a    |\0a267 |     mc_chain(get(g, 0), get(g, 1), i)\0a    |                         ^"
@.str165 = private constant [123 x i8] c"error: type mismatch at the dynamic-to-typed boundary: the return value of `mc_report` expects `i64`, but the Dyn value is "
@.str166 = private constant [88 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:488:5\0a    |\0a488 |     bad\0a    |     ^"
@.str167 = private constant [119 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:271:17\0a    |\0a271 |     let bound = get(g, 5)\0a    |                 ^"
@.str168 = private constant [257 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:272:60\0a    |\0a272 |     McResult(property: prop, verdict: verdict, states: len(get(g, 0)), depth: get(g, 6), trace: trace, loop_at: loop_at,\0a    |                                                            ^"
@.str169 = private constant [8 x i8] c"McResult"
@.str170 = private constant [276 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:272:79\0a    |\0a272 |     McResult(property: prop, verdict: verdict, states: len(get(g, 0)), depth: get(g, 6), trace: trace, loop_at: loop_at,\0a    |                                                                               ^"
@.str171 = private constant [119 x i8] c"error: type mismatch at the dynamic-to-typed boundary: field `depth` of `McResult` expects `i64`, but the Dyn value is "
@.str172 = private constant [276 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:272:79\0a    |\0a272 |     McResult(property: prop, verdict: verdict, states: len(get(g, 0)), depth: get(g, 6), trace: trace, loop_at: loop_at,\0a    |                                                                               ^"
@.str173 = private constant [5 x i8] c"BOUND"
@.str174 = private constant [0 x i8] c""
@.str175 = private constant [120 x i8] c"error: type mismatch at the dynamic-to-typed boundary: field `reason` of `McResult` expects `Str`, but the Dyn value is "
@.str176 = private constant [157 x i8] c"\0a   --> docs/reference/snippets/verification_19.ax:273:20\0a    |\0a273 |         reason: if verdict == \22BOUND\22 { bound } else { \22\22 })\0a    |                    ^"
@.str177 = private constant [2 x i8] c"St"
@.str178 = private constant [2 x i8] c"St"
@.str179 = private constant [9 x i8] c"libc.so.6"
@.str180 = private constant [45 x i8] c"std/time: REFUSE \e2\80\94 dlopen(libc.so.6) failed"
@.str181 = private constant [13 x i8] c"clock_gettime"
@.str182 = private constant [43 x i8] c"std/time: REFUSE \e2\80\94 clock_gettime() failed"
@.str183 = private constant [278 x i8] c"error: integer overflow in `*` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> docs/reference/snippets/verification_19.ax:47:13\0a   |\0a47 |             sec * 1_000_000_000 + nsec\0a   |             ^\0a"
@.str184 = private constant [278 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a  --> docs/reference/snippets/verification_19.ax:47:13\0a   |\0a47 |             sec * 1_000_000_000 + nsec\0a   |             ^\0a"
declare i64 @ax_str_new(i64, i64)
declare i64 @ax_concat(i64, i64)
declare i64 @ax_len(i64) memory(read) nounwind willreturn
declare i64 @ax_char_at(i64, i64)
declare i64 @ax_ord(i64) memory(read) nounwind willreturn
declare i64 @ax_substr(i64, i64, i64)
declare i64 @ax_chr(i64)
declare i64 @ax_str_to_int(i64) memory(read) nounwind willreturn
declare i64 @ax_int_to_str(i64)
declare i64 @ax_eq(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_ne(i64, i64) memory(read) nounwind willreturn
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
declare i64 @ax_push(i64, i64)
declare i64 @ax_get(i64, i64)
declare i64 @ax_get_p(i64, i64, i64, i64)
declare i64 @ax_index_at_p(i64, i64, i64, i64)
declare i64 @ax_read_file_p(i64, i64, i64)
declare i64 @ax_getor(i64, i64, i64)
declare i64 @ax_match_die(i64, i64, i64)
declare i64 @ax_cast_tag(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_tup(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_nom(i64, i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_die(i64, i64, i64, i64, i64)
declare i64 @ax_index_at(i64, i64)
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
declare i64 @ax_field(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_field_chk(i64, i64)
declare i64 @ax_set(i64, i64, i64)
declare i64 @ax_make_closure(i64, i64, i64)
declare i64 @ax_closure_chk(i64, i64)
declare i64 @ax_cap_dead(i64)
declare i64 @ax_closure_fn(i64)
declare i64 @ax_closure_cap(i64, i64)
declare i64 @ax_closure_set(i64, i64, i64)
declare i64 @ax_eff_push(i64)
declare i64 @ax_eff_clause(i64, i64, i64)
declare i64 @ax_eff_pop()
declare i64 @ax_eff_perform(i64, i64, i64, i64, i64)
declare i64 @ax_eff_try_run(i64, i64, i64, i64, i64, i64)
declare i64 @ax_eff_with_run(i64, i64, i64, i64, i64, i64)
declare i64 @ax_eff_resume(i64)
declare i64 @ax_eff_perform_directed(i64, i64, i64, i64, i64, i64)
declare i64 @ax_ms_frame(i64, i64, i64, i64)
declare i64 @ax_ms_start(i64)
declare i64 @ax_ms_perform(i64)
declare i64 @ax_ms_resume(i64, i64)
declare i64 @ax_ms_perform_op(i64, i64, i64, i64, i64)
declare i64 @ax_ms_frop(i64)
declare i64 @ax_ms_frontier(i64)
declare i64 @ax_read_file(i64)
declare i64 @ax_read_line()
declare i64 @ax_read_n(i64, i64)
declare i64 @ax_print(i64)
declare i64 @ax_display(i64)
declare i64 @ax_eprint(i64)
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
define i64 @ax_fadd_bits(i64 %a, i64 %b) {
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
define i64 @ax_fsub_bits(i64 %a, i64 %b) {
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
define i64 @ax_fmul_bits(i64 %a, i64 %b) {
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
define i64 @ax_fdiv_bits(i64 %a, i64 %b) {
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
define i64 @ax_flt_bits(i64 %a, i64 %b) {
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
define i64 @ax_fle_bits(i64 %a, i64 %b) {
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
define i64 @ax_feq_bits(i64 %a, i64 %b) {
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
define i64 @ax_ftoi_bits(i64 %a) {
  %ua = ashr i64 %a, 1
  %da = bitcast i64 %ua to double
  %i = fptosi double %da to i64
  %s = shl i64 %i, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_itof_bits(i64 %a) {
  %ua = ashr i64 %a, 1
  %d = sitofp i64 %ua to double
  %rb = bitcast double %d to i64
  %s = shl i64 %rb, 1
  %f = or i64 %s, 1
  ret i64 %f
}
declare i64 @ax_boxf(double) nounwind nosync willreturn memory(inaccessiblemem: readwrite, argmem: read)
declare double @ax_unboxf(i64) memory(read) nounwind willreturn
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
define i64 @ax_$loop$mc_chain$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%j.a = alloca i64
store i64 %p0, i64* %j.a
%rev.a = alloca i64
store i64 %p1, i64* %rev.a
%parent.a = alloca i64
store i64 %p2, i64* %parent.a
%states.a = alloca i64
store i64 %p3, i64* %states.a
%t0 = load i64, i64* %j.a
%t2 = and i64 %t0, 1
%t3 = trunc i64 %t2 to i1
br i1 %t3, label %gfx1, label %gdy1
gfx1:
%t4 = icmp sge i64 %t0, 1
%t5 = zext i1 %t4 to i64
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
br label %gfe1
gfe1:
br label %gj1
gdy1:
%t8 = call i64 @ax_arith_ok(i64 5, i64 %t0, i64 1)
%t9 = icmp eq i64 %t8, 1
br i1 %t9, label %axdtrap10, label %axdok10
axdtrap10:
%t11 = getelementptr [208 x i8], [208 x i8]* @.str0, i64 0, i64 0
%t12 = ptrtoint i8* %t11 to i64
%t13 = call i64 @ax_str_new(i64 %t12, i64 208)
%t14 = call i64 @ax_cap_dead(i64 %t13)
unreachable
axdok10:
%t15 = call i64 @ax_ord_ge(i64 %t0, i64 1)
br label %gde1
gde1:
br label %gj1
gj1:
%t16 = phi i64 [ %t7, %gfe1 ], [ %t15, %gde1 ]
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %rev.a
%t20 = load i64, i64* %states.a
%t21 = load i64, i64* %j.a
%t22 = call i64 @ax_get_p(i64 %t20, i64 %t21, i64 ptrtoint ([143 x i8]* @.str1 to i64), i64 287)
%t23 = call i64 @ax_push(i64 %t19, i64 %t22)
%rev.s24 = alloca i64
store i64 %t23, i64* %rev.s24
%t25 = load i64, i64* %parent.a
%t26 = load i64, i64* %j.a
%t27 = call i64 @ax_get_p(i64 %t25, i64 %t26, i64 ptrtoint ([118 x i8]* @.str2 to i64), i64 237)
%j.s28 = alloca i64
store i64 %t27, i64* %j.s28
%$ld$1.s29 = alloca i64
store i64 1, i64* %$ld$1.s29
%t30 = load i64, i64* %j.s28
%t31 = load i64, i64* %rev.s24
%t32 = load i64, i64* %parent.a
%t33 = load i64, i64* %states.a
%t34 = call i64 @ax_$loop$mc_chain$1(i64 %t30, i64 %t31, i64 %t32, i64 %t33)
store i64 %t34, i64* %res18
br label %end18
else18:
%t35 = call i64 @ax_list()
%t36 = load i64, i64* %j.a
%t37 = call i64 @ax_push(i64 %t35, i64 %t36)
%t38 = load i64, i64* %rev.a
%t39 = call i64 @ax_push(i64 %t37, i64 %t38)
store i64 %t39, i64* %res18
br label %end18
end18:
%t40 = load i64, i64* %res18
ret i64 %t40
}
define i64 @ax_$loop$mc_chain$2(i64 %p0, i64 %p1, i64 %p2) {
entry:
%k.a = alloca i64
store i64 %p0, i64* %k.a
%out.a = alloca i64
store i64 %p1, i64* %out.a
%rev.a = alloca i64
store i64 %p2, i64* %rev.a
%t0 = load i64, i64* %k.a
%t1 = icmp sge i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %out.a
%t8 = load i64, i64* %rev.a
%t9 = load i64, i64* %k.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([140 x i8]* @.str3 to i64), i64 281)
%t11 = call i64 @ax_push(i64 %t7, i64 %t10)
%out.s12 = alloca i64
store i64 %t11, i64* %out.s12
%t13 = load i64, i64* %k.a
%t14 = add i64 3, -1
%t15 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t13, i64 %t14)
%t16 = extractvalue {i64, i1} %t15, 0
%t17 = extractvalue {i64, i1} %t15, 1
br i1 %t17, label %axtrap18, label %axok18
axtrap18:
%t19 = getelementptr [264 x i8], [264 x i8]* @.str4, i64 0, i64 0
%t20 = ptrtoint i8* %t19 to i64
%t21 = call i64 @ax_str_new(i64 %t20, i64 264)
%t22 = call i64 @ax_cap_dead(i64 %t21)
unreachable
axok18:
%k.s23 = alloca i64
store i64 %t16, i64* %k.s23
%$ld$2.s24 = alloca i64
store i64 1, i64* %$ld$2.s24
%t25 = load i64, i64* %k.s23
%t26 = load i64, i64* %out.s12
%t27 = load i64, i64* %rev.a
%t28 = call i64 @ax_$loop$mc_chain$2(i64 %t25, i64 %t26, i64 %t27)
store i64 %t28, i64* %res6
br label %end6
else6:
%t29 = call i64 @ax_list()
%t30 = load i64, i64* %k.a
%t31 = call i64 @ax_push(i64 %t29, i64 %t30)
%t32 = load i64, i64* %out.a
%t33 = call i64 @ax_push(i64 %t31, i64 %t32)
store i64 %t33, i64* %res6
br label %end6
end6:
%t34 = load i64, i64* %res6
ret i64 %t34
}
define i64 @ax_$loop$mc_check_g$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5) {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%$xs$1.a = alloca i64
store i64 %p2, i64* %$xs$1.a
%out.a = alloca i64
store i64 %p3, i64* %out.a
%g.a = alloca i64
store i64 %p4, i64* %g.a
%invs.a = alloca i64
store i64 %p5, i64* %invs.a
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %$xs$1.a
%t9 = load i64, i64* %$i$1.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([100 x i8]* @.str5 to i64), i64 201)
%p.s11 = alloca i64
store i64 %t10, i64* %p.s11
%t12 = load i64, i64* %p.s11
%t13 = call i64 @ax_get_p(i64 %t12, i64 3, i64 ptrtoint ([155 x i8]* @.str6 to i64), i64 311)
%pred.s14 = alloca i64
store i64 %t13, i64* %pred.s14
%t15 = load i64, i64* %out.a
%t16 = load i64, i64* %g.a
%t17 = load i64, i64* %p.s11
%t18 = call i64 @ax_get_p(i64 %t17, i64 1, i64 ptrtoint ([177 x i8]* @.str7 to i64), i64 355)
%t19 = call i64 @ax_cast_tag(i64 %t18, i64 3)
%t20 = icmp ne i64 %t19, 1
br i1 %t20, label %castok21, label %castbad21
castbad21:
%t22 = call i64 @ax_cast_die(i64 %t18, i64 ptrtoint ([120 x i8]* @.str8 to i64), i64 241, i64 ptrtoint ([177 x i8]* @.str9 to i64), i64 355)
unreachable
castok21:
%t23 = load i64, i64* %pred.s14
%t24 = call i64 @ax_cast_tag(i64 %t23, i64 11)
%t25 = icmp ne i64 %t24, 1
br i1 %t25, label %castok26, label %castbad26
castbad26:
%t27 = call i64 @ax_cast_die(i64 %t23, i64 ptrtoint ([130 x i8]* @.str10 to i64), i64 261, i64 ptrtoint ([188 x i8]* @.str11 to i64), i64 377)
unreachable
castok26:
%t28 = call i64 @ax_mc_judge_inv(i64 %t16, i64 %t18, i64 %t23)
%t29 = call i64 @ax_push(i64 %t15, i64 %t28)
%out.s30 = alloca i64
store i64 %t29, i64* %out.s30
%$ld$1.s31 = alloca i64
store i64 1, i64* %$ld$1.s31
%t32 = load i64, i64* %$i$1.a
%t33 = add i64 %t32, 2
%t34 = load i64, i64* %$b$1.a
%t35 = load i64, i64* %$xs$1.a
%t36 = load i64, i64* %out.s30
%t37 = load i64, i64* %g.a
%t38 = load i64, i64* %invs.a
%t39 = call i64 @ax_$loop$mc_check_g$1(i64 %t33, i64 %t34, i64 %t35, i64 %t36, i64 %t37, i64 %t38)
store i64 %t39, i64* %res7
br label %end7
else7:
%t40 = load i64, i64* %out.a
store i64 %t40, i64* %res7
br label %end7
end7:
%t41 = load i64, i64* %res7
ret i64 %t41
}
define i64 @ax_$loop$mc_find$3(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7) {
entry:
%$i$3.a = alloca i64
store i64 %p0, i64* %$i$3.a
%$b$3.a = alloca i64
store i64 %p1, i64* %$b$3.a
%$xs$3.a = alloca i64
store i64 %p2, i64* %$xs$3.a
%found.a = alloca i64
store i64 %p3, i64* %found.a
%g_states.a = alloca i64
store i64 %p4, i64* %g_states.a
%index.a = alloca i64
store i64 %p5, i64* %index.a
%k.a = alloca i64
store i64 %p6, i64* %k.a
%s.a = alloca i64
store i64 %p7, i64* %s.a
%t0 = load i64, i64* %$i$3.a
%t1 = load i64, i64* %$b$3.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %$xs$3.a
%t9 = load i64, i64* %$i$3.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([117 x i8]* @.str12 to i64), i64 235)
%i.s11 = alloca i64
store i64 %t10, i64* %i.s11
%t12 = load i64, i64* %found.a
%t14 = and i64 %t12, 1
%t15 = trunc i64 %t14 to i1
br i1 %t15, label %gfx13, label %gdy13
gfx13:
%t16 = icmp slt i64 %t12, 1
%t17 = zext i1 %t16 to i64
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
br label %gfe13
gfe13:
br label %gj13
gdy13:
%t20 = call i64 @ax_arith_ok(i64 5, i64 %t12, i64 1)
%t21 = icmp eq i64 %t20, 1
br i1 %t21, label %axdtrap22, label %axdok22
axdtrap22:
%t23 = getelementptr [259 x i8], [259 x i8]* @.str13, i64 0, i64 0
%t24 = ptrtoint i8* %t23 to i64
%t25 = call i64 @ax_str_new(i64 %t24, i64 259)
%t26 = call i64 @ax_cap_dead(i64 %t25)
unreachable
axdok22:
%t27 = call i64 @ax_ord_lt(i64 %t12, i64 1)
br label %gde13
gde13:
br label %gj13
gj13:
%t28 = phi i64 [ %t19, %gfe13 ], [ %t27, %gde13 ]
%lres29 = alloca i64
%t30 = icmp ne i64 %t28, 1
br i1 %t30, label %lb29, label %lsc29
lb29:
%t31 = load i64, i64* %g_states.a
%t32 = load i64, i64* %i.s11
%t33 = call i64 @ax_get_p(i64 %t31, i64 %t32, i64 ptrtoint ([170 x i8]* @.str14 to i64), i64 341)
%t34 = load i64, i64* %s.a
%t35 = call i64 @ax_eq(i64 %t33, i64 %t34)
%t36 = icmp ne i64 %t35, 1
%t37 = zext i1 %t36 to i64
%t38 = shl i64 %t37, 1
%t39 = or i64 %t38, 1
store i64 %t39, i64* %lres29
br label %lend29
lsc29:
store i64 1, i64* %lres29
br label %lend29
lend29:
%t40 = load i64, i64* %lres29
%t41 = icmp ne i64 %t40, 1
%res42 = alloca i64
br i1 %t41, label %then42, label %else42
then42:
%t43 = load i64, i64* %i.s11
%found.s44 = alloca i64
store i64 %t43, i64* %found.s44
%$pd$5.s45 = alloca i64
store i64 1, i64* %$pd$5.s45
%t46 = load i64, i64* %found.s44
%found.s47 = alloca i64
store i64 %t46, i64* %found.s47
%$pd$4.s48 = alloca i64
store i64 1, i64* %$pd$4.s48
%t49 = load i64, i64* %found.s47
store i64 %t49, i64* %res42
br label %end42
else42:
%$pd$6.s50 = alloca i64
store i64 1, i64* %$pd$6.s50
%t51 = load i64, i64* %found.a
store i64 %t51, i64* %res42
br label %end42
end42:
%t52 = load i64, i64* %res42
%found.s53 = alloca i64
store i64 %t52, i64* %found.s53
%t54 = load i64, i64* %$i$3.a
%t55 = add i64 %t54, 2
%t56 = load i64, i64* %$b$3.a
%t57 = load i64, i64* %$xs$3.a
%t58 = load i64, i64* %found.s53
%t59 = load i64, i64* %g_states.a
%t60 = load i64, i64* %index.a
%t61 = load i64, i64* %k.a
%t62 = load i64, i64* %s.a
%t63 = call i64 @ax_$loop$mc_find$3(i64 %t55, i64 %t56, i64 %t57, i64 %t58, i64 %t59, i64 %t60, i64 %t61, i64 %t62)
store i64 %t63, i64* %res7
br label %end7
else7:
%t64 = load i64, i64* %found.a
store i64 %t64, i64* %res7
br label %end7
end7:
%t65 = load i64, i64* %res7
ret i64 %t65
}
define i64 @ax_$loop$mc_graph$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7, i64 %p8, i64 %p9, i64 %p10, i64 %p11) {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%$xs$1.a = alloca i64
store i64 %p2, i64* %$xs$1.a
%stop.a = alloca i64
store i64 %p3, i64* %stop.a
%depth.a = alloca i64
store i64 %p4, i64* %depth.a
%expanded.a = alloca i64
store i64 %p5, i64* %expanded.a
%index.a = alloca i64
store i64 %p6, i64* %index.a
%inits.a = alloca i64
store i64 %p7, i64* %inits.a
%opts.a = alloca i64
store i64 %p8, i64* %opts.a
%parent.a = alloca i64
store i64 %p9, i64* %parent.a
%states.a = alloca i64
store i64 %p10, i64* %states.a
%succs.a = alloca i64
store i64 %p11, i64* %succs.a
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %$xs$1.a
%t9 = load i64, i64* %$i$1.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([101 x i8]* @.str15 to i64), i64 203)
%s.s11 = alloca i64
store i64 %t10, i64* %s.s11
%t12 = load i64, i64* %s.s11
%t13 = call i64 @ax_to_str(i64 %t12)
%k.s14 = alloca i64
store i64 %t13, i64* %k.s14
%t15 = load i64, i64* %stop.a
%t16 = getelementptr [0 x i8], [0 x i8]* @.str16, i64 0, i64 0
%t17 = ptrtoint i8* %t16 to i64
%t18 = call i64 @ax_str_new(i64 %t17, i64 0)
%t19 = call i64 @ax_eq(i64 %t15, i64 %t18)
%lres20 = alloca i64
%t21 = icmp ne i64 %t19, 1
br i1 %t21, label %lb20, label %lsc20
lb20:
%t22 = load i64, i64* %states.a
%t23 = load i64, i64* %index.a
%t24 = load i64, i64* %s.s11
%t25 = load i64, i64* %k.s14
%t26 = call i64 @ax_mc_find(i64 %t22, i64 %t23, i64 %t24, i64 %t25)
%t27 = icmp slt i64 %t26, 1
%t28 = zext i1 %t27 to i64
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
%t32 = zext i1 %t31 to i64
%t33 = shl i64 %t32, 1
%t34 = or i64 %t33, 1
store i64 %t34, i64* %lres20
br label %lend20
lsc20:
store i64 1, i64* %lres20
br label %lend20
lend20:
%t35 = load i64, i64* %lres20
%t36 = icmp ne i64 %t35, 1
%res37 = alloca i64
br i1 %t36, label %then37, label %else37
then37:
%t38 = load i64, i64* %states.a
%t39 = call i64 @ax_len(i64 %t38)
%t40 = load i64, i64* %opts.a
%t41 = call i64 @ax_field_chk(i64 %t40, i64 1)
%t43 = and i64 %t39, %t41
%t44 = trunc i64 %t43 to i1
br i1 %t44, label %gfx42, label %gdy42
gfx42:
%t45 = icmp sge i64 %t39, %t41
%t46 = zext i1 %t45 to i64
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
br label %gfe42
gfe42:
br label %gj42
gdy42:
%t49 = call i64 @ax_arith_ok(i64 5, i64 %t39, i64 %t41)
%t50 = icmp eq i64 %t49, 1
br i1 %t50, label %axdtrap51, label %axdok51
axdtrap51:
%t52 = getelementptr [242 x i8], [242 x i8]* @.str17, i64 0, i64 0
%t53 = ptrtoint i8* %t52 to i64
%t54 = call i64 @ax_str_new(i64 %t53, i64 242)
%t55 = call i64 @ax_cap_dead(i64 %t54)
unreachable
axdok51:
%t56 = call i64 @ax_ord_ge(i64 %t39, i64 %t41)
br label %gde42
gde42:
br label %gj42
gj42:
%t57 = phi i64 [ %t48, %gfe42 ], [ %t56, %gde42 ]
%t58 = icmp ne i64 %t57, 1
%res59 = alloca i64
br i1 %t58, label %then59, label %else59
then59:
%t60 = getelementptr [10 x i8], [10 x i8]* @.str18, i64 0, i64 0
%t61 = ptrtoint i8* %t60 to i64
%t62 = call i64 @ax_str_new(i64 %t61, i64 10)
%t63 = load i64, i64* %opts.a
%t64 = call i64 @ax_field_chk(i64 %t63, i64 1)
%t65 = call i64 @ax_to_str(i64 %t64)
%t66 = call i64 @ax_concat(i64 %t62, i64 %t65)
%stop.s67 = alloca i64
store i64 %t66, i64* %stop.s67
%$pd$3.s68 = alloca i64
store i64 1, i64* %$pd$3.s68
%t69 = load i64, i64* %stop.s67
store i64 %t69, i64* %res59
br label %end59
else59:
%t70 = load i64, i64* %states.a
%t71 = load i64, i64* %parent.a
%t72 = load i64, i64* %depth.a
%t73 = load i64, i64* %succs.a
%t74 = load i64, i64* %expanded.a
%t75 = load i64, i64* %index.a
%t76 = load i64, i64* %s.s11
%t77 = load i64, i64* %k.s14
%t78 = add i64 3, -1
%t79 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t78)
%t80 = extractvalue {i64, i1} %t79, 0
%t81 = extractvalue {i64, i1} %t79, 1
br i1 %t81, label %axtrap82, label %axok82
axtrap82:
%t83 = getelementptr [391 x i8], [391 x i8]* @.str19, i64 0, i64 0
%t84 = ptrtoint i8* %t83 to i64
%t85 = call i64 @ax_str_new(i64 %t84, i64 391)
%t86 = call i64 @ax_cap_dead(i64 %t85)
unreachable
axok82:
%t87 = call i64 @ax_mc_add(i64 %t70, i64 %t71, i64 %t72, i64 %t73, i64 %t74, i64 %t75, i64 %t76, i64 %t77, i64 %t80, i64 1)
%$pd$4.s88 = alloca i64
store i64 %t87, i64* %$pd$4.s88
%t89 = load i64, i64* %stop.a
store i64 %t89, i64* %res59
br label %end59
end59:
%t90 = load i64, i64* %res59
%stop.s91 = alloca i64
store i64 %t90, i64* %stop.s91
%$pd$2.s92 = alloca i64
store i64 1, i64* %$pd$2.s92
%t93 = load i64, i64* %stop.s91
store i64 %t93, i64* %res37
br label %end37
else37:
%$pd$5.s94 = alloca i64
store i64 1, i64* %$pd$5.s94
%t95 = load i64, i64* %stop.a
store i64 %t95, i64* %res37
br label %end37
end37:
%t96 = load i64, i64* %res37
%stop.s97 = alloca i64
store i64 %t96, i64* %stop.s97
%t98 = load i64, i64* %$i$1.a
%t99 = add i64 %t98, 2
%t100 = load i64, i64* %$b$1.a
%t101 = load i64, i64* %$xs$1.a
%t102 = load i64, i64* %stop.s97
%t103 = load i64, i64* %depth.a
%t104 = load i64, i64* %expanded.a
%t105 = load i64, i64* %index.a
%t106 = load i64, i64* %inits.a
%t107 = load i64, i64* %opts.a
%t108 = load i64, i64* %parent.a
%t109 = load i64, i64* %states.a
%t110 = load i64, i64* %succs.a
%t111 = call i64 @ax_$loop$mc_graph$1(i64 %t99, i64 %t100, i64 %t101, i64 %t102, i64 %t103, i64 %t104, i64 %t105, i64 %t106, i64 %t107, i64 %t108, i64 %t109, i64 %t110)
store i64 %t111, i64* %res7
br label %end7
else7:
%t112 = load i64, i64* %stop.a
store i64 %t112, i64* %res7
br label %end7
end7:
%t113 = load i64, i64* %res7
ret i64 %t113
}
define i64 @ax_$loop$mc_graph$12(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7, i64 %p8, i64 %p9, i64 %p10, i64 %p11, i64 %p12, i64 %p13, i64 %p14, i64 %p15, i64 %p16) {
entry:
%$i$12.a = alloca i64
store i64 %p0, i64* %$i$12.a
%$b$12.a = alloca i64
store i64 %p1, i64* %$b$12.a
%$xs$12.a = alloca i64
store i64 %p2, i64* %$xs$12.a
%dhit.a = alloca i64
store i64 %p3, i64* %dhit.a
%maxd.a = alloca i64
store i64 %p4, i64* %maxd.a
%stop.a = alloca i64
store i64 %p5, i64* %stop.a
%d.a = alloca i64
store i64 %p6, i64* %d.a
%depth.a = alloca i64
store i64 %p7, i64* %depth.a
%expanded.a = alloca i64
store i64 %p8, i64* %expanded.a
%head.a = alloca i64
store i64 %p9, i64* %head.a
%index.a = alloca i64
store i64 %p10, i64* %index.a
%mine.a = alloca i64
store i64 %p11, i64* %mine.a
%nx.a = alloca i64
store i64 %p12, i64* %nx.a
%opts.a = alloca i64
store i64 %p13, i64* %opts.a
%parent.a = alloca i64
store i64 %p14, i64* %parent.a
%states.a = alloca i64
store i64 %p15, i64* %states.a
%succs.a = alloca i64
store i64 %p16, i64* %succs.a
%t0 = load i64, i64* %$i$12.a
%t1 = load i64, i64* %$b$12.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %$xs$12.a
%t9 = load i64, i64* %$i$12.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([106 x i8]* @.str20 to i64), i64 213)
%t.s11 = alloca i64
store i64 %t10, i64* %t.s11
%t12 = load i64, i64* %stop.a
%t13 = getelementptr [0 x i8], [0 x i8]* @.str21, i64 0, i64 0
%t14 = ptrtoint i8* %t13 to i64
%t15 = call i64 @ax_str_new(i64 %t14, i64 0)
%t16 = call i64 @ax_eq(i64 %t12, i64 %t15)
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %t.s11
%t20 = call i64 @ax_to_str(i64 %t19)
%k.s21 = alloca i64
store i64 %t20, i64* %k.s21
%t22 = load i64, i64* %states.a
%t23 = load i64, i64* %index.a
%t24 = load i64, i64* %t.s11
%t25 = load i64, i64* %k.s21
%t26 = call i64 @ax_mc_find(i64 %t22, i64 %t23, i64 %t24, i64 %t25)
%j.s27 = alloca i64
store i64 %t26, i64* %j.s27
%t28 = load i64, i64* %j.s27
%t29 = icmp sge i64 %t28, 1
%t30 = zext i1 %t29 to i64
%t31 = shl i64 %t30, 1
%t32 = or i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
%res34 = alloca i64
br i1 %t33, label %then34, label %else34
then34:
%t35 = load i64, i64* %mine.a
%t36 = load i64, i64* %j.s27
%t37 = call i64 @ax_push(i64 %t35, i64 %t36)
%$pa$18.s38 = alloca i64
store i64 %t37, i64* %$pa$18.s38
%t39 = call i64 @ax_list()
%t40 = load i64, i64* %$pa$18.s38
%t41 = call i64 @ax_push(i64 %t39, i64 %t40)
%t42 = load i64, i64* %dhit.a
%t43 = call i64 @ax_push(i64 %t41, i64 %t42)
%t44 = load i64, i64* %maxd.a
%t45 = call i64 @ax_push(i64 %t43, i64 %t44)
%t46 = load i64, i64* %stop.a
%t47 = call i64 @ax_push(i64 %t45, i64 %t46)
store i64 %t47, i64* %res34
br label %end34
else34:
%t48 = load i64, i64* %d.a
%t49 = load i64, i64* %opts.a
%t50 = call i64 @ax_field_chk(i64 %t49, i64 3)
%t52 = and i64 %t48, %t50
%t53 = trunc i64 %t52 to i1
br i1 %t53, label %gfx51, label %gdy51
gfx51:
%t54 = icmp sge i64 %t48, %t50
%t55 = zext i1 %t54 to i64
%t56 = shl i64 %t55, 1
%t57 = or i64 %t56, 1
br label %gfe51
gfe51:
br label %gj51
gdy51:
%t58 = call i64 @ax_arith_ok(i64 5, i64 %t48, i64 %t50)
%t59 = icmp eq i64 %t58, 1
br i1 %t59, label %axdtrap60, label %axdok60
axdtrap60:
%t61 = getelementptr [253 x i8], [253 x i8]* @.str22, i64 0, i64 0
%t62 = ptrtoint i8* %t61 to i64
%t63 = call i64 @ax_str_new(i64 %t62, i64 253)
%t64 = call i64 @ax_cap_dead(i64 %t63)
unreachable
axdok60:
%t65 = call i64 @ax_ord_ge(i64 %t48, i64 %t50)
br label %gde51
gde51:
br label %gj51
gj51:
%t66 = phi i64 [ %t57, %gfe51 ], [ %t65, %gde51 ]
%t67 = icmp ne i64 %t66, 1
%res68 = alloca i64
br i1 %t67, label %then68, label %else68
then68:
%dhit.s69 = alloca i64
store i64 3, i64* %dhit.s69
%t70 = load i64, i64* %expanded.a
%t71 = load i64, i64* %head.a
%t72 = call i64 @ax_set(i64 %t70, i64 %t71, i64 1)
%$pa$19.s73 = alloca i64
store i64 %t72, i64* %$pa$19.s73
%t74 = call i64 @ax_list()
%t75 = load i64, i64* %$pa$19.s73
%t76 = call i64 @ax_push(i64 %t74, i64 %t75)
%t77 = load i64, i64* %dhit.s69
%t78 = call i64 @ax_push(i64 %t76, i64 %t77)
%t79 = load i64, i64* %maxd.a
%t80 = call i64 @ax_push(i64 %t78, i64 %t79)
%t81 = load i64, i64* %stop.a
%t82 = call i64 @ax_push(i64 %t80, i64 %t81)
store i64 %t82, i64* %res68
br label %end68
else68:
%t83 = load i64, i64* %states.a
%t84 = call i64 @ax_len(i64 %t83)
%t85 = load i64, i64* %opts.a
%t86 = call i64 @ax_field_chk(i64 %t85, i64 1)
%t88 = and i64 %t84, %t86
%t89 = trunc i64 %t88 to i1
br i1 %t89, label %gfx87, label %gdy87
gfx87:
%t90 = icmp sge i64 %t84, %t86
%t91 = zext i1 %t90 to i64
%t92 = shl i64 %t91, 1
%t93 = or i64 %t92, 1
br label %gfe87
gfe87:
br label %gj87
gdy87:
%t94 = call i64 @ax_arith_ok(i64 5, i64 %t84, i64 %t86)
%t95 = icmp eq i64 %t94, 1
br i1 %t95, label %axdtrap96, label %axdok96
axdtrap96:
%t97 = getelementptr [264 x i8], [264 x i8]* @.str23, i64 0, i64 0
%t98 = ptrtoint i8* %t97 to i64
%t99 = call i64 @ax_str_new(i64 %t98, i64 264)
%t100 = call i64 @ax_cap_dead(i64 %t99)
unreachable
axdok96:
%t101 = call i64 @ax_ord_ge(i64 %t84, i64 %t86)
br label %gde87
gde87:
br label %gj87
gj87:
%t102 = phi i64 [ %t93, %gfe87 ], [ %t101, %gde87 ]
%t103 = icmp ne i64 %t102, 1
%res104 = alloca i64
br i1 %t103, label %then104, label %else104
then104:
%t105 = getelementptr [10 x i8], [10 x i8]* @.str24, i64 0, i64 0
%t106 = ptrtoint i8* %t105 to i64
%t107 = call i64 @ax_str_new(i64 %t106, i64 10)
%t108 = load i64, i64* %opts.a
%t109 = call i64 @ax_field_chk(i64 %t108, i64 1)
%t110 = call i64 @ax_to_str(i64 %t109)
%t111 = call i64 @ax_concat(i64 %t107, i64 %t110)
%stop.s112 = alloca i64
store i64 %t111, i64* %stop.s112
%t113 = load i64, i64* %expanded.a
%t114 = load i64, i64* %head.a
%t115 = call i64 @ax_set(i64 %t113, i64 %t114, i64 1)
%$pa$20.s116 = alloca i64
store i64 %t115, i64* %$pa$20.s116
%t117 = call i64 @ax_list()
%t118 = load i64, i64* %$pa$20.s116
%t119 = call i64 @ax_push(i64 %t117, i64 %t118)
%t120 = load i64, i64* %dhit.a
%t121 = call i64 @ax_push(i64 %t119, i64 %t120)
%t122 = load i64, i64* %maxd.a
%t123 = call i64 @ax_push(i64 %t121, i64 %t122)
%t124 = load i64, i64* %stop.s112
%t125 = call i64 @ax_push(i64 %t123, i64 %t124)
store i64 %t125, i64* %res104
br label %end104
else104:
%t126 = load i64, i64* %states.a
%t127 = load i64, i64* %parent.a
%t128 = load i64, i64* %depth.a
%t129 = load i64, i64* %succs.a
%t130 = load i64, i64* %expanded.a
%t131 = load i64, i64* %index.a
%t132 = load i64, i64* %t.s11
%t133 = load i64, i64* %k.s21
%t134 = load i64, i64* %head.a
%t135 = and i64 %t134, 1
%t136 = icmp ne i64 %t135, 0
br i1 %t136, label %castok137, label %castbad137
castbad137:
%t138 = call i64 @ax_cast_die(i64 %t134, i64 ptrtoint ([114 x i8]* @.str25 to i64), i64 229, i64 ptrtoint ([268 x i8]* @.str26 to i64), i64 537)
unreachable
castok137:
%t139 = load i64, i64* %d.a
%t141 = and i64 %t139, 3
%t142 = trunc i64 %t141 to i1
br i1 %t142, label %gfx140, label %gdy140
gfx140:
%t143 = add i64 3, -1
%t144 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t139, i64 %t143)
%t145 = extractvalue {i64, i1} %t144, 0
%t146 = extractvalue {i64, i1} %t144, 1
br i1 %t146, label %axtrap147, label %axok147
axtrap147:
%t148 = getelementptr [429 x i8], [429 x i8]* @.str27, i64 0, i64 0
%t149 = ptrtoint i8* %t148 to i64
%t150 = call i64 @ax_str_new(i64 %t149, i64 429)
%t151 = call i64 @ax_cap_dead(i64 %t150)
unreachable
axok147:
br label %gfe140
gfe140:
br label %gj140
gdy140:
%t152 = call i64 @ax_arith_ok(i64 1, i64 %t139, i64 3)
%t153 = icmp eq i64 %t152, 1
br i1 %t153, label %axdtrap154, label %axdok154
axdtrap154:
%t155 = getelementptr [432 x i8], [432 x i8]* @.str28, i64 0, i64 0
%t156 = ptrtoint i8* %t155 to i64
%t157 = call i64 @ax_str_new(i64 %t156, i64 432)
%t158 = call i64 @ax_cap_dead(i64 %t157)
unreachable
axdok154:
%t159 = call i64 @ax_arith_add(i64 %t139, i64 3)
br label %gde140
gde140:
br label %gj140
gj140:
%t160 = phi i64 [ %t145, %gfe140 ], [ %t159, %gde140 ]
%t161 = and i64 %t160, 1
%t162 = icmp ne i64 %t161, 0
br i1 %t162, label %castok163, label %castbad163
castbad163:
%t164 = call i64 @ax_cast_die(i64 %t160, i64 ptrtoint ([115 x i8]* @.str29 to i64), i64 231, i64 ptrtoint ([274 x i8]* @.str30 to i64), i64 549)
unreachable
castok163:
%t165 = call i64 @ax_mc_add(i64 %t126, i64 %t127, i64 %t128, i64 %t129, i64 %t130, i64 %t131, i64 %t132, i64 %t133, i64 %t134, i64 %t160)
%j2.s166 = alloca i64
store i64 %t165, i64* %j2.s166
%t167 = load i64, i64* %mine.a
%t168 = load i64, i64* %j2.s166
%t169 = call i64 @ax_push(i64 %t167, i64 %t168)
%$stmt$880.s170 = alloca i64
store i64 %t169, i64* %$stmt$880.s170
%t171 = load i64, i64* %d.a
%t173 = and i64 %t171, 3
%t174 = trunc i64 %t173 to i1
br i1 %t174, label %gfx172, label %gdy172
gfx172:
%t175 = add i64 3, -1
%t176 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t171, i64 %t175)
%t177 = extractvalue {i64, i1} %t176, 0
%t178 = extractvalue {i64, i1} %t176, 1
br i1 %t178, label %axtrap179, label %axok179
axtrap179:
%t180 = getelementptr [309 x i8], [309 x i8]* @.str31, i64 0, i64 0
%t181 = ptrtoint i8* %t180 to i64
%t182 = call i64 @ax_str_new(i64 %t181, i64 309)
%t183 = call i64 @ax_cap_dead(i64 %t182)
unreachable
axok179:
br label %gfe172
gfe172:
br label %gj172
gdy172:
%t184 = call i64 @ax_arith_ok(i64 1, i64 %t171, i64 3)
%t185 = icmp eq i64 %t184, 1
br i1 %t185, label %axdtrap186, label %axdok186
axdtrap186:
%t187 = getelementptr [312 x i8], [312 x i8]* @.str32, i64 0, i64 0
%t188 = ptrtoint i8* %t187 to i64
%t189 = call i64 @ax_str_new(i64 %t188, i64 312)
%t190 = call i64 @ax_cap_dead(i64 %t189)
unreachable
axdok186:
%t191 = call i64 @ax_arith_add(i64 %t171, i64 3)
br label %gde172
gde172:
br label %gj172
gj172:
%t192 = phi i64 [ %t177, %gfe172 ], [ %t191, %gde172 ]
%t193 = load i64, i64* %maxd.a
%t195 = and i64 %t192, %t193
%t196 = trunc i64 %t195 to i1
br i1 %t196, label %gfx194, label %gdy194
gfx194:
%t197 = icmp sgt i64 %t192, %t193
%t198 = zext i1 %t197 to i64
%t199 = shl i64 %t198, 1
%t200 = or i64 %t199, 1
br label %gfe194
gfe194:
br label %gj194
gdy194:
%t201 = call i64 @ax_arith_ok(i64 5, i64 %t192, i64 %t193)
%t202 = icmp eq i64 %t201, 1
br i1 %t202, label %axdtrap203, label %axdok203
axdtrap203:
%t204 = getelementptr [256 x i8], [256 x i8]* @.str33, i64 0, i64 0
%t205 = ptrtoint i8* %t204 to i64
%t206 = call i64 @ax_str_new(i64 %t205, i64 256)
%t207 = call i64 @ax_cap_dead(i64 %t206)
unreachable
axdok203:
%t208 = call i64 @ax_ord_gt(i64 %t192, i64 %t193)
br label %gde194
gde194:
br label %gj194
gj194:
%t209 = phi i64 [ %t200, %gfe194 ], [ %t208, %gde194 ]
%t210 = icmp ne i64 %t209, 1
%res211 = alloca i64
br i1 %t210, label %then211, label %else211
then211:
%t212 = load i64, i64* %d.a
%t214 = and i64 %t212, 3
%t215 = trunc i64 %t214 to i1
br i1 %t215, label %gfx213, label %gdy213
gfx213:
%t216 = add i64 3, -1
%t217 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t212, i64 %t216)
%t218 = extractvalue {i64, i1} %t217, 0
%t219 = extractvalue {i64, i1} %t217, 1
br i1 %t219, label %axtrap220, label %axok220
axtrap220:
%t221 = getelementptr [332 x i8], [332 x i8]* @.str34, i64 0, i64 0
%t222 = ptrtoint i8* %t221 to i64
%t223 = call i64 @ax_str_new(i64 %t222, i64 332)
%t224 = call i64 @ax_cap_dead(i64 %t223)
unreachable
axok220:
br label %gfe213
gfe213:
br label %gj213
gdy213:
%t225 = call i64 @ax_arith_ok(i64 1, i64 %t212, i64 3)
%t226 = icmp eq i64 %t225, 1
br i1 %t226, label %axdtrap227, label %axdok227
axdtrap227:
%t228 = getelementptr [335 x i8], [335 x i8]* @.str35, i64 0, i64 0
%t229 = ptrtoint i8* %t228 to i64
%t230 = call i64 @ax_str_new(i64 %t229, i64 335)
%t231 = call i64 @ax_cap_dead(i64 %t230)
unreachable
axdok227:
%t232 = call i64 @ax_arith_add(i64 %t212, i64 3)
br label %gde213
gde213:
br label %gj213
gj213:
%t233 = phi i64 [ %t218, %gfe213 ], [ %t232, %gde213 ]
%maxd.s234 = alloca i64
store i64 %t233, i64* %maxd.s234
%$pd$24.s235 = alloca i64
store i64 1, i64* %$pd$24.s235
%t236 = load i64, i64* %maxd.s234
%maxd.s237 = alloca i64
store i64 %t236, i64* %maxd.s237
%$pa$23.s238 = alloca i64
store i64 1, i64* %$pa$23.s238
%t239 = call i64 @ax_list()
%t240 = load i64, i64* %$pa$23.s238
%t241 = call i64 @ax_push(i64 %t239, i64 %t240)
%t242 = load i64, i64* %maxd.s237
%t243 = call i64 @ax_push(i64 %t241, i64 %t242)
store i64 %t243, i64* %res211
br label %end211
else211:
%$pa$25.s244 = alloca i64
store i64 1, i64* %$pa$25.s244
%t245 = call i64 @ax_list()
%t246 = load i64, i64* %$pa$25.s244
%t247 = call i64 @ax_push(i64 %t245, i64 %t246)
%t248 = load i64, i64* %maxd.a
%t249 = call i64 @ax_push(i64 %t247, i64 %t248)
store i64 %t249, i64* %res211
br label %end211
end211:
%t250 = load i64, i64* %res211
%$phi$22.s251 = alloca i64
store i64 %t250, i64* %$phi$22.s251
%t252 = load i64, i64* %$phi$22.s251
%t253 = call i64 @ax_get_p(i64 %t252, i64 1, i64 ptrtoint ([154 x i8]* @.str36 to i64), i64 309)
%$pa$21.s254 = alloca i64
store i64 %t253, i64* %$pa$21.s254
%t255 = load i64, i64* %$phi$22.s251
%t256 = call i64 @ax_get_p(i64 %t255, i64 3, i64 ptrtoint ([154 x i8]* @.str37 to i64), i64 309)
%maxd.s257 = alloca i64
store i64 %t256, i64* %maxd.s257
%t258 = call i64 @ax_list()
%t259 = load i64, i64* %$pa$21.s254
%t260 = call i64 @ax_push(i64 %t258, i64 %t259)
%t261 = load i64, i64* %dhit.a
%t262 = call i64 @ax_push(i64 %t260, i64 %t261)
%t263 = load i64, i64* %maxd.s257
%t264 = call i64 @ax_push(i64 %t262, i64 %t263)
%t265 = load i64, i64* %stop.a
%t266 = call i64 @ax_push(i64 %t264, i64 %t265)
store i64 %t266, i64* %res104
br label %end104
end104:
%t267 = load i64, i64* %res104
store i64 %t267, i64* %res68
br label %end68
end68:
%t268 = load i64, i64* %res68
store i64 %t268, i64* %res34
br label %end34
end34:
%t269 = load i64, i64* %res34
%$phi$17.s270 = alloca i64
store i64 %t269, i64* %$phi$17.s270
%t271 = load i64, i64* %$phi$17.s270
%t272 = call i64 @ax_get_p(i64 %t271, i64 1, i64 ptrtoint ([124 x i8]* @.str38 to i64), i64 249)
%$pa$16.s273 = alloca i64
store i64 %t272, i64* %$pa$16.s273
%t274 = load i64, i64* %$phi$17.s270
%t275 = call i64 @ax_get_p(i64 %t274, i64 3, i64 ptrtoint ([124 x i8]* @.str39 to i64), i64 249)
%dhit.s276 = alloca i64
store i64 %t275, i64* %dhit.s276
%t277 = load i64, i64* %$phi$17.s270
%t278 = call i64 @ax_get_p(i64 %t277, i64 5, i64 ptrtoint ([124 x i8]* @.str40 to i64), i64 249)
%maxd.s279 = alloca i64
store i64 %t278, i64* %maxd.s279
%t280 = load i64, i64* %$phi$17.s270
%t281 = call i64 @ax_get_p(i64 %t280, i64 7, i64 ptrtoint ([124 x i8]* @.str41 to i64), i64 249)
%stop.s282 = alloca i64
store i64 %t281, i64* %stop.s282
%t283 = call i64 @ax_list()
%t284 = load i64, i64* %$pa$16.s273
%t285 = call i64 @ax_push(i64 %t283, i64 %t284)
%t286 = load i64, i64* %dhit.s276
%t287 = call i64 @ax_push(i64 %t285, i64 %t286)
%t288 = load i64, i64* %maxd.s279
%t289 = call i64 @ax_push(i64 %t287, i64 %t288)
%t290 = load i64, i64* %stop.s282
%t291 = call i64 @ax_push(i64 %t289, i64 %t290)
%$phi$15.s292 = alloca i64
store i64 %t291, i64* %$phi$15.s292
%t293 = load i64, i64* %$phi$15.s292
%t294 = call i64 @ax_get_p(i64 %t293, i64 1, i64 ptrtoint ([135 x i8]* @.str42 to i64), i64 271)
%$stmt$765.s295 = alloca i64
store i64 %t294, i64* %$stmt$765.s295
%t296 = load i64, i64* %$phi$15.s292
%t297 = call i64 @ax_get_p(i64 %t296, i64 3, i64 ptrtoint ([135 x i8]* @.str43 to i64), i64 271)
%dhit.s298 = alloca i64
store i64 %t297, i64* %dhit.s298
%t299 = load i64, i64* %$phi$15.s292
%t300 = call i64 @ax_get_p(i64 %t299, i64 5, i64 ptrtoint ([135 x i8]* @.str44 to i64), i64 271)
%maxd.s301 = alloca i64
store i64 %t300, i64* %maxd.s301
%t302 = load i64, i64* %$phi$15.s292
%t303 = call i64 @ax_get_p(i64 %t302, i64 7, i64 ptrtoint ([135 x i8]* @.str45 to i64), i64 271)
%stop.s304 = alloca i64
store i64 %t303, i64* %stop.s304
%$pa$14.s305 = alloca i64
store i64 1, i64* %$pa$14.s305
%t306 = call i64 @ax_list()
%t307 = load i64, i64* %$pa$14.s305
%t308 = call i64 @ax_push(i64 %t306, i64 %t307)
%t309 = load i64, i64* %dhit.s298
%t310 = call i64 @ax_push(i64 %t308, i64 %t309)
%t311 = load i64, i64* %maxd.s301
%t312 = call i64 @ax_push(i64 %t310, i64 %t311)
%t313 = load i64, i64* %stop.s304
%t314 = call i64 @ax_push(i64 %t312, i64 %t313)
store i64 %t314, i64* %res18
br label %end18
else18:
%$pa$26.s315 = alloca i64
store i64 1, i64* %$pa$26.s315
%t316 = call i64 @ax_list()
%t317 = load i64, i64* %$pa$26.s315
%t318 = call i64 @ax_push(i64 %t316, i64 %t317)
%t319 = load i64, i64* %dhit.a
%t320 = call i64 @ax_push(i64 %t318, i64 %t319)
%t321 = load i64, i64* %maxd.a
%t322 = call i64 @ax_push(i64 %t320, i64 %t321)
%t323 = load i64, i64* %stop.a
%t324 = call i64 @ax_push(i64 %t322, i64 %t323)
store i64 %t324, i64* %res18
br label %end18
end18:
%t325 = load i64, i64* %res18
%$phi$13.s326 = alloca i64
store i64 %t325, i64* %$phi$13.s326
%t327 = load i64, i64* %$phi$13.s326
%t328 = call i64 @ax_get_p(i64 %t327, i64 1, i64 ptrtoint ([120 x i8]* @.str46 to i64), i64 241)
%$ld$12.s329 = alloca i64
store i64 %t328, i64* %$ld$12.s329
%t330 = load i64, i64* %$phi$13.s326
%t331 = call i64 @ax_get_p(i64 %t330, i64 3, i64 ptrtoint ([120 x i8]* @.str47 to i64), i64 241)
%dhit.s332 = alloca i64
store i64 %t331, i64* %dhit.s332
%t333 = load i64, i64* %$phi$13.s326
%t334 = call i64 @ax_get_p(i64 %t333, i64 5, i64 ptrtoint ([120 x i8]* @.str48 to i64), i64 241)
%maxd.s335 = alloca i64
store i64 %t334, i64* %maxd.s335
%t336 = load i64, i64* %$phi$13.s326
%t337 = call i64 @ax_get_p(i64 %t336, i64 7, i64 ptrtoint ([120 x i8]* @.str49 to i64), i64 241)
%stop.s338 = alloca i64
store i64 %t337, i64* %stop.s338
%t339 = load i64, i64* %$i$12.a
%t340 = add i64 %t339, 2
%t341 = load i64, i64* %$b$12.a
%t342 = load i64, i64* %$xs$12.a
%t343 = load i64, i64* %dhit.s332
%t344 = load i64, i64* %maxd.s335
%t345 = load i64, i64* %stop.s338
%t346 = load i64, i64* %d.a
%t347 = load i64, i64* %depth.a
%t348 = load i64, i64* %expanded.a
%t349 = load i64, i64* %head.a
%t350 = load i64, i64* %index.a
%t351 = load i64, i64* %mine.a
%t352 = load i64, i64* %nx.a
%t353 = load i64, i64* %opts.a
%t354 = load i64, i64* %parent.a
%t355 = load i64, i64* %states.a
%t356 = load i64, i64* %succs.a
%t357 = call i64 @ax_$loop$mc_graph$12(i64 %t340, i64 %t341, i64 %t342, i64 %t343, i64 %t344, i64 %t345, i64 %t346, i64 %t347, i64 %t348, i64 %t349, i64 %t350, i64 %t351, i64 %t352, i64 %t353, i64 %t354, i64 %t355, i64 %t356)
store i64 %t357, i64* %res7
br label %end7
else7:
%t358 = call i64 @ax_list()
%t359 = load i64, i64* %dhit.a
%t360 = call i64 @ax_push(i64 %t358, i64 %t359)
%t361 = load i64, i64* %maxd.a
%t362 = call i64 @ax_push(i64 %t360, i64 %t361)
%t363 = load i64, i64* %stop.a
%t364 = call i64 @ax_push(i64 %t362, i64 %t363)
store i64 %t364, i64* %res7
br label %end7
end7:
%t365 = load i64, i64* %res7
ret i64 %t365
}
define i64 @ax_$loop$mc_graph$6(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7, i64 %p8, i64 %p9, i64 %p10, i64 %p11, i64 %p12) {
entry:
%dhit.a = alloca i64
store i64 %p0, i64* %dhit.a
%head.a = alloca i64
store i64 %p1, i64* %head.a
%maxd.a = alloca i64
store i64 %p2, i64* %maxd.a
%stop.a = alloca i64
store i64 %p3, i64* %stop.a
%depth.a = alloca i64
store i64 %p4, i64* %depth.a
%expanded.a = alloca i64
store i64 %p5, i64* %expanded.a
%index.a = alloca i64
store i64 %p6, i64* %index.a
%next.a = alloca i64
store i64 %p7, i64* %next.a
%opts.a = alloca i64
store i64 %p8, i64* %opts.a
%parent.a = alloca i64
store i64 %p9, i64* %parent.a
%states.a = alloca i64
store i64 %p10, i64* %states.a
%succs.a = alloca i64
store i64 %p11, i64* %succs.a
%t0.a = alloca i64
store i64 %p12, i64* %t0.a
%t0 = load i64, i64* %stop.a
%t1 = getelementptr [0 x i8], [0 x i8]* @.str50, i64 0, i64 0
%t2 = ptrtoint i8* %t1 to i64
%t3 = call i64 @ax_str_new(i64 %t2, i64 0)
%t4 = call i64 @ax_eq(i64 %t0, i64 %t3)
%lres5 = alloca i64
%t6 = icmp ne i64 %t4, 1
br i1 %t6, label %lb5, label %lsc5
lb5:
%t7 = load i64, i64* %head.a
%t8 = load i64, i64* %states.a
%t9 = call i64 @ax_len(i64 %t8)
%t11 = and i64 %t7, %t9
%t12 = trunc i64 %t11 to i1
br i1 %t12, label %gfx10, label %gdy10
gfx10:
%t13 = icmp slt i64 %t7, %t9
%t14 = zext i1 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
br label %gfe10
gfe10:
br label %gj10
gdy10:
%t17 = call i64 @ax_arith_ok(i64 5, i64 %t7, i64 %t9)
%t18 = icmp eq i64 %t17, 1
br i1 %t18, label %axdtrap19, label %axdok19
axdtrap19:
%t20 = getelementptr [248 x i8], [248 x i8]* @.str51, i64 0, i64 0
%t21 = ptrtoint i8* %t20 to i64
%t22 = call i64 @ax_str_new(i64 %t21, i64 248)
%t23 = call i64 @ax_cap_dead(i64 %t22)
unreachable
axdok19:
%t24 = call i64 @ax_ord_lt(i64 %t7, i64 %t9)
br label %gde10
gde10:
br label %gj10
gj10:
%t25 = phi i64 [ %t16, %gfe10 ], [ %t24, %gde10 ]
%t26 = icmp ne i64 %t25, 1
%t27 = zext i1 %t26 to i64
%t28 = shl i64 %t27, 1
%t29 = or i64 %t28, 1
store i64 %t29, i64* %lres5
br label %lend5
lsc5:
store i64 1, i64* %lres5
br label %lend5
lend5:
%t30 = load i64, i64* %lres5
%t31 = icmp ne i64 %t30, 1
%res32 = alloca i64
br i1 %t31, label %then32, label %else32
then32:
%tryr33 = alloca i64
%t34 = load i64, i64* %opts.a
%t35 = call i64 @ax_field_chk(i64 %t34, i64 5)
%t37 = and i64 %t35, 1
%t38 = trunc i64 %t37 to i1
br i1 %t38, label %gfx36, label %gdy36
gfx36:
%t39 = icmp sgt i64 %t35, 1
%t40 = zext i1 %t39 to i64
%t41 = shl i64 %t40, 1
%t42 = or i64 %t41, 1
br label %gfe36
gfe36:
br label %gj36
gdy36:
%t43 = call i64 @ax_arith_ok(i64 5, i64 %t35, i64 1)
%t44 = icmp eq i64 %t43, 1
br i1 %t44, label %axdtrap45, label %axdok45
axdtrap45:
%t46 = getelementptr [240 x i8], [240 x i8]* @.str52, i64 0, i64 0
%t47 = ptrtoint i8* %t46 to i64
%t48 = call i64 @ax_str_new(i64 %t47, i64 240)
%t49 = call i64 @ax_cap_dead(i64 %t48)
unreachable
axdok45:
%t50 = call i64 @ax_ord_gt(i64 %t35, i64 1)
br label %gde36
gde36:
br label %gj36
gj36:
%t51 = phi i64 [ %t42, %gfe36 ], [ %t50, %gde36 ]
%lres52 = alloca i64
%t53 = icmp ne i64 %t51, 1
br i1 %t53, label %lb52, label %lsc52
lb52:
%t54 = load i64, i64* %head.a
%t56 = and i64 %t54, 513
%t57 = trunc i64 %t56 to i1
br i1 %t57, label %gfx55, label %gdy55
gfx55:
%t58 = ashr i64 %t54, 1
%t59 = ashr i64 513, 1
%t60 = srem i64 %t58, %t59
%t61 = shl i64 %t60, 1
%t62 = or i64 %t61, 1
br label %gfe55
gfe55:
br label %gj55
gdy55:
%t63 = call i64 @ax_arith_ok(i64 3, i64 %t54, i64 513)
%t64 = icmp eq i64 %t63, 1
br i1 %t64, label %axdtrap65, label %axdok65
axdtrap65:
%t66 = getelementptr [315 x i8], [315 x i8]* @.str53, i64 0, i64 0
%t67 = ptrtoint i8* %t66 to i64
%t68 = call i64 @ax_str_new(i64 %t67, i64 315)
%t69 = call i64 @ax_cap_dead(i64 %t68)
unreachable
axdok65:
%t70 = call i64 @ax_arith_mod(i64 %t54, i64 513)
br label %gde55
gde55:
br label %gj55
gj55:
%t71 = phi i64 [ %t62, %gfe55 ], [ %t70, %gde55 ]
%t72 = call i64 @ax_eq(i64 %t71, i64 511)
%t73 = icmp ne i64 %t72, 1
%t74 = zext i1 %t73 to i64
%t75 = shl i64 %t74, 1
%t76 = or i64 %t75, 1
store i64 %t76, i64* %lres52
br label %lend52
lsc52:
store i64 1, i64* %lres52
br label %lend52
lend52:
%t77 = load i64, i64* %lres52
%t78 = icmp ne i64 %t77, 1
%res79 = alloca i64
br i1 %t78, label %then79, label %else79
then79:
%t80 = call i64 @ax_mono_ms()
%t81 = load i64, i64* %t0.a
%t82 = add i64 %t81, -1
%t83 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t80, i64 %t82)
%t84 = extractvalue {i64, i1} %t83, 0
%t85 = extractvalue {i64, i1} %t83, 1
br i1 %t85, label %axtrap86, label %axok86
axtrap86:
%t87 = getelementptr [332 x i8], [332 x i8]* @.str54, i64 0, i64 0
%t88 = ptrtoint i8* %t87 to i64
%t89 = call i64 @ax_str_new(i64 %t88, i64 332)
%t90 = call i64 @ax_cap_dead(i64 %t89)
unreachable
axok86:
%t91 = load i64, i64* %opts.a
%t92 = call i64 @ax_field_chk(i64 %t91, i64 5)
%t94 = and i64 %t84, %t92
%t95 = trunc i64 %t94 to i1
br i1 %t95, label %gfx93, label %gdy93
gfx93:
%t96 = icmp sgt i64 %t84, %t92
%t97 = zext i1 %t96 to i64
%t98 = shl i64 %t97, 1
%t99 = or i64 %t98, 1
br label %gfe93
gfe93:
br label %gj93
gdy93:
%t100 = call i64 @ax_arith_ok(i64 5, i64 %t84, i64 %t92)
%t101 = icmp eq i64 %t100, 1
br i1 %t101, label %axdtrap102, label %axdok102
axdtrap102:
%t103 = getelementptr [279 x i8], [279 x i8]* @.str55, i64 0, i64 0
%t104 = ptrtoint i8* %t103 to i64
%t105 = call i64 @ax_str_new(i64 %t104, i64 279)
%t106 = call i64 @ax_cap_dead(i64 %t105)
unreachable
axdok102:
%t107 = call i64 @ax_ord_gt(i64 %t84, i64 %t92)
br label %gde93
gde93:
br label %gj93
gj93:
%t108 = phi i64 [ %t99, %gfe93 ], [ %t107, %gde93 ]
%t109 = icmp ne i64 %t108, 1
%res110 = alloca i64
br i1 %t109, label %then110, label %else110
then110:
%t111 = getelementptr [9 x i8], [9 x i8]* @.str56, i64 0, i64 0
%t112 = ptrtoint i8* %t111 to i64
%t113 = call i64 @ax_str_new(i64 %t112, i64 9)
%t114 = load i64, i64* %opts.a
%t115 = call i64 @ax_field_chk(i64 %t114, i64 5)
%t116 = call i64 @ax_to_str(i64 %t115)
%t117 = getelementptr [3 x i8], [3 x i8]* @.str57, i64 0, i64 0
%t118 = ptrtoint i8* %t117 to i64
%t119 = call i64 @ax_str_new(i64 %t118, i64 3)
%t120 = call i64 @ax_concat(i64 %t116, i64 %t119)
%t121 = call i64 @ax_concat(i64 %t113, i64 %t120)
%stop.s122 = alloca i64
store i64 %t121, i64* %stop.s122
%$pd$9.s123 = alloca i64
store i64 1, i64* %$pd$9.s123
%t124 = load i64, i64* %stop.s122
%stop.s125 = alloca i64
store i64 %t124, i64* %stop.s125
%$pd$8.s126 = alloca i64
store i64 1, i64* %$pd$8.s126
%t127 = load i64, i64* %stop.s125
store i64 %t127, i64* %res110
br label %end110
else110:
%$pd$10.s128 = alloca i64
store i64 1, i64* %$pd$10.s128
%t129 = load i64, i64* %stop.a
store i64 %t129, i64* %res110
br label %end110
end110:
%t130 = load i64, i64* %res110
%stop.s131 = alloca i64
store i64 %t130, i64* %stop.s131
%$pd$7.s132 = alloca i64
store i64 1, i64* %$pd$7.s132
%t133 = load i64, i64* %stop.s131
store i64 %t133, i64* %res79
br label %end79
else79:
%$pd$11.s134 = alloca i64
store i64 1, i64* %$pd$11.s134
%t135 = load i64, i64* %stop.a
store i64 %t135, i64* %res79
br label %end79
end79:
%t136 = load i64, i64* %res79
%stop.s137 = alloca i64
store i64 %t136, i64* %stop.s137
%t138 = load i64, i64* %stop.s137
%t139 = getelementptr [0 x i8], [0 x i8]* @.str58, i64 0, i64 0
%t140 = ptrtoint i8* %t139 to i64
%t141 = call i64 @ax_str_new(i64 %t140, i64 0)
%t142 = call i64 @ax_ne(i64 %t138, i64 %t141)
%t143 = icmp ne i64 %t142, 1
%res144 = alloca i64
br i1 %t143, label %then144, label %else144
then144:
%t145 = call i64 @ax_list()
%t146 = load i64, i64* %dhit.a
%t147 = call i64 @ax_push(i64 %t145, i64 %t146)
%t148 = load i64, i64* %head.a
%t149 = call i64 @ax_push(i64 %t147, i64 %t148)
%t150 = load i64, i64* %maxd.a
%t151 = call i64 @ax_push(i64 %t149, i64 %t150)
%t152 = load i64, i64* %stop.s137
%t153 = call i64 @ax_push(i64 %t151, i64 %t152)
%t154 = call i64 @ax_push(i64 %t153, i64 3)
%$lp$6155 = alloca i64
store i64 %t154, i64* %$lp$6155
%t156 = load i64, i64* %$lp$6155
store i64 %t156, i64* %tryr33
br label %tryx33
abdead157:
%$stmt$710.s158 = alloca i64
store i64 1, i64* %$stmt$710.s158
store i64 1, i64* %res144
br label %end144
else144:
store i64 1, i64* %res144
br label %end144
end144:
%t159 = load i64, i64* %res144
%$stmt$710.s160 = alloca i64
store i64 %t159, i64* %$stmt$710.s160
%t161 = load i64, i64* %states.a
%t162 = load i64, i64* %head.a
%t163 = call i64 @ax_get_p(i64 %t161, i64 %t162, i64 ptrtoint ([127 x i8]* @.str59 to i64), i64 255)
%s.s164 = alloca i64
store i64 %t163, i64* %s.s164
%t165 = load i64, i64* %depth.a
%t166 = load i64, i64* %head.a
%t167 = call i64 @ax_get_p(i64 %t165, i64 %t166, i64 ptrtoint ([126 x i8]* @.str60 to i64), i64 253)
%d.s168 = alloca i64
store i64 %t167, i64* %d.s168
%t169 = load i64, i64* %next.a
%t170 = call i64 @ax_closure_fn(i64 %t169)
%t171 = call i64 @ax_closure_chk(i64 %t169, i64 5)
%t172 = inttoptr i64 %t170 to i64 (i64, i64)*
%t173 = load i64, i64* %s.s164
%t174 = call i64 %t172(i64 %t169, i64 %t173)
%nx.s175 = alloca i64
store i64 %t174, i64* %nx.s175
%t176 = load i64, i64* %succs.a
%t177 = load i64, i64* %head.a
%t178 = call i64 @ax_get_p(i64 %t176, i64 %t177, i64 ptrtoint ([132 x i8]* @.str61 to i64), i64 265)
%mine.s179 = alloca i64
store i64 %t178, i64* %mine.s179
%t180 = load i64, i64* %expanded.a
%t181 = load i64, i64* %head.a
%t182 = call i64 @ax_set(i64 %t180, i64 %t181, i64 3)
%$stmt$752.s183 = alloca i64
store i64 %t182, i64* %$stmt$752.s183
%t184 = load i64, i64* %nx.s175
%t185 = call i64 @ax_len(i64 %t184)
%t186 = load i64, i64* %nx.s175
%t187 = load i64, i64* %dhit.a
%t188 = load i64, i64* %maxd.a
%t189 = load i64, i64* %stop.s137
%t190 = load i64, i64* %d.s168
%t191 = load i64, i64* %depth.a
%t192 = load i64, i64* %expanded.a
%t193 = load i64, i64* %head.a
%t194 = load i64, i64* %index.a
%t195 = load i64, i64* %mine.s179
%t196 = load i64, i64* %nx.s175
%t197 = load i64, i64* %opts.a
%t198 = load i64, i64* %parent.a
%t199 = load i64, i64* %states.a
%t200 = load i64, i64* %succs.a
%t201 = call i64 @ax_$loop$mc_graph$12(i64 1, i64 %t185, i64 %t186, i64 %t187, i64 %t188, i64 %t189, i64 %t190, i64 %t191, i64 %t192, i64 %t193, i64 %t194, i64 %t195, i64 %t196, i64 %t197, i64 %t198, i64 %t199, i64 %t200)
%$lv$12.s202 = alloca i64
store i64 %t201, i64* %$lv$12.s202
%t203 = load i64, i64* %$lv$12.s202
%t204 = call i64 @ax_get_p(i64 %t203, i64 1, i64 ptrtoint ([106 x i8]* @.str62 to i64), i64 213)
%dhit.s205 = alloca i64
store i64 %t204, i64* %dhit.s205
%t206 = load i64, i64* %$lv$12.s202
%t207 = call i64 @ax_get_p(i64 %t206, i64 3, i64 ptrtoint ([106 x i8]* @.str63 to i64), i64 213)
%maxd.s208 = alloca i64
store i64 %t207, i64* %maxd.s208
%t209 = load i64, i64* %$lv$12.s202
%t210 = call i64 @ax_get_p(i64 %t209, i64 5, i64 ptrtoint ([106 x i8]* @.str64 to i64), i64 213)
%stop.s211 = alloca i64
store i64 %t210, i64* %stop.s211
%t212 = load i64, i64* %head.a
%t214 = and i64 %t212, 3
%t215 = trunc i64 %t214 to i1
br i1 %t215, label %gfx213, label %gdy213
gfx213:
%t216 = add i64 3, -1
%t217 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t212, i64 %t216)
%t218 = extractvalue {i64, i1} %t217, 0
%t219 = extractvalue {i64, i1} %t217, 1
br i1 %t219, label %axtrap220, label %axok220
axtrap220:
%t221 = getelementptr [273 x i8], [273 x i8]* @.str65, i64 0, i64 0
%t222 = ptrtoint i8* %t221 to i64
%t223 = call i64 @ax_str_new(i64 %t222, i64 273)
%t224 = call i64 @ax_cap_dead(i64 %t223)
unreachable
axok220:
br label %gfe213
gfe213:
br label %gj213
gdy213:
%t225 = call i64 @ax_arith_ok(i64 1, i64 %t212, i64 3)
%t226 = icmp eq i64 %t225, 1
br i1 %t226, label %axdtrap227, label %axdok227
axdtrap227:
%t228 = getelementptr [276 x i8], [276 x i8]* @.str66, i64 0, i64 0
%t229 = ptrtoint i8* %t228 to i64
%t230 = call i64 @ax_str_new(i64 %t229, i64 276)
%t231 = call i64 @ax_cap_dead(i64 %t230)
unreachable
axdok227:
%t232 = call i64 @ax_arith_add(i64 %t212, i64 3)
br label %gde213
gde213:
br label %gj213
gj213:
%t233 = phi i64 [ %t218, %gfe213 ], [ %t232, %gde213 ]
%head.s234 = alloca i64
store i64 %t233, i64* %head.s234
%$ld$6.s235 = alloca i64
store i64 1, i64* %$ld$6.s235
%t236 = call i64 @ax_list()
%t237 = load i64, i64* %dhit.s205
%t238 = call i64 @ax_push(i64 %t236, i64 %t237)
%t239 = load i64, i64* %head.s234
%t240 = call i64 @ax_push(i64 %t238, i64 %t239)
%t241 = load i64, i64* %maxd.s208
%t242 = call i64 @ax_push(i64 %t240, i64 %t241)
%t243 = load i64, i64* %stop.s211
%t244 = call i64 @ax_push(i64 %t242, i64 %t243)
%t245 = call i64 @ax_push(i64 %t244, i64 1)
%$lp$6246 = alloca i64
store i64 %t245, i64* %$lp$6246
%t247 = load i64, i64* %$lp$6246
store i64 %t247, i64* %tryr33
br label %tryx33
abdead248:
store i64 1, i64* %tryr33
br label %tryx33
tryx33:
%t249 = load i64, i64* %tryr33
%$lr$6.s250 = alloca i64
store i64 %t249, i64* %$lr$6.s250
%t251 = load i64, i64* %$lr$6.s250
%t252 = call i64 @ax_get_p(i64 %t251, i64 9, i64 ptrtoint ([125 x i8]* @.str67 to i64), i64 251)
%t253 = call i64 @ax_eq(i64 %t252, i64 3)
%t254 = icmp ne i64 %t253, 1
%res255 = alloca i64
br i1 %t254, label %then255, label %else255
then255:
%t256 = load i64, i64* %$lr$6.s250
store i64 %t256, i64* %res255
br label %end255
else255:
%t257 = load i64, i64* %$lr$6.s250
%t258 = call i64 @ax_get_p(i64 %t257, i64 1, i64 ptrtoint ([125 x i8]* @.str68 to i64), i64 251)
%t259 = load i64, i64* %$lr$6.s250
%t260 = call i64 @ax_get_p(i64 %t259, i64 3, i64 ptrtoint ([125 x i8]* @.str69 to i64), i64 251)
%t261 = load i64, i64* %$lr$6.s250
%t262 = call i64 @ax_get_p(i64 %t261, i64 5, i64 ptrtoint ([125 x i8]* @.str70 to i64), i64 251)
%t263 = load i64, i64* %$lr$6.s250
%t264 = call i64 @ax_get_p(i64 %t263, i64 7, i64 ptrtoint ([125 x i8]* @.str71 to i64), i64 251)
%t265 = load i64, i64* %depth.a
%t266 = load i64, i64* %expanded.a
%t267 = load i64, i64* %index.a
%t268 = load i64, i64* %next.a
%t269 = load i64, i64* %opts.a
%t270 = load i64, i64* %parent.a
%t271 = load i64, i64* %states.a
%t272 = load i64, i64* %succs.a
%t273 = load i64, i64* %t0.a
%t274 = call i64 @ax_$loop$mc_graph$6(i64 %t258, i64 %t260, i64 %t262, i64 %t264, i64 %t265, i64 %t266, i64 %t267, i64 %t268, i64 %t269, i64 %t270, i64 %t271, i64 %t272, i64 %t273)
store i64 %t274, i64* %res255
br label %end255
end255:
%t275 = load i64, i64* %res255
store i64 %t275, i64* %res32
br label %end32
else32:
%t276 = call i64 @ax_list()
%t277 = load i64, i64* %dhit.a
%t278 = call i64 @ax_push(i64 %t276, i64 %t277)
%t279 = load i64, i64* %head.a
%t280 = call i64 @ax_push(i64 %t278, i64 %t279)
%t281 = load i64, i64* %maxd.a
%t282 = call i64 @ax_push(i64 %t280, i64 %t281)
%t283 = load i64, i64* %stop.a
%t284 = call i64 @ax_push(i64 %t282, i64 %t283)
store i64 %t284, i64* %res32
br label %end32
end32:
%t285 = load i64, i64* %res32
ret i64 %t285
}
define i64 @ax_$loop$mc_judge_deadlock$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%bad.a = alloca i64
store i64 %p0, i64* %bad.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%expanded.a = alloca i64
store i64 %p2, i64* %expanded.a
%succs.a = alloca i64
store i64 %p3, i64* %succs.a
%t0 = load i64, i64* %bad.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%lres5 = alloca i64
%t6 = icmp ne i64 %t4, 1
br i1 %t6, label %lb5, label %lsc5
lb5:
%t7 = load i64, i64* %i.a
%t8 = load i64, i64* %succs.a
%t9 = call i64 @ax_len(i64 %t8)
%t10 = icmp slt i64 %t7, %t9
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%t15 = zext i1 %t14 to i64
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
store i64 %t17, i64* %lres5
br label %lend5
lsc5:
store i64 1, i64* %lres5
br label %lend5
lend5:
%t18 = load i64, i64* %lres5
%t19 = icmp ne i64 %t18, 1
%res20 = alloca i64
br i1 %t19, label %then20, label %else20
then20:
%t21 = load i64, i64* %expanded.a
%t22 = load i64, i64* %i.a
%t23 = call i64 @ax_get_p(i64 %t21, i64 %t22, i64 ptrtoint ([161 x i8]* @.str72 to i64), i64 323)
%t24 = call i64 @ax_eq(i64 %t23, i64 3)
%lres25 = alloca i64
%t26 = icmp ne i64 %t24, 1
br i1 %t26, label %lb25, label %lsc25
lb25:
%t27 = load i64, i64* %succs.a
%t28 = load i64, i64* %i.a
%t29 = call i64 @ax_get_p(i64 %t27, i64 %t28, i64 ptrtoint ([190 x i8]* @.str73 to i64), i64 381)
%t30 = call i64 @ax_len(i64 %t29)
%t31 = icmp eq i64 %t30, 1
%t32 = zext i1 %t31 to i64
%t33 = shl i64 %t32, 1
%t34 = or i64 %t33, 1
%t35 = icmp ne i64 %t34, 1
%t36 = zext i1 %t35 to i64
%t37 = shl i64 %t36, 1
%t38 = or i64 %t37, 1
store i64 %t38, i64* %lres25
br label %lend25
lsc25:
store i64 1, i64* %lres25
br label %lend25
lend25:
%t39 = load i64, i64* %lres25
%t40 = icmp ne i64 %t39, 1
%res41 = alloca i64
br i1 %t40, label %then41, label %else41
then41:
%t42 = load i64, i64* %i.a
%bad.s43 = alloca i64
store i64 %t42, i64* %bad.s43
%$pd$3.s44 = alloca i64
store i64 1, i64* %$pd$3.s44
%t45 = load i64, i64* %bad.s43
%bad.s46 = alloca i64
store i64 %t45, i64* %bad.s46
%$pd$2.s47 = alloca i64
store i64 1, i64* %$pd$2.s47
%t48 = load i64, i64* %bad.s46
store i64 %t48, i64* %res41
br label %end41
else41:
%$pd$4.s49 = alloca i64
store i64 1, i64* %$pd$4.s49
%t50 = load i64, i64* %bad.a
store i64 %t50, i64* %res41
br label %end41
end41:
%t51 = load i64, i64* %res41
%bad.s52 = alloca i64
store i64 %t51, i64* %bad.s52
%t53 = load i64, i64* %i.a
%t54 = add i64 3, -1
%t55 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t53, i64 %t54)
%t56 = extractvalue {i64, i1} %t55, 0
%t57 = extractvalue {i64, i1} %t55, 1
br i1 %t57, label %axtrap58, label %axok58
axtrap58:
%t59 = getelementptr [264 x i8], [264 x i8]* @.str74, i64 0, i64 0
%t60 = ptrtoint i8* %t59 to i64
%t61 = call i64 @ax_str_new(i64 %t60, i64 264)
%t62 = call i64 @ax_cap_dead(i64 %t61)
unreachable
axok58:
%i.s63 = alloca i64
store i64 %t56, i64* %i.s63
%$ld$1.s64 = alloca i64
store i64 1, i64* %$ld$1.s64
%t65 = load i64, i64* %bad.s52
%t66 = load i64, i64* %i.s63
%t67 = load i64, i64* %expanded.a
%t68 = load i64, i64* %succs.a
%t69 = call i64 @ax_$loop$mc_judge_deadlock$1(i64 %t65, i64 %t66, i64 %t67, i64 %t68)
store i64 %t69, i64* %res20
br label %end20
else20:
%t70 = call i64 @ax_list()
%t71 = load i64, i64* %bad.a
%t72 = call i64 @ax_push(i64 %t70, i64 %t71)
%t73 = load i64, i64* %i.a
%t74 = call i64 @ax_push(i64 %t72, i64 %t73)
store i64 %t74, i64* %res20
br label %end20
end20:
%t75 = load i64, i64* %res20
ret i64 %t75
}
define i64 @ax_$loop$mc_judge_inv$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%bad.a = alloca i64
store i64 %p0, i64* %bad.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%pred.a = alloca i64
store i64 %p2, i64* %pred.a
%states.a = alloca i64
store i64 %p3, i64* %states.a
%t0 = load i64, i64* %bad.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%lres5 = alloca i64
%t6 = icmp ne i64 %t4, 1
br i1 %t6, label %lb5, label %lsc5
lb5:
%t7 = load i64, i64* %i.a
%t8 = load i64, i64* %states.a
%t9 = call i64 @ax_len(i64 %t8)
%t10 = icmp slt i64 %t7, %t9
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%t15 = zext i1 %t14 to i64
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
store i64 %t17, i64* %lres5
br label %lend5
lsc5:
store i64 1, i64* %lres5
br label %lend5
lend5:
%t18 = load i64, i64* %lres5
%t19 = icmp ne i64 %t18, 1
%res20 = alloca i64
br i1 %t19, label %then20, label %else20
then20:
%t21 = load i64, i64* %pred.a
%t22 = call i64 @ax_closure_fn(i64 %t21)
%t23 = call i64 @ax_closure_chk(i64 %t21, i64 5)
%t24 = inttoptr i64 %t22 to i64 (i64, i64)*
%t25 = load i64, i64* %states.a
%t26 = load i64, i64* %i.a
%t27 = call i64 @ax_get_p(i64 %t25, i64 %t26, i64 ptrtoint ([149 x i8]* @.str75 to i64), i64 299)
%t28 = call i64 %t24(i64 %t21, i64 %t27)
%t29 = icmp ne i64 %t28, 1
%res30 = alloca i64
br i1 %t29, label %then30, label %else30
then30:
%$pd$2.s31 = alloca i64
store i64 1, i64* %$pd$2.s31
%t32 = load i64, i64* %bad.a
store i64 %t32, i64* %res30
br label %end30
else30:
%t33 = load i64, i64* %i.a
%bad.s34 = alloca i64
store i64 %t33, i64* %bad.s34
%$pd$3.s35 = alloca i64
store i64 1, i64* %$pd$3.s35
%t36 = load i64, i64* %bad.s34
store i64 %t36, i64* %res30
br label %end30
end30:
%t37 = load i64, i64* %res30
%bad.s38 = alloca i64
store i64 %t37, i64* %bad.s38
%t39 = load i64, i64* %i.a
%t40 = add i64 3, -1
%t41 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t39, i64 %t40)
%t42 = extractvalue {i64, i1} %t41, 0
%t43 = extractvalue {i64, i1} %t41, 1
br i1 %t43, label %axtrap44, label %axok44
axtrap44:
%t45 = getelementptr [264 x i8], [264 x i8]* @.str76, i64 0, i64 0
%t46 = ptrtoint i8* %t45 to i64
%t47 = call i64 @ax_str_new(i64 %t46, i64 264)
%t48 = call i64 @ax_cap_dead(i64 %t47)
unreachable
axok44:
%i.s49 = alloca i64
store i64 %t42, i64* %i.s49
%$ld$1.s50 = alloca i64
store i64 1, i64* %$ld$1.s50
%t51 = load i64, i64* %bad.s38
%t52 = load i64, i64* %i.s49
%t53 = load i64, i64* %pred.a
%t54 = load i64, i64* %states.a
%t55 = call i64 @ax_$loop$mc_judge_inv$1(i64 %t51, i64 %t52, i64 %t53, i64 %t54)
store i64 %t55, i64* %res20
br label %end20
else20:
%t56 = call i64 @ax_list()
%t57 = load i64, i64* %bad.a
%t58 = call i64 @ax_push(i64 %t56, i64 %t57)
%t59 = load i64, i64* %i.a
%t60 = call i64 @ax_push(i64 %t58, i64 %t59)
store i64 %t60, i64* %res20
br label %end20
end20:
%t61 = load i64, i64* %res20
ret i64 %t61
}
define i64 @ax_$loop$mc_report$1(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%$i$1.a = alloca i64
store i64 %p0, i64* %$i$1.a
%$b$1.a = alloca i64
store i64 %p1, i64* %$b$1.a
%$xs$1.a = alloca i64
store i64 %p2, i64* %$xs$1.a
%bad.a = alloca i64
store i64 %p3, i64* %bad.a
%rs.a = alloca i64
store i64 %p4, i64* %rs.a
%t0 = load i64, i64* %$i$1.a
%t1 = load i64, i64* %$b$1.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %$xs$1.a
%t9 = load i64, i64* %$i$1.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([98 x i8]* @.str77 to i64), i64 197)
%x.s11 = alloca i64
store i64 %t10, i64* %x.s11
%t12 = load i64, i64* %x.s11
%t13 = call i64 @ax_cast_nom(i64 %t12, i64 ptrtoint ([10 x i8]* @.str78 to i64), i64 21)
%t14 = icmp ne i64 %t13, 1
br i1 %t14, label %castok15, label %castbad15
castbad15:
%t16 = call i64 @ax_cast_die(i64 %t12, i64 ptrtoint ([114 x i8]* @.str79 to i64), i64 229, i64 ptrtoint ([131 x i8]* @.str80 to i64), i64 263)
unreachable
castok15:
%r.s17 = alloca i64
store i64 %t12, i64* %r.s17
%t18 = load i64, i64* %r.s17
%t19 = call i64 @ax_mc_line(i64 %t18)
%t20 = call i64 @ax_display(i64 %t19)
%t21 = call i64 @ax_print(i64 %t20)
%$stmt$2676.s22 = alloca i64
store i64 %t19, i64* %$stmt$2676.s22
%t23 = load i64, i64* %r.s17
%t24 = call i64 @ax_field_chk(i64 %t23, i64 3)
%t25 = getelementptr [8 x i8], [8 x i8]* @.str81, i64 0, i64 0
%t26 = ptrtoint i8* %t25 to i64
%t27 = call i64 @ax_str_new(i64 %t26, i64 8)
%t28 = call i64 @ax_eq(i64 %t24, i64 %t27)
%t29 = icmp ne i64 %t28, 1
%res30 = alloca i64
br i1 %t29, label %then30, label %else30
then30:
%t31 = load i64, i64* %bad.a
%t32 = add i64 3, -1
%t33 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t31, i64 %t32)
%t34 = extractvalue {i64, i1} %t33, 0
%t35 = extractvalue {i64, i1} %t33, 1
br i1 %t35, label %axtrap36, label %axok36
axtrap36:
%t37 = getelementptr [278 x i8], [278 x i8]* @.str82, i64 0, i64 0
%t38 = ptrtoint i8* %t37 to i64
%t39 = call i64 @ax_str_new(i64 %t38, i64 278)
%t40 = call i64 @ax_cap_dead(i64 %t39)
unreachable
axok36:
%bad.s41 = alloca i64
store i64 %t34, i64* %bad.s41
%i.s42 = alloca i64
store i64 1, i64* %i.s42
%t43 = load i64, i64* %r.s17
%t44 = call i64 @ax_field_chk(i64 %t43, i64 9)
%$xv$4.s45 = alloca i64
store i64 %t44, i64* %$xv$4.s45
%t46 = load i64, i64* %$xv$4.s45
%t47 = call i64 @ax_len(i64 %t46)
%t48 = load i64, i64* %$xv$4.s45
%t49 = load i64, i64* %i.s42
%t50 = load i64, i64* %r.s17
%t51 = call i64 @ax_$loop$mc_report$4(i64 1, i64 %t47, i64 %t48, i64 %t49, i64 %t50)
%i.s52 = alloca i64
store i64 %t51, i64* %i.s52
%t53 = load i64, i64* %r.s17
%t54 = call i64 @ax_field_chk(i64 %t53, i64 11)
%t56 = and i64 %t54, 1
%t57 = trunc i64 %t56 to i1
br i1 %t57, label %gfx55, label %gdy55
gfx55:
%t58 = icmp sge i64 %t54, 1
%t59 = zext i1 %t58 to i64
%t60 = shl i64 %t59, 1
%t61 = or i64 %t60, 1
br label %gfe55
gfe55:
br label %gj55
gdy55:
%t62 = call i64 @ax_arith_ok(i64 5, i64 %t54, i64 1)
%t63 = icmp eq i64 %t62, 1
br i1 %t63, label %axdtrap64, label %axdok64
axdtrap64:
%t65 = getelementptr [282 x i8], [282 x i8]* @.str83, i64 0, i64 0
%t66 = ptrtoint i8* %t65 to i64
%t67 = call i64 @ax_str_new(i64 %t66, i64 282)
%t68 = call i64 @ax_cap_dead(i64 %t67)
unreachable
axdok64:
%t69 = call i64 @ax_ord_ge(i64 %t54, i64 1)
br label %gde55
gde55:
br label %gj55
gj55:
%t70 = phi i64 [ %t61, %gfe55 ], [ %t69, %gde55 ]
%t71 = icmp ne i64 %t70, 1
%res72 = alloca i64
br i1 %t71, label %then72, label %else72
then72:
%t73 = getelementptr [8 x i8], [8 x i8]* @.str84, i64 0, i64 0
%t74 = ptrtoint i8* %t73 to i64
%t75 = call i64 @ax_str_new(i64 %t74, i64 8)
%t76 = load i64, i64* %r.s17
%t77 = call i64 @ax_field_chk(i64 %t76, i64 9)
%t78 = call i64 @ax_len(i64 %t77)
%t79 = add i64 3, -1
%t80 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t78, i64 %t79)
%t81 = extractvalue {i64, i1} %t80, 0
%t82 = extractvalue {i64, i1} %t80, 1
br i1 %t82, label %axtrap83, label %axok83
axtrap83:
%t84 = getelementptr [358 x i8], [358 x i8]* @.str85, i64 0, i64 0
%t85 = ptrtoint i8* %t84 to i64
%t86 = call i64 @ax_str_new(i64 %t85, i64 358)
%t87 = call i64 @ax_cap_dead(i64 %t86)
unreachable
axok83:
%t88 = call i64 @ax_to_str(i64 %t81)
%t89 = getelementptr [4 x i8], [4 x i8]* @.str86, i64 0, i64 0
%t90 = ptrtoint i8* %t89 to i64
%t91 = call i64 @ax_str_new(i64 %t90, i64 4)
%t92 = load i64, i64* %r.s17
%t93 = call i64 @ax_field_chk(i64 %t92, i64 11)
%t94 = call i64 @ax_to_str(i64 %t93)
%t95 = getelementptr [1 x i8], [1 x i8]* @.str87, i64 0, i64 0
%t96 = ptrtoint i8* %t95 to i64
%t97 = call i64 @ax_str_new(i64 %t96, i64 1)
%t98 = call i64 @ax_concat(i64 %t94, i64 %t97)
%t99 = call i64 @ax_concat(i64 %t91, i64 %t98)
%t100 = call i64 @ax_concat(i64 %t88, i64 %t99)
%t101 = call i64 @ax_concat(i64 %t75, i64 %t100)
%t102 = call i64 @ax_display(i64 %t101)
%t103 = call i64 @ax_print(i64 %t102)
%$stmt$2737.s104 = alloca i64
store i64 %t101, i64* %$stmt$2737.s104
store i64 1, i64* %res72
br label %end72
else72:
store i64 1, i64* %res72
br label %end72
end72:
%t105 = load i64, i64* %res72
%$pd$3.s106 = alloca i64
store i64 %t105, i64* %$pd$3.s106
%t107 = load i64, i64* %bad.s41
%bad.s108 = alloca i64
store i64 %t107, i64* %bad.s108
%$pd$2.s109 = alloca i64
store i64 1, i64* %$pd$2.s109
%t110 = load i64, i64* %bad.s108
store i64 %t110, i64* %res30
br label %end30
else30:
%$pd$5.s111 = alloca i64
store i64 1, i64* %$pd$5.s111
%t112 = load i64, i64* %bad.a
store i64 %t112, i64* %res30
br label %end30
end30:
%t113 = load i64, i64* %res30
%bad.s114 = alloca i64
store i64 %t113, i64* %bad.s114
%t115 = load i64, i64* %$i$1.a
%t116 = add i64 %t115, 2
%t117 = load i64, i64* %$b$1.a
%t118 = load i64, i64* %$xs$1.a
%t119 = load i64, i64* %bad.s114
%t120 = load i64, i64* %rs.a
%t121 = call i64 @ax_$loop$mc_report$1(i64 %t116, i64 %t117, i64 %t118, i64 %t119, i64 %t120)
store i64 %t121, i64* %res7
br label %end7
else7:
%t122 = load i64, i64* %bad.a
store i64 %t122, i64* %res7
br label %end7
end7:
%t123 = load i64, i64* %res7
ret i64 %t123
}
define i64 @ax_$loop$mc_report$4(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%$i$4.a = alloca i64
store i64 %p0, i64* %$i$4.a
%$b$4.a = alloca i64
store i64 %p1, i64* %$b$4.a
%$xs$4.a = alloca i64
store i64 %p2, i64* %$xs$4.a
%i.a = alloca i64
store i64 %p3, i64* %i.a
%r.a = alloca i64
store i64 %p4, i64* %r.a
%t0 = load i64, i64* %$i$4.a
%t1 = load i64, i64* %$b$4.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %$xs$4.a
%t9 = load i64, i64* %$i$4.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([120 x i8]* @.str88 to i64), i64 241)
%s.s11 = alloca i64
store i64 %t10, i64* %s.s11
%t12 = load i64, i64* %i.a
%t13 = load i64, i64* %r.a
%t14 = call i64 @ax_field_chk(i64 %t13, i64 11)
%t15 = call i64 @ax_eq(i64 %t12, i64 %t14)
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = getelementptr [16 x i8], [16 x i8]* @.str89, i64 0, i64 0
%t19 = ptrtoint i8* %t18 to i64
%t20 = call i64 @ax_str_new(i64 %t19, i64 16)
store i64 %t20, i64* %res17
br label %end17
else17:
%t21 = getelementptr [0 x i8], [0 x i8]* @.str90, i64 0, i64 0
%t22 = ptrtoint i8* %t21 to i64
%t23 = call i64 @ax_str_new(i64 %t22, i64 0)
store i64 %t23, i64* %res17
br label %end17
end17:
%t24 = load i64, i64* %res17
%mark.s25 = alloca i64
store i64 %t24, i64* %mark.s25
%t26 = getelementptr [2 x i8], [2 x i8]* @.str91, i64 0, i64 0
%t27 = ptrtoint i8* %t26 to i64
%t28 = call i64 @ax_str_new(i64 %t27, i64 2)
%t29 = load i64, i64* %i.a
%t30 = call i64 @ax_to_str(i64 %t29)
%t31 = getelementptr [2 x i8], [2 x i8]* @.str92, i64 0, i64 0
%t32 = ptrtoint i8* %t31 to i64
%t33 = call i64 @ax_str_new(i64 %t32, i64 2)
%t34 = load i64, i64* %s.s11
%t35 = call i64 @ax_to_str(i64 %t34)
%t36 = call i64 @ax_to_str(i64 %t35)
%t37 = load i64, i64* %mark.s25
%t38 = call i64 @ax_to_str(i64 %t37)
%t39 = call i64 @ax_concat(i64 %t36, i64 %t38)
%t40 = call i64 @ax_concat(i64 %t33, i64 %t39)
%t41 = call i64 @ax_concat(i64 %t30, i64 %t40)
%t42 = call i64 @ax_concat(i64 %t28, i64 %t41)
%t43 = call i64 @ax_display(i64 %t42)
%t44 = call i64 @ax_print(i64 %t43)
%$stmt$2726.s45 = alloca i64
store i64 %t42, i64* %$stmt$2726.s45
%t46 = load i64, i64* %i.a
%t47 = add i64 3, -1
%t48 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t46, i64 %t47)
%t49 = extractvalue {i64, i1} %t48, 0
%t50 = extractvalue {i64, i1} %t48, 1
br i1 %t50, label %axtrap51, label %axok51
axtrap51:
%t52 = getelementptr [280 x i8], [280 x i8]* @.str93, i64 0, i64 0
%t53 = ptrtoint i8* %t52 to i64
%t54 = call i64 @ax_str_new(i64 %t53, i64 280)
%t55 = call i64 @ax_cap_dead(i64 %t54)
unreachable
axok51:
%i.s56 = alloca i64
store i64 %t49, i64* %i.s56
%$ld$4.s57 = alloca i64
store i64 1, i64* %$ld$4.s57
%t58 = load i64, i64* %$i$4.a
%t59 = add i64 %t58, 2
%t60 = load i64, i64* %$b$4.a
%t61 = load i64, i64* %$xs$4.a
%t62 = load i64, i64* %i.s56
%t63 = load i64, i64* %r.a
%t64 = call i64 @ax_$loop$mc_report$4(i64 %t59, i64 %t60, i64 %t61, i64 %t62, i64 %t63)
store i64 %t64, i64* %res7
br label %end7
else7:
%t65 = load i64, i64* %i.a
store i64 %t65, i64* %res7
br label %end7
end7:
%t66 = load i64, i64* %res7
ret i64 %t66
}
define i64 @ax_main() {
entry:
%t0 = getelementptr [2 x i8], [2 x i8]* @.str94, i64 0, i64 0
%t1 = ptrtoint i8* %t0 to i64
%t2 = call i64 @ax_str_new(i64 %t1, i64 2)
%t3 = call i64 @ax_ctor(i64 %t2, i64 7, i64 1, i64 1, i64 1)
%start.s4 = alloca i64
store i64 %t3, i64* %start.s4
%t5 = call i64 @ax_list()
%t6 = load i64, i64* %start.s4
%t7 = call i64 @ax_push(i64 %t5, i64 %t6)
%t8 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_fnref$next to i64), i64 1, i64 5)
%t9 = call i64 @ax_cast_tag(i64 %t8, i64 11)
%t10 = icmp ne i64 %t9, 1
br i1 %t10, label %castok11, label %castbad11
castbad11:
%t12 = call i64 @ax_cast_die(i64 %t8, i64 ptrtoint ([125 x i8]* @.str95 to i64), i64 251, i64 ptrtoint ([208 x i8]* @.str96 to i64), i64 417)
unreachable
castok11:
%t13 = call i64 @ax_list()
%t14 = call i64 @ax_list()
%t15 = getelementptr [16 x i8], [16 x i8]* @.str97, i64 0, i64 0
%t16 = ptrtoint i8* %t15 to i64
%t17 = call i64 @ax_str_new(i64 %t16, i64 16)
%t18 = call i64 @ax_push(i64 %t14, i64 %t17)
%t19 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_fnref$mutual_exclusion to i64), i64 1, i64 5)
%t20 = call i64 @ax_push(i64 %t18, i64 %t19)
%t21 = call i64 @ax_push(i64 %t13, i64 %t20)
%t22 = call i64 @ax_mc_opts()
%t23 = call i64 @ax_mc_check(i64 %t7, i64 %t8, i64 %t21, i64 %t22)
%results.s24 = alloca i64
store i64 %t23, i64* %results.s24
%t25 = load i64, i64* %results.s24
%t26 = call i64 @ax_mc_report(i64 %t25)
ret i64 %t26
}
define i64 @ax_mc_add(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4, i64 %p5, i64 %p6, i64 %p7, i64 %p8, i64 %p9) {
entry:
%states.a = alloca i64
store i64 %p0, i64* %states.a
%parent.a = alloca i64
store i64 %p1, i64* %parent.a
%depth.a = alloca i64
store i64 %p2, i64* %depth.a
%succs.a = alloca i64
store i64 %p3, i64* %succs.a
%expanded.a = alloca i64
store i64 %p4, i64* %expanded.a
%index.a = alloca i64
store i64 %p5, i64* %index.a
%s.a = alloca i64
store i64 %p6, i64* %s.a
%k.a = alloca i64
store i64 %p7, i64* %k.a
%par.a = alloca i64
store i64 %p8, i64* %par.a
%d.a = alloca i64
store i64 %p9, i64* %d.a
%t0 = load i64, i64* %states.a
%t1 = call i64 @ax_len(i64 %t0)
%i.s2 = alloca i64
store i64 %t1, i64* %i.s2
%t3 = load i64, i64* %states.a
%t4 = load i64, i64* %s.a
%t5 = call i64 @ax_push(i64 %t3, i64 %t4)
%$stmt$413.s6 = alloca i64
store i64 %t5, i64* %$stmt$413.s6
%t7 = load i64, i64* %parent.a
%t8 = load i64, i64* %par.a
%t9 = call i64 @ax_push(i64 %t7, i64 %t8)
%$stmt$419.s10 = alloca i64
store i64 %t9, i64* %$stmt$419.s10
%t11 = load i64, i64* %depth.a
%t12 = load i64, i64* %d.a
%t13 = call i64 @ax_push(i64 %t11, i64 %t12)
%$stmt$425.s14 = alloca i64
store i64 %t13, i64* %$stmt$425.s14
%t15 = load i64, i64* %succs.a
%t16 = call i64 @ax_list()
%t17 = call i64 @ax_push(i64 %t15, i64 %t16)
%$stmt$431.s18 = alloca i64
store i64 %t17, i64* %$stmt$431.s18
%t19 = load i64, i64* %expanded.a
%t20 = call i64 @ax_push(i64 %t19, i64 1)
%$stmt$439.s21 = alloca i64
store i64 %t20, i64* %$stmt$439.s21
%t22 = load i64, i64* %index.a
%t23 = load i64, i64* %k.a
%t24 = call i64 @ax_has(i64 %t22, i64 %t23)
%t25 = icmp ne i64 %t24, 1
%res26 = alloca i64
br i1 %t25, label %then26, label %else26
then26:
%t27 = load i64, i64* %index.a
%t28 = load i64, i64* %k.a
%t29 = call i64 @ax_get_p(i64 %t27, i64 %t28, i64 ptrtoint ([121 x i8]* @.str98 to i64), i64 243)
%t30 = load i64, i64* %i.s2
%t31 = call i64 @ax_push(i64 %t29, i64 %t30)
%$stmt$453.s32 = alloca i64
store i64 %t31, i64* %$stmt$453.s32
store i64 1, i64* %res26
br label %end26
else26:
%t33 = load i64, i64* %index.a
%t34 = load i64, i64* %k.a
%t35 = call i64 @ax_list()
%t36 = load i64, i64* %i.s2
%t37 = call i64 @ax_push(i64 %t35, i64 %t36)
%t38 = call i64 @ax_insert(i64 %t33, i64 %t34, i64 %t37)
%$stmt$468.s39 = alloca i64
store i64 %t38, i64* %$stmt$468.s39
store i64 1, i64* %res26
br label %end26
end26:
%t40 = load i64, i64* %res26
%$stmt$445.s41 = alloca i64
store i64 %t40, i64* %$stmt$445.s41
%t42 = load i64, i64* %i.s2
ret i64 %t42
}
define i64 @ax_mc_chain(i64 %p0, i64 %p1, i64 %p2) {
entry:
%states.a = alloca i64
store i64 %p0, i64* %states.a
%parent.a = alloca i64
store i64 %p1, i64* %parent.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%t0 = call i64 @ax_list()
%rev.s1 = alloca i64
store i64 %t0, i64* %rev.s1
%t2 = load i64, i64* %i.a
%j.s3 = alloca i64
store i64 %t2, i64* %j.s3
%t4 = load i64, i64* %j.s3
%t5 = load i64, i64* %rev.s1
%t6 = load i64, i64* %parent.a
%t7 = load i64, i64* %states.a
%t8 = call i64 @ax_$loop$mc_chain$1(i64 %t4, i64 %t5, i64 %t6, i64 %t7)
%$lv$1.s9 = alloca i64
store i64 %t8, i64* %$lv$1.s9
%t10 = load i64, i64* %$lv$1.s9
%t11 = call i64 @ax_get_p(i64 %t10, i64 1, i64 ptrtoint ([99 x i8]* @.str99 to i64), i64 199)
%j.s12 = alloca i64
store i64 %t11, i64* %j.s12
%t13 = load i64, i64* %$lv$1.s9
%t14 = call i64 @ax_get_p(i64 %t13, i64 3, i64 ptrtoint ([99 x i8]* @.str100 to i64), i64 199)
%rev.s15 = alloca i64
store i64 %t14, i64* %rev.s15
%t16 = call i64 @ax_list()
%out.s17 = alloca i64
store i64 %t16, i64* %out.s17
%t18 = load i64, i64* %rev.s15
%t19 = call i64 @ax_len(i64 %t18)
%t20 = add i64 3, -1
%t21 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t19, i64 %t20)
%t22 = extractvalue {i64, i1} %t21, 0
%t23 = extractvalue {i64, i1} %t21, 1
br i1 %t23, label %axtrap24, label %axok24
axtrap24:
%t25 = getelementptr [271 x i8], [271 x i8]* @.str101, i64 0, i64 0
%t26 = ptrtoint i8* %t25 to i64
%t27 = call i64 @ax_str_new(i64 %t26, i64 271)
%t28 = call i64 @ax_cap_dead(i64 %t27)
unreachable
axok24:
%k.s29 = alloca i64
store i64 %t22, i64* %k.s29
%t30 = load i64, i64* %k.s29
%t31 = load i64, i64* %out.s17
%t32 = load i64, i64* %rev.s15
%t33 = call i64 @ax_$loop$mc_chain$2(i64 %t30, i64 %t31, i64 %t32)
%$lv$2.s34 = alloca i64
store i64 %t33, i64* %$lv$2.s34
%t35 = load i64, i64* %$lv$2.s34
%t36 = call i64 @ax_get_p(i64 %t35, i64 1, i64 ptrtoint ([99 x i8]* @.str102 to i64), i64 199)
%k.s37 = alloca i64
store i64 %t36, i64* %k.s37
%t38 = load i64, i64* %$lv$2.s34
%t39 = call i64 @ax_get_p(i64 %t38, i64 3, i64 ptrtoint ([99 x i8]* @.str103 to i64), i64 199)
%out.s40 = alloca i64
store i64 %t39, i64* %out.s40
%t41 = load i64, i64* %out.s40
ret i64 %t41
}
define i64 @ax_mc_check(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%inits.a = alloca i64
store i64 %p0, i64* %inits.a
%next.a = alloca i64
store i64 %p1, i64* %next.a
%invs.a = alloca i64
store i64 %p2, i64* %invs.a
%opts.a = alloca i64
store i64 %p3, i64* %opts.a
%t0 = load i64, i64* %inits.a
%t1 = load i64, i64* %next.a
%t2 = load i64, i64* %opts.a
%t3 = call i64 @ax_mc_graph(i64 %t0, i64 %t1, i64 %t2)
%t4 = load i64, i64* %invs.a
%t5 = load i64, i64* %opts.a
%t6 = call i64 @ax_field_chk(i64 %t5, i64 7)
%t7 = call i64 @ax_mc_check_g(i64 %t3, i64 %t4, i64 %t6)
ret i64 %t7
}
define i64 @ax_mc_check_g(i64 %p0, i64 %p1, i64 %p2) {
entry:
%g.a = alloca i64
store i64 %p0, i64* %g.a
%invs.a = alloca i64
store i64 %p1, i64* %invs.a
%deadlock.a = alloca i64
store i64 %p2, i64* %deadlock.a
%t0 = call i64 @ax_list()
%out.s1 = alloca i64
store i64 %t0, i64* %out.s1
%t2 = load i64, i64* %invs.a
%t3 = call i64 @ax_len(i64 %t2)
%t4 = load i64, i64* %invs.a
%t5 = load i64, i64* %out.s1
%t6 = load i64, i64* %g.a
%t7 = load i64, i64* %invs.a
%t8 = call i64 @ax_$loop$mc_check_g$1(i64 1, i64 %t3, i64 %t4, i64 %t5, i64 %t6, i64 %t7)
%out.s9 = alloca i64
store i64 %t8, i64* %out.s9
%t10 = load i64, i64* %deadlock.a
%t11 = icmp ne i64 %t10, 1
%res12 = alloca i64
br i1 %t11, label %then12, label %else12
then12:
%t13 = load i64, i64* %out.s9
%t14 = load i64, i64* %g.a
%t15 = call i64 @ax_mc_judge_deadlock(i64 %t14)
%t16 = call i64 @ax_push(i64 %t13, i64 %t15)
%out.s17 = alloca i64
store i64 %t16, i64* %out.s17
%$pd$3.s18 = alloca i64
store i64 1, i64* %$pd$3.s18
%t19 = load i64, i64* %out.s17
%out.s20 = alloca i64
store i64 %t19, i64* %out.s20
%$pd$2.s21 = alloca i64
store i64 1, i64* %$pd$2.s21
%t22 = load i64, i64* %out.s20
store i64 %t22, i64* %res12
br label %end12
else12:
%$pd$4.s23 = alloca i64
store i64 1, i64* %$pd$4.s23
%t24 = load i64, i64* %out.s9
store i64 %t24, i64* %res12
br label %end12
end12:
%t25 = load i64, i64* %res12
%out.s26 = alloca i64
store i64 %t25, i64* %out.s26
%t27 = load i64, i64* %out.s26
ret i64 %t27
}
define i64 @ax_mc_clean(i64 %p0, i64 %p1) {
entry:
%g.a = alloca i64
store i64 %p0, i64* %g.a
%prop.a = alloca i64
store i64 %p1, i64* %prop.a
%t0 = load i64, i64* %g.a
%t1 = call i64 @ax_get_p(i64 %t0, i64 11, i64 ptrtoint ([193 x i8]* @.str104 to i64), i64 387)
%t2 = getelementptr [0 x i8], [0 x i8]* @.str105, i64 0, i64 0
%t3 = ptrtoint i8* %t2 to i64
%t4 = call i64 @ax_str_new(i64 %t3, i64 0)
%t5 = call i64 @ax_eq(i64 %t1, i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %g.a
%t9 = load i64, i64* %prop.a
%t10 = getelementptr [5 x i8], [5 x i8]* @.str106, i64 0, i64 0
%t11 = ptrtoint i8* %t10 to i64
%t12 = call i64 @ax_str_new(i64 %t11, i64 5)
%t13 = call i64 @ax_list()
%t14 = add i64 3, -1
%t15 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t14)
%t16 = extractvalue {i64, i1} %t15, 0
%t17 = extractvalue {i64, i1} %t15, 1
br i1 %t17, label %axtrap18, label %axok18
axtrap18:
%t19 = getelementptr [400 x i8], [400 x i8]* @.str107, i64 0, i64 0
%t20 = ptrtoint i8* %t19 to i64
%t21 = call i64 @ax_str_new(i64 %t20, i64 400)
%t22 = call i64 @ax_cap_dead(i64 %t21)
unreachable
axok18:
%t23 = call i64 @ax_mc_res(i64 %t8, i64 %t9, i64 %t12, i64 %t13, i64 %t16)
store i64 %t23, i64* %res7
br label %end7
else7:
%t24 = load i64, i64* %g.a
%t25 = load i64, i64* %prop.a
%t26 = getelementptr [5 x i8], [5 x i8]* @.str108, i64 0, i64 0
%t27 = ptrtoint i8* %t26 to i64
%t28 = call i64 @ax_str_new(i64 %t27, i64 5)
%t29 = call i64 @ax_list()
%t30 = add i64 3, -1
%t31 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t30)
%t32 = extractvalue {i64, i1} %t31, 0
%t33 = extractvalue {i64, i1} %t31, 1
br i1 %t33, label %axtrap34, label %axok34
axtrap34:
%t35 = getelementptr [447 x i8], [447 x i8]* @.str109, i64 0, i64 0
%t36 = ptrtoint i8* %t35 to i64
%t37 = call i64 @ax_str_new(i64 %t36, i64 447)
%t38 = call i64 @ax_cap_dead(i64 %t37)
unreachable
axok34:
%t39 = call i64 @ax_mc_res(i64 %t24, i64 %t25, i64 %t28, i64 %t29, i64 %t32)
store i64 %t39, i64* %res7
br label %end7
end7:
%t40 = load i64, i64* %res7
ret i64 %t40
}
define i64 @ax_mc_find(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%g_states.a = alloca i64
store i64 %p0, i64* %g_states.a
%index.a = alloca i64
store i64 %p1, i64* %index.a
%s.a = alloca i64
store i64 %p2, i64* %s.a
%k.a = alloca i64
store i64 %p3, i64* %k.a
%t0 = add i64 3, -1
%t1 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t0)
%t2 = extractvalue {i64, i1} %t1, 0
%t3 = extractvalue {i64, i1} %t1, 1
br i1 %t3, label %axtrap4, label %axok4
axtrap4:
%t5 = getelementptr [269 x i8], [269 x i8]* @.str110, i64 0, i64 0
%t6 = ptrtoint i8* %t5 to i64
%t7 = call i64 @ax_str_new(i64 %t6, i64 269)
%t8 = call i64 @ax_cap_dead(i64 %t7)
unreachable
axok4:
%found.s9 = alloca i64
store i64 %t2, i64* %found.s9
%t10 = load i64, i64* %index.a
%t11 = load i64, i64* %k.a
%t12 = call i64 @ax_has(i64 %t10, i64 %t11)
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
%t15 = load i64, i64* %index.a
%t16 = load i64, i64* %k.a
%t17 = call i64 @ax_get_p(i64 %t15, i64 %t16, i64 ptrtoint ([127 x i8]* @.str111 to i64), i64 255)
%$xv$3.s18 = alloca i64
store i64 %t17, i64* %$xv$3.s18
%t19 = load i64, i64* %$xv$3.s18
%t20 = call i64 @ax_len(i64 %t19)
%t21 = load i64, i64* %$xv$3.s18
%t22 = load i64, i64* %found.s9
%t23 = load i64, i64* %g_states.a
%t24 = load i64, i64* %index.a
%t25 = load i64, i64* %k.a
%t26 = load i64, i64* %s.a
%t27 = call i64 @ax_$loop$mc_find$3(i64 1, i64 %t20, i64 %t21, i64 %t22, i64 %t23, i64 %t24, i64 %t25, i64 %t26)
%found.s28 = alloca i64
store i64 %t27, i64* %found.s28
%$pd$2.s29 = alloca i64
store i64 1, i64* %$pd$2.s29
%t30 = load i64, i64* %found.s28
%found.s31 = alloca i64
store i64 %t30, i64* %found.s31
%$pd$1.s32 = alloca i64
store i64 1, i64* %$pd$1.s32
%t33 = load i64, i64* %found.s31
store i64 %t33, i64* %res14
br label %end14
else14:
%$pd$7.s34 = alloca i64
store i64 1, i64* %$pd$7.s34
%t35 = load i64, i64* %found.s9
store i64 %t35, i64* %res14
br label %end14
end14:
%t36 = load i64, i64* %res14
%found.s37 = alloca i64
store i64 %t36, i64* %found.s37
%t38 = load i64, i64* %found.s37
%t39 = and i64 %t38, 1
%t40 = icmp ne i64 %t39, 0
br i1 %t40, label %castok41, label %castbad41
castbad41:
%t42 = call i64 @ax_cast_die(i64 %t38, i64 ptrtoint ([121 x i8]* @.str112 to i64), i64 243, i64 ptrtoint ([90 x i8]* @.str113 to i64), i64 181)
unreachable
castok41:
ret i64 %t38
}
define i64 @ax_mc_graph(i64 %p0, i64 %p1, i64 %p2) {
entry:
%inits.a = alloca i64
store i64 %p0, i64* %inits.a
%next.a = alloca i64
store i64 %p1, i64* %next.a
%opts.a = alloca i64
store i64 %p2, i64* %opts.a
%t0 = call i64 @ax_list()
%states.s1 = alloca i64
store i64 %t0, i64* %states.s1
%t2 = call i64 @ax_list()
%parent.s3 = alloca i64
store i64 %t2, i64* %parent.s3
%t4 = call i64 @ax_list()
%depth.s5 = alloca i64
store i64 %t4, i64* %depth.s5
%t6 = call i64 @ax_list()
%succs.s7 = alloca i64
store i64 %t6, i64* %succs.s7
%t8 = call i64 @ax_list()
%expanded.s9 = alloca i64
store i64 %t8, i64* %expanded.s9
%t10 = call i64 @ax_dict()
%index.s11 = alloca i64
store i64 %t10, i64* %index.s11
%t12 = getelementptr [0 x i8], [0 x i8]* @.str114, i64 0, i64 0
%t13 = ptrtoint i8* %t12 to i64
%t14 = call i64 @ax_str_new(i64 %t13, i64 0)
%stop.s15 = alloca i64
store i64 %t14, i64* %stop.s15
%dhit.s16 = alloca i64
store i64 1, i64* %dhit.s16
%maxd.s17 = alloca i64
store i64 1, i64* %maxd.s17
%t18 = load i64, i64* %opts.a
%t19 = call i64 @ax_field_chk(i64 %t18, i64 5)
%t21 = and i64 %t19, 1
%t22 = trunc i64 %t21 to i1
br i1 %t22, label %gfx20, label %gdy20
gfx20:
%t23 = icmp sgt i64 %t19, 1
%t24 = zext i1 %t23 to i64
%t25 = shl i64 %t24, 1
%t26 = or i64 %t25, 1
br label %gfe20
gfe20:
br label %gj20
gdy20:
%t27 = call i64 @ax_arith_ok(i64 5, i64 %t19, i64 1)
%t28 = icmp eq i64 %t27, 1
br i1 %t28, label %axdtrap29, label %axdok29
axdtrap29:
%t30 = getelementptr [252 x i8], [252 x i8]* @.str115, i64 0, i64 0
%t31 = ptrtoint i8* %t30 to i64
%t32 = call i64 @ax_str_new(i64 %t31, i64 252)
%t33 = call i64 @ax_cap_dead(i64 %t32)
unreachable
axdok29:
%t34 = call i64 @ax_ord_gt(i64 %t19, i64 1)
br label %gde20
gde20:
br label %gj20
gj20:
%t35 = phi i64 [ %t26, %gfe20 ], [ %t34, %gde20 ]
%t36 = icmp ne i64 %t35, 1
%res37 = alloca i64
br i1 %t36, label %then37, label %else37
then37:
%t38 = call i64 @ax_mono_ms()
store i64 %t38, i64* %res37
br label %end37
else37:
store i64 1, i64* %res37
br label %end37
end37:
%t39 = load i64, i64* %res37
%t0.s40 = alloca i64
store i64 %t39, i64* %t0.s40
%t41 = load i64, i64* %inits.a
%t42 = call i64 @ax_len(i64 %t41)
%t43 = load i64, i64* %inits.a
%t44 = load i64, i64* %stop.s15
%t45 = load i64, i64* %depth.s5
%t46 = load i64, i64* %expanded.s9
%t47 = load i64, i64* %index.s11
%t48 = load i64, i64* %inits.a
%t49 = load i64, i64* %opts.a
%t50 = load i64, i64* %parent.s3
%t51 = load i64, i64* %states.s1
%t52 = load i64, i64* %succs.s7
%t53 = call i64 @ax_$loop$mc_graph$1(i64 1, i64 %t42, i64 %t43, i64 %t44, i64 %t45, i64 %t46, i64 %t47, i64 %t48, i64 %t49, i64 %t50, i64 %t51, i64 %t52)
%stop.s54 = alloca i64
store i64 %t53, i64* %stop.s54
%head.s55 = alloca i64
store i64 1, i64* %head.s55
%t56 = load i64, i64* %dhit.s16
%t57 = load i64, i64* %head.s55
%t58 = load i64, i64* %maxd.s17
%t59 = load i64, i64* %stop.s54
%t60 = load i64, i64* %depth.s5
%t61 = load i64, i64* %expanded.s9
%t62 = load i64, i64* %index.s11
%t63 = load i64, i64* %next.a
%t64 = load i64, i64* %opts.a
%t65 = load i64, i64* %parent.s3
%t66 = load i64, i64* %states.s1
%t67 = load i64, i64* %succs.s7
%t68 = load i64, i64* %t0.s40
%t69 = call i64 @ax_$loop$mc_graph$6(i64 %t56, i64 %t57, i64 %t58, i64 %t59, i64 %t60, i64 %t61, i64 %t62, i64 %t63, i64 %t64, i64 %t65, i64 %t66, i64 %t67, i64 %t68)
%$lv$6.s70 = alloca i64
store i64 %t69, i64* %$lv$6.s70
%t71 = load i64, i64* %$lv$6.s70
%t72 = call i64 @ax_get_p(i64 %t71, i64 1, i64 ptrtoint ([125 x i8]* @.str116 to i64), i64 251)
%dhit.s73 = alloca i64
store i64 %t72, i64* %dhit.s73
%t74 = load i64, i64* %$lv$6.s70
%t75 = call i64 @ax_get_p(i64 %t74, i64 3, i64 ptrtoint ([125 x i8]* @.str117 to i64), i64 251)
%head.s76 = alloca i64
store i64 %t75, i64* %head.s76
%t77 = load i64, i64* %$lv$6.s70
%t78 = call i64 @ax_get_p(i64 %t77, i64 5, i64 ptrtoint ([125 x i8]* @.str118 to i64), i64 251)
%maxd.s79 = alloca i64
store i64 %t78, i64* %maxd.s79
%t80 = load i64, i64* %$lv$6.s70
%t81 = call i64 @ax_get_p(i64 %t80, i64 7, i64 ptrtoint ([125 x i8]* @.str119 to i64), i64 251)
%stop.s82 = alloca i64
store i64 %t81, i64* %stop.s82
%t83 = load i64, i64* %stop.s82
%bound.s84 = alloca i64
store i64 %t83, i64* %bound.s84
%t85 = load i64, i64* %stop.s82
%t86 = getelementptr [0 x i8], [0 x i8]* @.str120, i64 0, i64 0
%t87 = ptrtoint i8* %t86 to i64
%t88 = call i64 @ax_str_new(i64 %t87, i64 0)
%t89 = call i64 @ax_eq(i64 %t85, i64 %t88)
%lres90 = alloca i64
%t91 = icmp ne i64 %t89, 1
br i1 %t91, label %lb90, label %lsc90
lb90:
%t92 = load i64, i64* %dhit.s73
%t93 = icmp ne i64 %t92, 1
%t94 = zext i1 %t93 to i64
%t95 = shl i64 %t94, 1
%t96 = or i64 %t95, 1
store i64 %t96, i64* %lres90
br label %lend90
lsc90:
store i64 1, i64* %lres90
br label %lend90
lend90:
%t97 = load i64, i64* %lres90
%t98 = icmp ne i64 %t97, 1
%res99 = alloca i64
br i1 %t98, label %then99, label %else99
then99:
%t100 = getelementptr [10 x i8], [10 x i8]* @.str121, i64 0, i64 0
%t101 = ptrtoint i8* %t100 to i64
%t102 = call i64 @ax_str_new(i64 %t101, i64 10)
%t103 = load i64, i64* %opts.a
%t104 = call i64 @ax_field_chk(i64 %t103, i64 3)
%t105 = call i64 @ax_to_str(i64 %t104)
%t106 = call i64 @ax_concat(i64 %t102, i64 %t105)
%bound.s107 = alloca i64
store i64 %t106, i64* %bound.s107
%$pd$28.s108 = alloca i64
store i64 1, i64* %$pd$28.s108
%t109 = load i64, i64* %bound.s107
%bound.s110 = alloca i64
store i64 %t109, i64* %bound.s110
%$pd$27.s111 = alloca i64
store i64 1, i64* %$pd$27.s111
%t112 = load i64, i64* %bound.s110
store i64 %t112, i64* %res99
br label %end99
else99:
%$pd$29.s113 = alloca i64
store i64 1, i64* %$pd$29.s113
%t114 = load i64, i64* %bound.s84
store i64 %t114, i64* %res99
br label %end99
end99:
%t115 = load i64, i64* %res99
%bound.s116 = alloca i64
store i64 %t115, i64* %bound.s116
%t117 = call i64 @ax_list()
%t118 = load i64, i64* %states.s1
%t119 = call i64 @ax_push(i64 %t117, i64 %t118)
%t120 = load i64, i64* %parent.s3
%t121 = call i64 @ax_push(i64 %t119, i64 %t120)
%t122 = load i64, i64* %depth.s5
%t123 = call i64 @ax_push(i64 %t121, i64 %t122)
%t124 = load i64, i64* %succs.s7
%t125 = call i64 @ax_push(i64 %t123, i64 %t124)
%t126 = load i64, i64* %expanded.s9
%t127 = call i64 @ax_push(i64 %t125, i64 %t126)
%t128 = load i64, i64* %bound.s116
%t129 = call i64 @ax_push(i64 %t127, i64 %t128)
%t130 = load i64, i64* %maxd.s79
%t131 = call i64 @ax_push(i64 %t129, i64 %t130)
%g.s132 = alloca i64
store i64 %t131, i64* %g.s132
%t133 = load i64, i64* %g.s132
ret i64 %t133
}
define i64 @ax_mc_judge_deadlock(i64 %p0) {
entry:
%g.a = alloca i64
store i64 %p0, i64* %g.a
%t0 = load i64, i64* %g.a
%t1 = call i64 @ax_get_p(i64 %t0, i64 7, i64 ptrtoint ([119 x i8]* @.str122 to i64), i64 239)
%succs.s2 = alloca i64
store i64 %t1, i64* %succs.s2
%t3 = load i64, i64* %g.a
%t4 = call i64 @ax_get_p(i64 %t3, i64 9, i64 ptrtoint ([125 x i8]* @.str123 to i64), i64 251)
%expanded.s5 = alloca i64
store i64 %t4, i64* %expanded.s5
%t6 = add i64 3, -1
%t7 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t6)
%t8 = extractvalue {i64, i1} %t7, 0
%t9 = extractvalue {i64, i1} %t7, 1
br i1 %t9, label %axtrap10, label %axok10
axtrap10:
%t11 = getelementptr [265 x i8], [265 x i8]* @.str124, i64 0, i64 0
%t12 = ptrtoint i8* %t11 to i64
%t13 = call i64 @ax_str_new(i64 %t12, i64 265)
%t14 = call i64 @ax_cap_dead(i64 %t13)
unreachable
axok10:
%bad.s15 = alloca i64
store i64 %t8, i64* %bad.s15
%i.s16 = alloca i64
store i64 1, i64* %i.s16
%t17 = load i64, i64* %bad.s15
%t18 = load i64, i64* %i.s16
%t19 = load i64, i64* %expanded.s5
%t20 = load i64, i64* %succs.s2
%t21 = call i64 @ax_$loop$mc_judge_deadlock$1(i64 %t17, i64 %t18, i64 %t19, i64 %t20)
%$lv$1.s22 = alloca i64
store i64 %t21, i64* %$lv$1.s22
%t23 = load i64, i64* %$lv$1.s22
%t24 = call i64 @ax_get_p(i64 %t23, i64 1, i64 ptrtoint ([118 x i8]* @.str125 to i64), i64 237)
%bad.s25 = alloca i64
store i64 %t24, i64* %bad.s25
%t26 = load i64, i64* %$lv$1.s22
%t27 = call i64 @ax_get_p(i64 %t26, i64 3, i64 ptrtoint ([118 x i8]* @.str126 to i64), i64 237)
%i.s28 = alloca i64
store i64 %t27, i64* %i.s28
%t29 = load i64, i64* %bad.s25
%t30 = icmp sge i64 %t29, 1
%t31 = zext i1 %t30 to i64
%t32 = shl i64 %t31, 1
%t33 = or i64 %t32, 1
%t34 = icmp ne i64 %t33, 1
%res35 = alloca i64
br i1 %t34, label %then35, label %else35
then35:
%t36 = load i64, i64* %g.a
%t37 = getelementptr [8 x i8], [8 x i8]* @.str127, i64 0, i64 0
%t38 = ptrtoint i8* %t37 to i64
%t39 = call i64 @ax_str_new(i64 %t38, i64 8)
%t40 = getelementptr [8 x i8], [8 x i8]* @.str128, i64 0, i64 0
%t41 = ptrtoint i8* %t40 to i64
%t42 = call i64 @ax_str_new(i64 %t41, i64 8)
%t43 = load i64, i64* %g.a
%t44 = load i64, i64* %bad.s25
%t45 = and i64 %t44, 1
%t46 = icmp ne i64 %t45, 0
br i1 %t46, label %castok47, label %castbad47
castbad47:
%t48 = call i64 @ax_cast_die(i64 %t44, i64 ptrtoint ([115 x i8]* @.str129 to i64), i64 231, i64 ptrtoint ([248 x i8]* @.str130 to i64), i64 497)
unreachable
castok47:
%t49 = call i64 @ax_mc_path(i64 %t43, i64 %t44)
%t50 = add i64 3, -1
%t51 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t50)
%t52 = extractvalue {i64, i1} %t51, 0
%t53 = extractvalue {i64, i1} %t51, 1
br i1 %t53, label %axtrap54, label %axok54
axtrap54:
%t55 = getelementptr [409 x i8], [409 x i8]* @.str131, i64 0, i64 0
%t56 = ptrtoint i8* %t55 to i64
%t57 = call i64 @ax_str_new(i64 %t56, i64 409)
%t58 = call i64 @ax_cap_dead(i64 %t57)
unreachable
axok54:
%t59 = call i64 @ax_mc_res(i64 %t36, i64 %t39, i64 %t42, i64 %t49, i64 %t52)
store i64 %t59, i64* %res35
br label %end35
else35:
%t60 = load i64, i64* %g.a
%t61 = getelementptr [8 x i8], [8 x i8]* @.str132, i64 0, i64 0
%t62 = ptrtoint i8* %t61 to i64
%t63 = call i64 @ax_str_new(i64 %t62, i64 8)
%t64 = call i64 @ax_mc_clean(i64 %t60, i64 %t63)
store i64 %t64, i64* %res35
br label %end35
end35:
%t65 = load i64, i64* %res35
ret i64 %t65
}
define i64 @ax_mc_judge_inv(i64 %p0, i64 %p1, i64 %p2) {
entry:
%g.a = alloca i64
store i64 %p0, i64* %g.a
%name.a = alloca i64
store i64 %p1, i64* %name.a
%pred.a = alloca i64
store i64 %p2, i64* %pred.a
%t0 = load i64, i64* %g.a
%t1 = call i64 @ax_get_p(i64 %t0, i64 1, i64 ptrtoint ([121 x i8]* @.str133 to i64), i64 243)
%states.s2 = alloca i64
store i64 %t1, i64* %states.s2
%t3 = add i64 3, -1
%t4 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t3)
%t5 = extractvalue {i64, i1} %t4, 0
%t6 = extractvalue {i64, i1} %t4, 1
br i1 %t6, label %axtrap7, label %axok7
axtrap7:
%t8 = getelementptr [265 x i8], [265 x i8]* @.str134, i64 0, i64 0
%t9 = ptrtoint i8* %t8 to i64
%t10 = call i64 @ax_str_new(i64 %t9, i64 265)
%t11 = call i64 @ax_cap_dead(i64 %t10)
unreachable
axok7:
%bad.s12 = alloca i64
store i64 %t5, i64* %bad.s12
%i.s13 = alloca i64
store i64 1, i64* %i.s13
%t14 = load i64, i64* %bad.s12
%t15 = load i64, i64* %i.s13
%t16 = load i64, i64* %pred.a
%t17 = load i64, i64* %states.s2
%t18 = call i64 @ax_$loop$mc_judge_inv$1(i64 %t14, i64 %t15, i64 %t16, i64 %t17)
%$lv$1.s19 = alloca i64
store i64 %t18, i64* %$lv$1.s19
%t20 = load i64, i64* %$lv$1.s19
%t21 = call i64 @ax_get_p(i64 %t20, i64 1, i64 ptrtoint ([119 x i8]* @.str135 to i64), i64 239)
%bad.s22 = alloca i64
store i64 %t21, i64* %bad.s22
%t23 = load i64, i64* %$lv$1.s19
%t24 = call i64 @ax_get_p(i64 %t23, i64 3, i64 ptrtoint ([119 x i8]* @.str136 to i64), i64 239)
%i.s25 = alloca i64
store i64 %t24, i64* %i.s25
%t26 = load i64, i64* %bad.s22
%t27 = icmp sge i64 %t26, 1
%t28 = zext i1 %t27 to i64
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
%res32 = alloca i64
br i1 %t31, label %then32, label %else32
then32:
%t33 = load i64, i64* %g.a
%t34 = load i64, i64* %name.a
%t35 = getelementptr [8 x i8], [8 x i8]* @.str137, i64 0, i64 0
%t36 = ptrtoint i8* %t35 to i64
%t37 = call i64 @ax_str_new(i64 %t36, i64 8)
%t38 = load i64, i64* %g.a
%t39 = load i64, i64* %bad.s22
%t40 = and i64 %t39, 1
%t41 = icmp ne i64 %t40, 0
br i1 %t41, label %castok42, label %castbad42
castbad42:
%t43 = call i64 @ax_cast_die(i64 %t39, i64 ptrtoint ([115 x i8]* @.str129 to i64), i64 231, i64 ptrtoint ([230 x i8]* @.str138 to i64), i64 461)
unreachable
castok42:
%t44 = call i64 @ax_mc_path(i64 %t38, i64 %t39)
%t45 = add i64 3, -1
%t46 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 1, i64 %t45)
%t47 = extractvalue {i64, i1} %t46, 0
%t48 = extractvalue {i64, i1} %t46, 1
br i1 %t48, label %axtrap49, label %axok49
axtrap49:
%t50 = getelementptr [391 x i8], [391 x i8]* @.str139, i64 0, i64 0
%t51 = ptrtoint i8* %t50 to i64
%t52 = call i64 @ax_str_new(i64 %t51, i64 391)
%t53 = call i64 @ax_cap_dead(i64 %t52)
unreachable
axok49:
%t54 = call i64 @ax_mc_res(i64 %t33, i64 %t34, i64 %t37, i64 %t44, i64 %t47)
store i64 %t54, i64* %res32
br label %end32
else32:
%t55 = load i64, i64* %g.a
%t56 = load i64, i64* %name.a
%t57 = call i64 @ax_mc_clean(i64 %t55, i64 %t56)
store i64 %t57, i64* %res32
br label %end32
end32:
%t58 = load i64, i64* %res32
ret i64 %t58
}
define i64 @ax_mc_line(i64 %p0) {
entry:
%r.a = alloca i64
store i64 %p0, i64* %r.a
%t0 = load i64, i64* %r.a
%t1 = call i64 @ax_field_chk(i64 %t0, i64 3)
%t2 = getelementptr [5 x i8], [5 x i8]* @.str140, i64 0, i64 0
%t3 = ptrtoint i8* %t2 to i64
%t4 = call i64 @ax_str_new(i64 %t3, i64 5)
%t5 = call i64 @ax_eq(i64 %t1, i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = getelementptr [6 x i8], [6 x i8]* @.str141, i64 0, i64 0
%t9 = ptrtoint i8* %t8 to i64
%t10 = call i64 @ax_str_new(i64 %t9, i64 6)
%t11 = load i64, i64* %r.a
%t12 = call i64 @ax_field_chk(i64 %t11, i64 1)
%t13 = call i64 @ax_to_str(i64 %t12)
%t14 = getelementptr [2 x i8], [2 x i8]* @.str142, i64 0, i64 0
%t15 = ptrtoint i8* %t14 to i64
%t16 = call i64 @ax_str_new(i64 %t15, i64 2)
%t17 = load i64, i64* %r.a
%t18 = call i64 @ax_field_chk(i64 %t17, i64 5)
%t19 = call i64 @ax_to_str(i64 %t18)
%t20 = getelementptr [15 x i8], [15 x i8]* @.str143, i64 0, i64 0
%t21 = ptrtoint i8* %t20 to i64
%t22 = call i64 @ax_str_new(i64 %t21, i64 15)
%t23 = load i64, i64* %r.a
%t24 = call i64 @ax_field_chk(i64 %t23, i64 7)
%t25 = call i64 @ax_to_str(i64 %t24)
%t26 = getelementptr [12 x i8], [12 x i8]* @.str144, i64 0, i64 0
%t27 = ptrtoint i8* %t26 to i64
%t28 = call i64 @ax_str_new(i64 %t27, i64 12)
%t29 = call i64 @ax_concat(i64 %t25, i64 %t28)
%t30 = call i64 @ax_concat(i64 %t22, i64 %t29)
%t31 = call i64 @ax_concat(i64 %t19, i64 %t30)
%t32 = call i64 @ax_concat(i64 %t16, i64 %t31)
%t33 = call i64 @ax_concat(i64 %t13, i64 %t32)
%t34 = call i64 @ax_concat(i64 %t10, i64 %t33)
store i64 %t34, i64* %res7
br label %end7
else7:
%t35 = load i64, i64* %r.a
%t36 = call i64 @ax_field_chk(i64 %t35, i64 3)
%t37 = getelementptr [8 x i8], [8 x i8]* @.str145, i64 0, i64 0
%t38 = ptrtoint i8* %t37 to i64
%t39 = call i64 @ax_str_new(i64 %t38, i64 8)
%t40 = call i64 @ax_eq(i64 %t36, i64 %t39)
%t41 = icmp ne i64 %t40, 1
%res42 = alloca i64
br i1 %t41, label %then42, label %else42
then42:
%t43 = load i64, i64* %r.a
%t44 = call i64 @ax_field_chk(i64 %t43, i64 9)
%t45 = call i64 @ax_len(i64 %t44)
%t46 = add i64 3, -1
%t47 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t45, i64 %t46)
%t48 = extractvalue {i64, i1} %t47, 0
%t49 = extractvalue {i64, i1} %t47, 1
br i1 %t49, label %axtrap50, label %axok50
axtrap50:
%t51 = getelementptr [281 x i8], [281 x i8]* @.str146, i64 0, i64 0
%t52 = ptrtoint i8* %t51 to i64
%t53 = call i64 @ax_str_new(i64 %t52, i64 281)
%t54 = call i64 @ax_cap_dead(i64 %t53)
unreachable
axok50:
%d.s55 = alloca i64
store i64 %t48, i64* %d.s55
%t56 = load i64, i64* %r.a
%t57 = call i64 @ax_field_chk(i64 %t56, i64 11)
%t59 = and i64 %t57, 1
%t60 = trunc i64 %t59 to i1
br i1 %t60, label %gfx58, label %gdy58
gfx58:
%t61 = icmp sge i64 %t57, 1
%t62 = zext i1 %t61 to i64
%t63 = shl i64 %t62, 1
%t64 = or i64 %t63, 1
br label %gfe58
gfe58:
br label %gj58
gdy58:
%t65 = call i64 @ax_arith_ok(i64 5, i64 %t57, i64 1)
%t66 = icmp eq i64 %t65, 1
br i1 %t66, label %axdtrap67, label %axdok67
axdtrap67:
%t68 = getelementptr [341 x i8], [341 x i8]* @.str147, i64 0, i64 0
%t69 = ptrtoint i8* %t68 to i64
%t70 = call i64 @ax_str_new(i64 %t69, i64 341)
%t71 = call i64 @ax_cap_dead(i64 %t70)
unreachable
axdok67:
%t72 = call i64 @ax_ord_ge(i64 %t57, i64 1)
br label %gde58
gde58:
br label %gj58
gj58:
%t73 = phi i64 [ %t64, %gfe58 ], [ %t72, %gde58 ]
%t74 = icmp ne i64 %t73, 1
%res75 = alloca i64
br i1 %t74, label %then75, label %else75
then75:
%t76 = getelementptr [9 x i8], [9 x i8]* @.str148, i64 0, i64 0
%t77 = ptrtoint i8* %t76 to i64
%t78 = call i64 @ax_str_new(i64 %t77, i64 9)
%t79 = load i64, i64* %r.a
%t80 = call i64 @ax_field_chk(i64 %t79, i64 1)
%t81 = call i64 @ax_to_str(i64 %t80)
%t82 = getelementptr [11 x i8], [11 x i8]* @.str149, i64 0, i64 0
%t83 = ptrtoint i8* %t82 to i64
%t84 = call i64 @ax_str_new(i64 %t83, i64 11)
%t85 = load i64, i64* %r.a
%t86 = call i64 @ax_field_chk(i64 %t85, i64 9)
%t87 = call i64 @ax_len(i64 %t86)
%t88 = call i64 @ax_to_str(i64 %t87)
%t89 = getelementptr [28 x i8], [28 x i8]* @.str150, i64 0, i64 0
%t90 = ptrtoint i8* %t89 to i64
%t91 = call i64 @ax_str_new(i64 %t90, i64 28)
%t92 = load i64, i64* %r.a
%t93 = call i64 @ax_field_chk(i64 %t92, i64 11)
%t94 = call i64 @ax_to_str(i64 %t93)
%t95 = getelementptr [2 x i8], [2 x i8]* @.str151, i64 0, i64 0
%t96 = ptrtoint i8* %t95 to i64
%t97 = call i64 @ax_str_new(i64 %t96, i64 2)
%t98 = load i64, i64* %r.a
%t99 = call i64 @ax_field_chk(i64 %t98, i64 5)
%t100 = call i64 @ax_to_str(i64 %t99)
%t101 = getelementptr [17 x i8], [17 x i8]* @.str152, i64 0, i64 0
%t102 = ptrtoint i8* %t101 to i64
%t103 = call i64 @ax_str_new(i64 %t102, i64 17)
%t104 = call i64 @ax_concat(i64 %t100, i64 %t103)
%t105 = call i64 @ax_concat(i64 %t97, i64 %t104)
%t106 = call i64 @ax_concat(i64 %t94, i64 %t105)
%t107 = call i64 @ax_concat(i64 %t91, i64 %t106)
%t108 = call i64 @ax_concat(i64 %t88, i64 %t107)
%t109 = call i64 @ax_concat(i64 %t84, i64 %t108)
%t110 = call i64 @ax_concat(i64 %t81, i64 %t109)
%t111 = call i64 @ax_concat(i64 %t78, i64 %t110)
store i64 %t111, i64* %res75
br label %end75
else75:
%t112 = getelementptr [9 x i8], [9 x i8]* @.str153, i64 0, i64 0
%t113 = ptrtoint i8* %t112 to i64
%t114 = call i64 @ax_str_new(i64 %t113, i64 9)
%t115 = load i64, i64* %r.a
%t116 = call i64 @ax_field_chk(i64 %t115, i64 1)
%t117 = call i64 @ax_to_str(i64 %t116)
%t118 = getelementptr [10 x i8], [10 x i8]* @.str154, i64 0, i64 0
%t119 = ptrtoint i8* %t118 to i64
%t120 = call i64 @ax_str_new(i64 %t119, i64 10)
%t121 = load i64, i64* %d.s55
%t122 = call i64 @ax_to_str(i64 %t121)
%t123 = getelementptr [2 x i8], [2 x i8]* @.str155, i64 0, i64 0
%t124 = ptrtoint i8* %t123 to i64
%t125 = call i64 @ax_str_new(i64 %t124, i64 2)
%t126 = load i64, i64* %r.a
%t127 = call i64 @ax_field_chk(i64 %t126, i64 5)
%t128 = call i64 @ax_to_str(i64 %t127)
%t129 = getelementptr [17 x i8], [17 x i8]* @.str156, i64 0, i64 0
%t130 = ptrtoint i8* %t129 to i64
%t131 = call i64 @ax_str_new(i64 %t130, i64 17)
%t132 = call i64 @ax_concat(i64 %t128, i64 %t131)
%t133 = call i64 @ax_concat(i64 %t125, i64 %t132)
%t134 = call i64 @ax_concat(i64 %t122, i64 %t133)
%t135 = call i64 @ax_concat(i64 %t120, i64 %t134)
%t136 = call i64 @ax_concat(i64 %t117, i64 %t135)
%t137 = call i64 @ax_concat(i64 %t114, i64 %t136)
store i64 %t137, i64* %res75
br label %end75
end75:
%t138 = load i64, i64* %res75
store i64 %t138, i64* %res42
br label %end42
else42:
%t139 = getelementptr [6 x i8], [6 x i8]* @.str157, i64 0, i64 0
%t140 = ptrtoint i8* %t139 to i64
%t141 = call i64 @ax_str_new(i64 %t140, i64 6)
%t142 = load i64, i64* %r.a
%t143 = call i64 @ax_field_chk(i64 %t142, i64 1)
%t144 = call i64 @ax_to_str(i64 %t143)
%t145 = getelementptr [2 x i8], [2 x i8]* @.str158, i64 0, i64 0
%t146 = ptrtoint i8* %t145 to i64
%t147 = call i64 @ax_str_new(i64 %t146, i64 2)
%t148 = load i64, i64* %r.a
%t149 = call i64 @ax_field_chk(i64 %t148, i64 13)
%t150 = call i64 @ax_to_str(i64 %t149)
%t151 = getelementptr [6 x i8], [6 x i8]* @.str159, i64 0, i64 0
%t152 = ptrtoint i8* %t151 to i64
%t153 = call i64 @ax_str_new(i64 %t152, i64 6)
%t154 = load i64, i64* %r.a
%t155 = call i64 @ax_field_chk(i64 %t154, i64 5)
%t156 = call i64 @ax_to_str(i64 %t155)
%t157 = getelementptr [15 x i8], [15 x i8]* @.str160, i64 0, i64 0
%t158 = ptrtoint i8* %t157 to i64
%t159 = call i64 @ax_str_new(i64 %t158, i64 15)
%t160 = load i64, i64* %r.a
%t161 = call i64 @ax_field_chk(i64 %t160, i64 7)
%t162 = call i64 @ax_to_str(i64 %t161)
%t163 = getelementptr [30 x i8], [30 x i8]* @.str161, i64 0, i64 0
%t164 = ptrtoint i8* %t163 to i64
%t165 = call i64 @ax_str_new(i64 %t164, i64 30)
%t166 = call i64 @ax_concat(i64 %t162, i64 %t165)
%t167 = call i64 @ax_concat(i64 %t159, i64 %t166)
%t168 = call i64 @ax_concat(i64 %t156, i64 %t167)
%t169 = call i64 @ax_concat(i64 %t153, i64 %t168)
%t170 = call i64 @ax_concat(i64 %t150, i64 %t169)
%t171 = call i64 @ax_concat(i64 %t147, i64 %t170)
%t172 = call i64 @ax_concat(i64 %t144, i64 %t171)
%t173 = call i64 @ax_concat(i64 %t141, i64 %t172)
store i64 %t173, i64* %res42
br label %end42
end42:
%t174 = load i64, i64* %res42
store i64 %t174, i64* %res7
br label %end7
end7:
%t175 = load i64, i64* %res7
ret i64 %t175
}
define i64 @ax_mc_opts() {
entry:
%t0 = getelementptr [6 x i8], [6 x i8]* @.str162, i64 0, i64 0
%t1 = ptrtoint i8* %t0 to i64
%t2 = call i64 @ax_str_new(i64 %t1, i64 6)
%t3 = call i64 @ax_ctor(i64 %t2, i64 9, i64 200001, i64 2001, i64 120001)
%t4 = call i64 @ax_ctor_set(i64 %t3, i64 7, i64 1)
ret i64 %t3
}
define i64 @ax_mc_path(i64 %p0, i64 %p1) {
entry:
%g.a = alloca i64
store i64 %p0, i64* %g.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %g.a
%t1 = call i64 @ax_get_p(i64 %t0, i64 1, i64 ptrtoint ([128 x i8]* @.str163 to i64), i64 257)
%t2 = load i64, i64* %g.a
%t3 = call i64 @ax_get_p(i64 %t2, i64 3, i64 ptrtoint ([139 x i8]* @.str164 to i64), i64 279)
%t4 = load i64, i64* %i.a
%t5 = call i64 @ax_mc_chain(i64 %t1, i64 %t3, i64 %t4)
ret i64 %t5
}
define i64 @ax_mc_report(i64 %p0) {
entry:
%rs.a = alloca i64
store i64 %p0, i64* %rs.a
%bad.s0 = alloca i64
store i64 1, i64* %bad.s0
%t1 = load i64, i64* %rs.a
%t2 = call i64 @ax_len(i64 %t1)
%t3 = load i64, i64* %rs.a
%t4 = load i64, i64* %bad.s0
%t5 = load i64, i64* %rs.a
%t6 = call i64 @ax_$loop$mc_report$1(i64 1, i64 %t2, i64 %t3, i64 %t4, i64 %t5)
%bad.s7 = alloca i64
store i64 %t6, i64* %bad.s7
%t8 = load i64, i64* %bad.s7
%t9 = and i64 %t8, 1
%t10 = icmp ne i64 %t9, 0
br i1 %t10, label %castok11, label %castbad11
castbad11:
%t12 = call i64 @ax_cast_die(i64 %t8, i64 ptrtoint ([123 x i8]* @.str165 to i64), i64 247, i64 ptrtoint ([88 x i8]* @.str166 to i64), i64 177)
unreachable
castok11:
ret i64 %t8
}
define i64 @ax_mc_res(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%g.a = alloca i64
store i64 %p0, i64* %g.a
%prop.a = alloca i64
store i64 %p1, i64* %prop.a
%verdict.a = alloca i64
store i64 %p2, i64* %verdict.a
%trace.a = alloca i64
store i64 %p3, i64* %trace.a
%loop_at.a = alloca i64
store i64 %p4, i64* %loop_at.a
%t0 = load i64, i64* %g.a
%t1 = call i64 @ax_get_p(i64 %t0, i64 11, i64 ptrtoint ([119 x i8]* @.str167 to i64), i64 239)
%bound.s2 = alloca i64
store i64 %t1, i64* %bound.s2
%t3 = load i64, i64* %prop.a
%t4 = load i64, i64* %verdict.a
%t5 = load i64, i64* %g.a
%t6 = call i64 @ax_get_p(i64 %t5, i64 1, i64 ptrtoint ([257 x i8]* @.str168 to i64), i64 515)
%t7 = call i64 @ax_len(i64 %t6)
%t8 = getelementptr [8 x i8], [8 x i8]* @.str169, i64 0, i64 0
%t9 = ptrtoint i8* %t8 to i64
%t10 = call i64 @ax_str_new(i64 %t9, i64 8)
%t11 = call i64 @ax_ctor(i64 %t10, i64 15, i64 %t3, i64 %t4, i64 %t7)
%t12 = load i64, i64* %g.a
%t13 = call i64 @ax_get_p(i64 %t12, i64 13, i64 ptrtoint ([276 x i8]* @.str170 to i64), i64 553)
%t14 = and i64 %t13, 1
%t15 = icmp ne i64 %t14, 0
br i1 %t15, label %castok16, label %castbad16
castbad16:
%t17 = call i64 @ax_cast_die(i64 %t13, i64 ptrtoint ([119 x i8]* @.str171 to i64), i64 239, i64 ptrtoint ([276 x i8]* @.str172 to i64), i64 553)
unreachable
castok16:
%t18 = call i64 @ax_ctor_set(i64 %t11, i64 7, i64 %t13)
%t19 = load i64, i64* %trace.a
%t20 = call i64 @ax_ctor_set(i64 %t11, i64 9, i64 %t19)
%t21 = load i64, i64* %loop_at.a
%t22 = call i64 @ax_ctor_set(i64 %t11, i64 11, i64 %t21)
%t23 = load i64, i64* %verdict.a
%t24 = getelementptr [5 x i8], [5 x i8]* @.str173, i64 0, i64 0
%t25 = ptrtoint i8* %t24 to i64
%t26 = call i64 @ax_str_new(i64 %t25, i64 5)
%t27 = call i64 @ax_eq(i64 %t23, i64 %t26)
%t28 = icmp ne i64 %t27, 1
%res29 = alloca i64
br i1 %t28, label %then29, label %else29
then29:
%t30 = load i64, i64* %bound.s2
store i64 %t30, i64* %res29
br label %end29
else29:
%t31 = getelementptr [0 x i8], [0 x i8]* @.str174, i64 0, i64 0
%t32 = ptrtoint i8* %t31 to i64
%t33 = call i64 @ax_str_new(i64 %t32, i64 0)
store i64 %t33, i64* %res29
br label %end29
end29:
%t34 = load i64, i64* %res29
%t35 = call i64 @ax_cast_tag(i64 %t34, i64 3)
%t36 = icmp ne i64 %t35, 1
br i1 %t36, label %castok37, label %castbad37
castbad37:
%t38 = call i64 @ax_cast_die(i64 %t34, i64 ptrtoint ([120 x i8]* @.str175 to i64), i64 241, i64 ptrtoint ([157 x i8]* @.str176 to i64), i64 315)
unreachable
castok37:
%t39 = call i64 @ax_ctor_set(i64 %t11, i64 13, i64 %t34)
ret i64 %t11
}
define i64 @ax_mono_ms() {
entry:
%t0 = call i64 @ax_mono_ns()
%t1 = ashr i64 %t0, 1
%t2 = ashr i64 2000001, 1
%t3 = sdiv i64 %t1, %t2
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
ret i64 %t5
}
define i64 @ax_mono_ns() {
entry:
%t0 = call i64 @ax_time_clock_ns(i64 3)
ret i64 %t0
}
define i64 @ax_mutual_exclusion(i64 %p0) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%t0 = load i64, i64* %s.a
%t1 = call i64 @ax_field_chk(i64 %t0, i64 1)
%t2 = call i64 @ax_eq(i64 %t1, i64 5)
%lres3 = alloca i64
%t4 = icmp ne i64 %t2, 1
br i1 %t4, label %lb3, label %lsc3
lb3:
%t5 = load i64, i64* %s.a
%t6 = call i64 @ax_field_chk(i64 %t5, i64 3)
%t7 = call i64 @ax_eq(i64 %t6, i64 5)
%t8 = icmp ne i64 %t7, 1
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
store i64 %t11, i64* %lres3
br label %lend3
lsc3:
store i64 1, i64* %lres3
br label %lend3
lend3:
%t12 = load i64, i64* %lres3
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
store i64 1, i64* %res14
br label %end14
else14:
store i64 3, i64* %res14
br label %end14
end14:
%t15 = load i64, i64* %res14
ret i64 %t15
}
define i64 @ax_next(i64 %p0) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%t0 = load i64, i64* %s.a
%t1 = load i64, i64* %s.a
%t2 = call i64 @ax_list()
%t3 = call i64 @ax_steps(i64 %t1, i64 1, i64 %t2)
%t4 = call i64 @ax_steps(i64 %t0, i64 3, i64 %t3)
ret i64 %t4
}
define i64 @ax_set_pc(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%who.a = alloca i64
store i64 %p1, i64* %who.a
%pc.a = alloca i64
store i64 %p2, i64* %pc.a
%locked.a = alloca i64
store i64 %p3, i64* %locked.a
%t0 = load i64, i64* %who.a
%t1 = icmp eq i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %pc.a
%t8 = load i64, i64* %s.a
%t9 = call i64 @ax_field_chk(i64 %t8, i64 3)
%t10 = load i64, i64* %locked.a
%t11 = getelementptr [2 x i8], [2 x i8]* @.str177, i64 0, i64 0
%t12 = ptrtoint i8* %t11 to i64
%t13 = call i64 @ax_str_new(i64 %t12, i64 2)
%t14 = call i64 @ax_ctor(i64 %t13, i64 7, i64 %t7, i64 %t9, i64 %t10)
store i64 %t14, i64* %res6
br label %end6
else6:
%t15 = load i64, i64* %s.a
%t16 = call i64 @ax_field_chk(i64 %t15, i64 1)
%t17 = load i64, i64* %pc.a
%t18 = load i64, i64* %locked.a
%t19 = getelementptr [2 x i8], [2 x i8]* @.str178, i64 0, i64 0
%t20 = ptrtoint i8* %t19 to i64
%t21 = call i64 @ax_str_new(i64 %t20, i64 2)
%t22 = call i64 @ax_ctor(i64 %t21, i64 7, i64 %t16, i64 %t17, i64 %t18)
store i64 %t22, i64* %res6
br label %end6
end6:
%t23 = load i64, i64* %res6
ret i64 %t23
}
define i64 @ax_steps(i64 %p0, i64 %p1, i64 %p2) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%who.a = alloca i64
store i64 %p1, i64* %who.a
%out.a = alloca i64
store i64 %p2, i64* %out.a
%t0 = load i64, i64* %who.a
%t1 = icmp eq i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %s.a
%t8 = call i64 @ax_field_chk(i64 %t7, i64 1)
store i64 %t8, i64* %res6
br label %end6
else6:
%t9 = load i64, i64* %s.a
%t10 = call i64 @ax_field_chk(i64 %t9, i64 3)
store i64 %t10, i64* %res6
br label %end6
end6:
%t11 = load i64, i64* %res6
%pc.s12 = alloca i64
store i64 %t11, i64* %pc.s12
%t13 = load i64, i64* %pc.s12
%t14 = call i64 @ax_eq(i64 %t13, i64 1)
%lres15 = alloca i64
%t16 = icmp ne i64 %t14, 1
br i1 %t16, label %lb15, label %lsc15
lb15:
%t17 = load i64, i64* %s.a
%t18 = call i64 @ax_field_chk(i64 %t17, i64 5)
%t19 = icmp ne i64 %t18, 1
%res20 = alloca i64
br i1 %t19, label %then20, label %else20
then20:
store i64 1, i64* %res20
br label %end20
else20:
store i64 3, i64* %res20
br label %end20
end20:
%t21 = load i64, i64* %res20
%t22 = icmp ne i64 %t21, 1
%t23 = zext i1 %t22 to i64
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
store i64 %t25, i64* %lres15
br label %lend15
lsc15:
store i64 1, i64* %lres15
br label %lend15
lend15:
%t26 = load i64, i64* %lres15
%t27 = icmp ne i64 %t26, 1
%res28 = alloca i64
br i1 %t27, label %then28, label %else28
then28:
%t29 = load i64, i64* %out.a
%t30 = load i64, i64* %s.a
%t31 = load i64, i64* %who.a
%t32 = call i64 @ax_set_pc(i64 %t30, i64 %t31, i64 3, i64 1)
%t33 = call i64 @ax_push(i64 %t29, i64 %t32)
store i64 %t33, i64* %res28
br label %end28
else28:
%t34 = load i64, i64* %pc.s12
%t35 = call i64 @ax_eq(i64 %t34, i64 3)
%t36 = icmp ne i64 %t35, 1
%res37 = alloca i64
br i1 %t36, label %then37, label %else37
then37:
%t38 = load i64, i64* %out.a
%t39 = load i64, i64* %s.a
%t40 = load i64, i64* %who.a
%t41 = call i64 @ax_set_pc(i64 %t39, i64 %t40, i64 5, i64 3)
%t42 = call i64 @ax_push(i64 %t38, i64 %t41)
store i64 %t42, i64* %res37
br label %end37
else37:
%t43 = load i64, i64* %pc.s12
%t44 = call i64 @ax_eq(i64 %t43, i64 5)
%t45 = icmp ne i64 %t44, 1
%res46 = alloca i64
br i1 %t45, label %then46, label %else46
then46:
%t47 = load i64, i64* %out.a
%t48 = load i64, i64* %s.a
%t49 = load i64, i64* %who.a
%t50 = call i64 @ax_set_pc(i64 %t48, i64 %t49, i64 1, i64 1)
%t51 = call i64 @ax_push(i64 %t47, i64 %t50)
store i64 %t51, i64* %res46
br label %end46
else46:
%t52 = load i64, i64* %out.a
store i64 %t52, i64* %res46
br label %end46
end46:
%t53 = load i64, i64* %res46
store i64 %t53, i64* %res37
br label %end37
end37:
%t54 = load i64, i64* %res37
store i64 %t54, i64* %res28
br label %end28
end28:
%t55 = load i64, i64* %res28
ret i64 %t55
}
define i64 @ax_time_clock_ns(i64 %p0) {
entry:
%clk.a = alloca i64
store i64 %p0, i64* %clk.a
%t0 = getelementptr [9 x i8], [9 x i8]* @.str179, i64 0, i64 0
%t1 = ptrtoint i8* %t0 to i64
%t2 = call i64 @ax_str_new(i64 %t1, i64 9)
%t3 = call i64 @ax_dlopen(i64 %t2)
%libc.s4 = alloca i64
store i64 %t3, i64* %libc.s4
%t5 = load i64, i64* %libc.s4
%t6 = icmp eq i64 %t5, 0
%t7 = zext i1 %t6 to i64
%t8 = shl i64 %t7, 1
%t9 = or i64 %t8, 1
%t10 = icmp ne i64 %t9, 1
%res11 = alloca i64
br i1 %t10, label %then11, label %else11
then11:
%t12 = getelementptr [45 x i8], [45 x i8]* @.str180, i64 0, i64 0
%t13 = ptrtoint i8* %t12 to i64
%t14 = call i64 @ax_str_new(i64 %t13, i64 45)
%t15 = call i64 @ax_display(i64 %t14)
%t16 = call i64 @ax_print(i64 %t15)
%$stmt$24.s17 = alloca i64
store i64 %t14, i64* %$stmt$24.s17
%t18 = ashr i64 159, 1
%t19 = trunc i64 %t18 to i32
call void @exit(i32 %t19)
unreachable
sxd20:
%$stmt$28.s21 = alloca i64
store i64 1, i64* %$stmt$28.s21
store i64 1, i64* %res11
br label %end11
else11:
%t22 = ashr i64 33, 1
%t23 = call i8* @malloc(i64 %t22)
%t24 = ptrtoint i8* %t23 to i64
%ts.s25 = alloca i64
store i64 %t24, i64* %ts.s25
%t26 = load i64, i64* %libc.s4
%t27 = getelementptr [13 x i8], [13 x i8]* @.str181, i64 0, i64 0
%t28 = ptrtoint i8* %t27 to i64
%t29 = call i64 @ax_str_new(i64 %t28, i64 13)
%t30 = call i64 @ax_dlsym(i64 %t26, i64 %t29)
%t31 = load i64, i64* %clk.a
%t32 = ashr i64 %t31, 1
%t33 = load i64, i64* %ts.s25
%t34 = inttoptr i64 %t30 to i64 (i64, i64, i64)*
%t35 = call i64 %t34(i64 %t32, i64 %t33, i64 1)
%t36 = shl i64 %t35, 1
%t37 = or i64 %t36, 1
%r.s38 = alloca i64
store i64 %t37, i64* %r.s38
%t39 = load i64, i64* %r.s38
%t40 = icmp slt i64 %t39, 1
%t41 = zext i1 %t40 to i64
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = icmp ne i64 %t43, 1
%res45 = alloca i64
br i1 %t44, label %then45, label %else45
then45:
%t46 = getelementptr [43 x i8], [43 x i8]* @.str182, i64 0, i64 0
%t47 = ptrtoint i8* %t46 to i64
%t48 = call i64 @ax_str_new(i64 %t47, i64 43)
%t49 = call i64 @ax_display(i64 %t48)
%t50 = call i64 @ax_print(i64 %t49)
%$stmt$72.s51 = alloca i64
store i64 %t48, i64* %$stmt$72.s51
%t52 = ashr i64 161, 1
%t53 = trunc i64 %t52 to i32
call void @exit(i32 %t53)
unreachable
sxd54:
%$stmt$76.s55 = alloca i64
store i64 1, i64* %$stmt$76.s55
store i64 1, i64* %res45
br label %end45
else45:
%t56 = load i64, i64* %ts.s25
%t57 = ashr i64 1, 1
%t58 = inttoptr i64 %t56 to i8*
%t59 = getelementptr i8, i8* %t58, i64 %t57
%t60 = bitcast i8* %t59 to i64*
%t61 = load i64, i64* %t60
%t62 = shl i64 %t61, 1
%t63 = or i64 %t62, 1
%sec.s64 = alloca i64
store i64 %t63, i64* %sec.s64
%t65 = load i64, i64* %ts.s25
%t66 = ashr i64 17, 1
%t67 = inttoptr i64 %t65 to i8*
%t68 = getelementptr i8, i8* %t67, i64 %t66
%t69 = bitcast i8* %t68 to i64*
%t70 = load i64, i64* %t69
%t71 = shl i64 %t70, 1
%t72 = or i64 %t71, 1
%nsec.s73 = alloca i64
store i64 %t72, i64* %nsec.s73
%t74 = load i64, i64* %ts.s25
%t75 = inttoptr i64 %t74 to i8*
call void @free(i8* %t75)
%f.s76 = alloca i64
store i64 1, i64* %f.s76
%t77 = load i64, i64* %sec.s64
%t78 = ashr i64 %t77, 1
%t79 = add i64 2000000001, -1
%t80 = call {i64, i1} @llvm.smul.with.overflow.i64(i64 %t78, i64 %t79)
%t81 = extractvalue {i64, i1} %t80, 0
%t82 = extractvalue {i64, i1} %t80, 1
br i1 %t82, label %axtrap83, label %axok83
axtrap83:
%t84 = getelementptr [278 x i8], [278 x i8]* @.str183, i64 0, i64 0
%t85 = ptrtoint i8* %t84 to i64
%t86 = call i64 @ax_str_new(i64 %t85, i64 278)
%t87 = call i64 @ax_cap_dead(i64 %t86)
unreachable
axok83:
%t88 = or i64 %t81, 1
%t89 = load i64, i64* %nsec.s73
%t90 = add i64 %t89, -1
%t91 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t88, i64 %t90)
%t92 = extractvalue {i64, i1} %t91, 0
%t93 = extractvalue {i64, i1} %t91, 1
br i1 %t93, label %axtrap94, label %axok94
axtrap94:
%t95 = getelementptr [278 x i8], [278 x i8]* @.str184, i64 0, i64 0
%t96 = ptrtoint i8* %t95 to i64
%t97 = call i64 @ax_str_new(i64 %t96, i64 278)
%t98 = call i64 @ax_cap_dead(i64 %t97)
unreachable
axok94:
store i64 %t92, i64* %res45
br label %end45
end45:
%t99 = load i64, i64* %res45
store i64 %t99, i64* %res11
br label %end11
end11:
%t100 = load i64, i64* %res11
ret i64 %t100
}
@g_argc = global i64 0
@g_argv = global i8** null
define i64 @ax_args_n() {
%v = load i64, i64* @g_argc
ret i64 %v
}
define i64 @ax_args_p() {
%v = load i8**, i8*** @g_argv
%r = ptrtoint i8** %v to i64
ret i64 %r
}
define void @ax_set_args(i32 %argc, i8** %argv) {
%w = sext i32 %argc to i64
store i64 %w, i64* @g_argc
store i8** %argv, i8*** @g_argv
ret void
}
declare void @abort()
define i64 @ax_run_bytecode(i64 %x) {
call void @abort()
unreachable
}
define i64 @ax_native_run(i64 %x) {
call void @abort()
unreachable
}
define i64 @ax_native_run_program(i64 %x) {
call void @abort()
unreachable
}
define i64 @ax_vm_run_program(i64 %x) {
call void @abort()
unreachable
}
define i32 @main(i32 %argc, i8** %argv) {
call void @ax_set_args(i32 %argc, i8** %argv)
%r = call i64 @ax_main()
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
define i64 @ax_fnref$next(i64 %p0, i64 %p1) {
%r = call i64 @ax_next(i64 %p1)
ret i64 %r
}
define i64 @ax_fnref$mutual_exclusion(i64 %p0, i64 %p1) {
%r = call i64 @ax_mutual_exclusion(i64 %p1)
ret i64 %r
}
