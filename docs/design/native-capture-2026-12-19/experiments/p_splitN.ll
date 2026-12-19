@.str0 = private constant [226 x i8] c"\0a --> p_splitN.ax:4:75\0a  |\0a4 | fn fold(pend: Dyn, i: i64, v: i64) -> i64 { if i < 0 { v } else { let k = get(pend, i)  fold(pend, i - 1, k(v)) } }\0a  |                                                                           ^"
@.str1 = private constant [407 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> p_splitN.ax:4:100\0a  |\0a4 | fn fold(pend: Dyn, i: i64, v: i64) -> i64 { if i < 0 { v } else { let k = get(pend, i)  fold(pend, i - 1, k(v)) } }\0a  |                                                                                                    ^\0a"
@.str1c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 407, i64 ptrtoint ([407 x i8]* @.str1 to i64)], align 16
@.str3 = private constant [112 x i8] c"error: type mismatch at the dynamic-to-typed boundary: argument 3 of `fold` expects `i64`, but the Dyn value is "
@.str4 = private constant [259 x i8] c"\0a --> p_splitN.ax:4:107\0a  |\0a4 | fn fold(pend: Dyn, i: i64, v: i64) -> i64 { if i < 0 { v } else { let k = get(pend, i)  fold(pend, i - 1, k(v)) } }\0a  |                                                                                                           ^"
@rgnh$1 = global i64 0
@.str6 = private constant [117 x i8] c"error: type mismatch at the dynamic-to-typed boundary: parameter `r` of a lambda expects `i64`, but the Dyn value is "
@.str7 = private constant [198 x i8] c"\0a --> p_splitN.ax:2:69\0a  |\0a2 | handler Step for Tick { tick(i, pend) => { push(pend, fn(r: i64) => r - 1)  resume(i % 7) } }\0a  |                                                                     ^"
@.str8 = private constant [353 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> p_splitN.ax:2:69\0a  |\0a2 | handler Step for Tick { tick(i, pend) => { push(pend, fn(r: i64) => r - 1)  resume(i % 7) } }\0a  |                                                                     ^\0a"
@.str8c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 353, i64 ptrtoint ([353 x i8]* @.str8 to i64)], align 16
@.str10 = private constant [371 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a --> p_splitN.ax:2:84\0a  |\0a2 | handler Step for Tick { tick(i, pend) => { push(pend, fn(r: i64) => r - 1)  resume(i % 7) } }\0a  |                                                                                    ^\0a"
@.str10c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 371, i64 ptrtoint ([371 x i8]* @.str10 to i64)], align 16
@.str12 = private constant [398 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> p_splitN.ax:3:82\0a  |\0a3 | fn work(i: i64, n: i64, pend: Dyn) -> i64 performs tick { if i >= n { 0 } else { tick(i, pend) + 1 + work(i + 1, n, pend) } }\0a  |                                                                                  ^\0a"
@.str12c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 398, i64 ptrtoint ([398 x i8]* @.str12 to i64)], align 16
@.str14 = private constant [401 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a --> p_splitN.ax:3:82\0a  |\0a3 | fn work(i: i64, n: i64, pend: Dyn) -> i64 performs tick { if i >= n { 0 } else { tick(i, pend) + 1 + work(i + 1, n, pend) } }\0a  |                                                                                  ^\0a"
@.str14c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 401, i64 ptrtoint ([401 x i8]* @.str14 to i64)], align 16
@.str16 = private constant [424 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> p_splitN.ax:3:107\0a  |\0a3 | fn work(i: i64, n: i64, pend: Dyn) -> i64 performs tick { if i >= n { 0 } else { tick(i, pend) + 1 + work(i + 1, n, pend) } }\0a  |                                                                                                           ^\0a"
@.str16c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 424, i64 ptrtoint ([424 x i8]* @.str16 to i64)], align 16
@.str18 = private constant [398 x i8] c"error: integer overflow in `+` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> p_splitN.ax:3:82\0a  |\0a3 | fn work(i: i64, n: i64, pend: Dyn) -> i64 performs tick { if i >= n { 0 } else { tick(i, pend) + 1 + work(i + 1, n, pend) } }\0a  |                                                                                  ^\0a"
@.str18c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 398, i64 ptrtoint ([398 x i8]* @.str18 to i64)], align 16
@.str20 = private constant [401 x i8] c"error: arithmetic on a non-numeric value (Str/List/dict/struct/enum/closure) no longer coerces to 0 in mixed-Dyn arithmetic (artex-s580; ADR-0128 loud-death)\0a --> p_splitN.ax:3:82\0a  |\0a3 | fn work(i: i64, n: i64, pend: Dyn) -> i64 performs tick { if i >= n { 0 } else { tick(i, pend) + 1 + work(i + 1, n, pend) } }\0a  |                                                                                  ^\0a"
@.str20c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 401, i64 ptrtoint ([401 x i8]* @.str20 to i64)], align 16
@.str22 = private constant [118 x i8] c"error: type mismatch at the dynamic-to-typed boundary: the return value of `work` expects `i64`, but the Dyn value is "
@.str23 = private constant [243 x i8] c"\0a --> p_splitN.ax:3:82\0a  |\0a3 | fn work(i: i64, n: i64, pend: Dyn) -> i64 performs tick { if i >= n { 0 } else { tick(i, pend) + 1 + work(i + 1, n, pend) } }\0a  |                                                                                  ^"
@.str24 = private constant [464 x i8] c"error: integer overflow in `-` - the result leaves the i64 fixnum range [-2^62, 2^62-1]; wrapping_add/wrapping_sub/wrapping_mul wrap on purpose (ADR-0154)\0a --> p_splitN.ax:5:125\0a  |\0a5 | fn main() -> i64 { let n = str_to_int(argv(1))  let pend = list()  let v = with Step { work(0, n, pend) }  print(fold(pend, len(pend) - 1, v))  0 }\0a  |                                                                                                                             ^\0a"
@.str24c = private unnamed_addr constant [4 x i64] [i64 0, i64 1, i64 464, i64 ptrtoint ([464 x i8]* @.str24 to i64)], align 16
declare i64 @ax_str_new(i64, i64)
declare i64 @ax_concat(i64, i64)
declare i64 @ax_substr(i64, i64, i64)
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
declare i64 @ax_cast_tag(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_tup(i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_nom(i64, i64, i64) memory(read) nounwind willreturn
declare i64 @ax_cast_die(i64, i64, i64, i64, i64)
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
define available_externally i64 @ax_char_at(i64 %p0, i64 %p1) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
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
%res24 = alloca i64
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
define available_externally i64 @ax_char_eq1(i64 %p0, i64 %p1, i64 %p2) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%lit.a = alloca i64
store i64 %p2, i64* %lit.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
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
%res23 = alloca i64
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
%res54 = alloca i64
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
define available_externally i64 @ax_chr(i64 %p0) inlinehint {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = call i64 @ax_ch1(i64 %t0)
ret i64 %t1
}
define available_externally i64 @ax_closure_cap(i64 %p0, i64 %p1) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%ncap.s8 = alloca i64
store i64 %t7, i64* %ncap.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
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
%res23 = alloca i64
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
define available_externally i64 @ax_closure_chk(i64 %p0, i64 %p1) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%want.a = alloca i64
store i64 %p1, i64* %want.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 65, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%ar.s6 = alloca i64
store i64 %t5, i64* %ar.s6
%t7 = load i64, i64* %ar.s6
%t8 = icmp slt i64 %t7, 1
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%res13 = alloca i64
br i1 %t12, label %then13, label %else13
then13:
store i64 1, i64* %res13
br label %end13
else13:
%t14 = load i64, i64* %ar.s6
%t15 = load i64, i64* %want.a
%t16 = call i64 @ax_eq(i64 %t14, i64 %t15)
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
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
define available_externally i64 @ax_closure_fn(i64 %p0) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
ret i64 %t5
}
define available_externally i64 @ax_eq(i64 %p0, i64 %p1) inlinehint {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %b.a
%t7 = and i64 %t6, 1
%t8 = shl i64 %t7, 1
%t9 = or i64 %t8, 1
%t10 = icmp ne i64 %t9, 1
%res11 = alloca i64
br i1 %t10, label %then11, label %else11
then11:
%t12 = load i64, i64* %a.a
%t13 = load i64, i64* %b.a
%t14 = sub i64 %t12, %t13
%t15 = add i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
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
%res25 = alloca i64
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
define available_externally i64 @ax_field(i64 %p0, i64 %p1) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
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
%res21 = alloca i64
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
define available_externally i64 @ax_field_chk(i64 %p0, i64 %p1) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %h.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = call i64 @ax_field_die()
store i64 %t6, i64* %res5
br label %end5
else5:
%t7 = load i64, i64* %h.a
%t8 = ashr i64 1, 1
%t9 = inttoptr i64 %t7 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = bitcast i8* %t10 to i64*
%t12 = load i64, i64* %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = sub i64 %t14, 9
%t16 = add i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = call i64 @ax_field_die()
store i64 %t19, i64* %res18
br label %end18
else18:
%t20 = load i64, i64* %i.a
%t21 = icmp slt i64 %t20, 1
%t22 = zext i1 %t21 to i64
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = icmp ne i64 %t24, 1
%res26 = alloca i64
br i1 %t25, label %then26, label %else26
then26:
%t27 = call i64 @ax_field_die()
store i64 %t27, i64* %res26
br label %end26
else26:
%t28 = load i64, i64* %i.a
%t29 = load i64, i64* %h.a
%t30 = ashr i64 33, 1
%t31 = inttoptr i64 %t29 to i8*
%t32 = getelementptr i8, i8* %t31, i64 %t30
%t33 = bitcast i8* %t32 to i64*
%t34 = load i64, i64* %t33
%t35 = shl i64 %t34, 1
%t36 = or i64 %t35, 1
%t37 = icmp slt i64 %t28, %t36
%t38 = zext i1 %t37 to i64
%t39 = shl i64 %t38, 1
%t40 = or i64 %t39, 1
%t41 = icmp ne i64 %t40, 1
%res42 = alloca i64
br i1 %t41, label %then42, label %else42
then42:
%t43 = load i64, i64* %h.a
%t44 = load i64, i64* %i.a
%t45 = ashr i64 %t44, 1
%t46 = ashr i64 17, 1
%t47 = mul i64 %t45, %t46
%t48 = shl i64 %t47, 1
%t49 = or i64 %t48, 1
%t50 = add i64 49, %t49
%t51 = add i64 %t50, -1
%t52 = ashr i64 %t51, 1
%t53 = inttoptr i64 %t43 to i8*
%t54 = getelementptr i8, i8* %t53, i64 %t52
%t55 = bitcast i8* %t54 to i64*
%t56 = load i64, i64* %t55
store i64 %t56, i64* %res42
br label %end42
else42:
%t57 = call i64 @ax_field_die()
store i64 %t57, i64* %res42
br label %end42
end42:
%t58 = load i64, i64* %res42
store i64 %t58, i64* %res26
br label %end26
end26:
%t59 = load i64, i64* %res26
store i64 %t59, i64* %res18
br label %end18
end18:
%t60 = load i64, i64* %res18
store i64 %t60, i64* %res5
br label %end5
end5:
%t61 = load i64, i64* %res5
ret i64 %t61
}
define available_externally i64 @ax_get(i64 %p0, i64 %p1) inlinehint {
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
define available_externally i64 @ax_get_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%sp.a = alloca i64
store i64 %p2, i64* %sp.a
%sn.a = alloca i64
store i64 %p3, i64* %sn.a
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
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
%res22 = alloca i64
br i1 %t21, label %then22, label %else22
then22:
%t23 = load i64, i64* %c.a
%t24 = load i64, i64* %k.a
%t25 = load i64, i64* %sp.a
%t26 = load i64, i64* %sn.a
%t27 = call i64 @ax_get_slow(i64 %t23, i64 %t24, i64 %t25, i64 %t26)
store i64 %t27, i64* %res22
br label %end22
else22:
%t28 = load i64, i64* %k.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%lres32 = alloca i64
%t33 = icmp ne i64 %t31, 1
br i1 %t33, label %lb32, label %lsc32
lb32:
%t34 = load i64, i64* %k.a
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
%lres44 = alloca i64
%t45 = icmp ne i64 %t43, 1
br i1 %t45, label %lb44, label %lsc44
lb44:
%t46 = load i64, i64* %k.a
%t47 = load i64, i64* %c.a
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
%res65 = alloca i64
br i1 %t64, label %then65, label %else65
then65:
%t66 = load i64, i64* %c.a
%t67 = ashr i64 49, 1
%t68 = inttoptr i64 %t66 to i8*
%t69 = getelementptr i8, i8* %t68, i64 %t67
%t70 = bitcast i8* %t69 to i64*
%t71 = load i64, i64* %t70
%t72 = load i64, i64* %k.a
%t73 = ashr i64 %t72, 1
%t74 = ashr i64 17, 1
%t75 = mul i64 %t73, %t74
%t76 = shl i64 %t75, 1
%t77 = or i64 %t76, 1
%t78 = ashr i64 %t77, 1
%t79 = inttoptr i64 %t71 to i8*
%t80 = getelementptr i8, i8* %t79, i64 %t78
%t81 = bitcast i8* %t80 to i64*
%t82 = load i64, i64* %t81
store i64 %t82, i64* %res65
br label %end65
else65:
%t83 = load i64, i64* %c.a
%t84 = load i64, i64* %k.a
%t85 = load i64, i64* %sp.a
%t86 = load i64, i64* %sn.a
%t87 = call i64 @ax_get_slow(i64 %t83, i64 %t84, i64 %t85, i64 %t86)
store i64 %t87, i64* %res65
br label %end65
end65:
%t88 = load i64, i64* %res65
store i64 %t88, i64* %res22
br label %end22
end22:
%t89 = load i64, i64* %res22
store i64 %t89, i64* %res5
br label %end5
end5:
%t90 = load i64, i64* %res5
ret i64 %t90
}
define available_externally i64 @ax_index_at(i64 %p0, i64 %p1) inlinehint {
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
define available_externally i64 @ax_index_at_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%sp.a = alloca i64
store i64 %p2, i64* %sp.a
%sn.a = alloca i64
store i64 %p3, i64* %sn.a
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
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
%t12 = ashr i64 1, 1
%t13 = inttoptr i64 %t11 to i8*
%t14 = getelementptr i8, i8* %t13, i64 %t12
%t15 = bitcast i8* %t14 to i64*
%t16 = load i64, i64* %t15
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%t19 = sub i64 %t18, 3
%t20 = add i64 %t19, 1
%t21 = icmp ne i64 %t20, 1
%res22 = alloca i64
br i1 %t21, label %then22, label %else22
then22:
%t23 = load i64, i64* %c.a
%t24 = load i64, i64* %k.a
%t25 = load i64, i64* %sp.a
%t26 = load i64, i64* %sn.a
%t27 = call i64 @ax_get_p(i64 %t23, i64 %t24, i64 %t25, i64 %t26)
store i64 %t27, i64* %res22
br label %end22
else22:
%t28 = load i64, i64* %c.a
%t29 = ashr i64 17, 1
%t30 = inttoptr i64 %t28 to i8*
%t31 = getelementptr i8, i8* %t30, i64 %t29
%t32 = bitcast i8* %t31 to i64*
%t33 = load i64, i64* %t32
%t34 = shl i64 %t33, 1
%t35 = or i64 %t34, 1
%n.s36 = alloca i64
store i64 %t35, i64* %n.s36
%t37 = load i64, i64* %k.a
%t38 = and i64 %t37, 1
%t39 = shl i64 %t38, 1
%t40 = or i64 %t39, 1
%lres41 = alloca i64
%t42 = icmp ne i64 %t40, 1
br i1 %t42, label %lb41, label %lsc41
lb41:
%t43 = load i64, i64* %k.a
%t44 = icmp sge i64 %t43, 1
%t45 = zext i1 %t44 to i64
%t46 = shl i64 %t45, 1
%t47 = or i64 %t46, 1
%t48 = icmp ne i64 %t47, 1
%t49 = zext i1 %t48 to i64
%t50 = shl i64 %t49, 1
%t51 = or i64 %t50, 1
store i64 %t51, i64* %lres41
br label %lend41
lsc41:
store i64 1, i64* %lres41
br label %lend41
lend41:
%t52 = load i64, i64* %lres41
%lres53 = alloca i64
%t54 = icmp ne i64 %t52, 1
br i1 %t54, label %lb53, label %lsc53
lb53:
%t55 = load i64, i64* %k.a
%t56 = load i64, i64* %n.s36
%t57 = icmp slt i64 %t55, %t56
%t58 = zext i1 %t57 to i64
%t59 = shl i64 %t58, 1
%t60 = or i64 %t59, 1
%t61 = icmp ne i64 %t60, 1
%t62 = zext i1 %t61 to i64
%t63 = shl i64 %t62, 1
%t64 = or i64 %t63, 1
store i64 %t64, i64* %lres53
br label %lend53
lsc53:
store i64 1, i64* %lres53
br label %lend53
lend53:
%t65 = load i64, i64* %lres53
%t66 = icmp ne i64 %t65, 1
%res67 = alloca i64
br i1 %t66, label %then67, label %else67
then67:
%t68 = load i64, i64* %c.a
%t69 = load i64, i64* %k.a
%t70 = call i64 @ax_char_at(i64 %t68, i64 %t69)
store i64 %t70, i64* %res67
br label %end67
else67:
%t71 = load i64, i64* %k.a
%t72 = load i64, i64* %n.s36
%t73 = call i64 @ax_pk_oobs()
%t74 = call i64 @ax_pk_ts()
%t75 = load i64, i64* %sp.a
%t76 = load i64, i64* %sn.a
%t77 = call i64 @ax_oob_die(i64 %t71, i64 %t72, i64 %t73, i64 %t74, i64 %t75, i64 %t76)
store i64 %t77, i64* %res67
br label %end67
end67:
%t78 = load i64, i64* %res67
store i64 %t78, i64* %res22
br label %end22
end22:
%t79 = load i64, i64* %res22
store i64 %t79, i64* %res5
br label %end5
end5:
%t80 = load i64, i64* %res5
ret i64 %t80
}
define available_externally i64 @ax_index_eq1_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) inlinehint {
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
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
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
%t13 = ashr i64 1, 1
%t14 = inttoptr i64 %t12 to i8*
%t15 = getelementptr i8, i8* %t14, i64 %t13
%t16 = bitcast i8* %t15 to i64*
%t17 = load i64, i64* %t16
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = sub i64 %t19, 3
%t21 = add i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %c.a
%t25 = load i64, i64* %k.a
%t26 = load i64, i64* %lit.a
%t27 = load i64, i64* %sp.a
%t28 = load i64, i64* %sn.a
%t29 = call i64 @ax_index_eq1_slow(i64 %t24, i64 %t25, i64 %t26, i64 %t27, i64 %t28)
store i64 %t29, i64* %res23
br label %end23
else23:
%t30 = load i64, i64* %k.a
%t31 = and i64 %t30, 1
%t32 = shl i64 %t31, 1
%t33 = or i64 %t32, 1
%lres34 = alloca i64
%t35 = icmp ne i64 %t33, 1
br i1 %t35, label %lb34, label %lsc34
lb34:
%t36 = load i64, i64* %k.a
%t37 = icmp sge i64 %t36, 1
%t38 = zext i1 %t37 to i64
%t39 = shl i64 %t38, 1
%t40 = or i64 %t39, 1
%t41 = icmp ne i64 %t40, 1
%t42 = zext i1 %t41 to i64
%t43 = shl i64 %t42, 1
%t44 = or i64 %t43, 1
store i64 %t44, i64* %lres34
br label %lend34
lsc34:
store i64 1, i64* %lres34
br label %lend34
lend34:
%t45 = load i64, i64* %lres34
%lres46 = alloca i64
%t47 = icmp ne i64 %t45, 1
br i1 %t47, label %lb46, label %lsc46
lb46:
%t48 = load i64, i64* %k.a
%t49 = load i64, i64* %c.a
%t50 = ashr i64 17, 1
%t51 = inttoptr i64 %t49 to i8*
%t52 = getelementptr i8, i8* %t51, i64 %t50
%t53 = bitcast i8* %t52 to i64*
%t54 = load i64, i64* %t53
%t55 = shl i64 %t54, 1
%t56 = or i64 %t55, 1
%t57 = icmp slt i64 %t48, %t56
%t58 = zext i1 %t57 to i64
%t59 = shl i64 %t58, 1
%t60 = or i64 %t59, 1
%t61 = icmp ne i64 %t60, 1
%t62 = zext i1 %t61 to i64
%t63 = shl i64 %t62, 1
%t64 = or i64 %t63, 1
store i64 %t64, i64* %lres46
br label %lend46
lsc46:
store i64 1, i64* %lres46
br label %lend46
lend46:
%t65 = load i64, i64* %lres46
%t66 = icmp ne i64 %t65, 1
%res67 = alloca i64
br i1 %t66, label %then67, label %else67
then67:
%t68 = load i64, i64* %c.a
%t69 = ashr i64 33, 1
%t70 = inttoptr i64 %t68 to i8*
%t71 = getelementptr i8, i8* %t70, i64 %t69
%t72 = bitcast i8* %t71 to i64*
%t73 = load i64, i64* %t72
%t74 = load i64, i64* %k.a
%t75 = ashr i64 %t74, 1
%t76 = inttoptr i64 %t73 to i8*
%t77 = getelementptr i8, i8* %t76, i64 %t75
%t78 = load i8, i8* %t77
%t79 = zext i8 %t78 to i64
%t80 = shl i64 %t79, 1
%t81 = or i64 %t80, 1
%t82 = load i64, i64* %lit.a
%t83 = ashr i64 33, 1
%t84 = inttoptr i64 %t82 to i8*
%t85 = getelementptr i8, i8* %t84, i64 %t83
%t86 = bitcast i8* %t85 to i64*
%t87 = load i64, i64* %t86
%t88 = ashr i64 1, 1
%t89 = inttoptr i64 %t87 to i8*
%t90 = getelementptr i8, i8* %t89, i64 %t88
%t91 = load i8, i8* %t90
%t92 = zext i8 %t91 to i64
%t93 = shl i64 %t92, 1
%t94 = or i64 %t93, 1
%t95 = sub i64 %t81, %t94
%t96 = add i64 %t95, 1
%t97 = icmp ne i64 %t96, 1
%res98 = alloca i64
br i1 %t97, label %then98, label %else98
then98:
store i64 1, i64* %res98
br label %end98
else98:
store i64 3, i64* %res98
br label %end98
end98:
%t99 = load i64, i64* %res98
store i64 %t99, i64* %res67
br label %end67
else67:
%t100 = load i64, i64* %c.a
%t101 = load i64, i64* %k.a
%t102 = load i64, i64* %lit.a
%t103 = load i64, i64* %sp.a
%t104 = load i64, i64* %sn.a
%t105 = call i64 @ax_index_eq1_slow(i64 %t100, i64 %t101, i64 %t102, i64 %t103, i64 %t104)
store i64 %t105, i64* %res67
br label %end67
end67:
%t106 = load i64, i64* %res67
store i64 %t106, i64* %res23
br label %end23
end23:
%t107 = load i64, i64* %res23
store i64 %t107, i64* %res5
br label %end5
end5:
%t108 = load i64, i64* %res5
ret i64 %t108
}
define available_externally i64 @ax_is_variant_r(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%p.a = alloca i64
store i64 %p1, i64* %p.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%arity.a = alloca i64
store i64 %p3, i64* %arity.a
%t0 = load i64, i64* %h.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
store i64 1, i64* %res5
br label %end5
else5:
%t6 = load i64, i64* %h.a
%t7 = ashr i64 1, 1
%t8 = inttoptr i64 %t6 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = sub i64 %t13, 9
%t15 = add i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
store i64 1, i64* %res17
br label %end17
else17:
%t18 = load i64, i64* %h.a
%t19 = ashr i64 33, 1
%t20 = inttoptr i64 %t18 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = bitcast i8* %t21 to i64*
%t23 = load i64, i64* %t22
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%t26 = load i64, i64* %arity.a
%t27 = sub i64 %t25, %t26
%t28 = add i64 %t27, 1
%t29 = icmp ne i64 %t28, 1
%res30 = alloca i64
br i1 %t29, label %then30, label %else30
then30:
store i64 1, i64* %res30
br label %end30
else30:
%t31 = load i64, i64* %h.a
%t32 = ashr i64 17, 1
%t33 = inttoptr i64 %t31 to i8*
%t34 = getelementptr i8, i8* %t33, i64 %t32
%t35 = bitcast i8* %t34 to i64*
%t36 = load i64, i64* %t35
%s.s37 = alloca i64
store i64 %t36, i64* %s.s37
%t38 = load i64, i64* %s.s37
%t39 = ashr i64 17, 1
%t40 = inttoptr i64 %t38 to i8*
%t41 = getelementptr i8, i8* %t40, i64 %t39
%t42 = bitcast i8* %t41 to i64*
%t43 = load i64, i64* %t42
%t44 = shl i64 %t43, 1
%t45 = or i64 %t44, 1
%t46 = load i64, i64* %n.a
%t47 = sub i64 %t45, %t46
%t48 = add i64 %t47, 1
%t49 = icmp ne i64 %t48, 1
%res50 = alloca i64
br i1 %t49, label %then50, label %else50
then50:
store i64 1, i64* %res50
br label %end50
else50:
%t51 = load i64, i64* %s.s37
%t52 = ashr i64 33, 1
%t53 = inttoptr i64 %t51 to i8*
%t54 = getelementptr i8, i8* %t53, i64 %t52
%t55 = bitcast i8* %t54 to i64*
%t56 = load i64, i64* %t55
%t57 = load i64, i64* %p.a
%t58 = load i64, i64* %n.a
%t59 = call i64 @ax_streq_bytes(i64 %t56, i64 %t57, i64 1, i64 %t58)
store i64 %t59, i64* %res50
br label %end50
end50:
%t60 = load i64, i64* %res50
store i64 %t60, i64* %res30
br label %end30
end30:
%t61 = load i64, i64* %res30
store i64 %t61, i64* %res17
br label %end17
end17:
%t62 = load i64, i64* %res17
store i64 %t62, i64* %res5
br label %end5
end5:
%t63 = load i64, i64* %res5
ret i64 %t63
}
define available_externally i64 @ax_isstr(i64 %p0) inlinehint {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
store i64 1, i64* %res5
br label %end5
else5:
%t6 = load i64, i64* %v.a
%t7 = ashr i64 1, 1
%t8 = inttoptr i64 %t6 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = sub i64 %t13, 3
%t15 = add i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
store i64 1, i64* %res17
br label %end17
else17:
store i64 3, i64* %res17
br label %end17
end17:
%t18 = load i64, i64* %res17
store i64 %t18, i64* %res5
br label %end5
end5:
%t19 = load i64, i64* %res5
ret i64 %t19
}
define available_externally i64 @ax_len(i64 %p0) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
ret i64 %t7
}
define available_externally i64 @ax_list_get(i64 %p0, i64 %p1) inlinehint {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %c.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %k.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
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
%res23 = alloca i64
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
define available_externally i64 @ax_ne(i64 %p0, i64 %p1) inlinehint {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = call i64 @ax_eq(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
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
define available_externally i64 @ax_ord(i64 %p0) inlinehint {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%t0 = load i64, i64* %p.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = icmp ne i64 %t7, 1
%res9 = alloca i64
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
define available_externally i64 @ax_ord_char_at(i64 %p0, i64 %p1) inlinehint {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %i.a
%t10 = icmp slt i64 %t9, 1
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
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
%res23 = alloca i64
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
define available_externally i64 @ax_ord_index_p(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%sp.a = alloca i64
store i64 %p2, i64* %sp.a
%sn.a = alloca i64
store i64 %p3, i64* %sn.a
%t0 = load i64, i64* %c.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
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
%t12 = ashr i64 1, 1
%t13 = inttoptr i64 %t11 to i8*
%t14 = getelementptr i8, i8* %t13, i64 %t12
%t15 = bitcast i8* %t14 to i64*
%t16 = load i64, i64* %t15
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%t19 = sub i64 %t18, 3
%t20 = add i64 %t19, 1
%t21 = icmp ne i64 %t20, 1
%res22 = alloca i64
br i1 %t21, label %then22, label %else22
then22:
%t23 = load i64, i64* %c.a
%t24 = load i64, i64* %k.a
%t25 = load i64, i64* %sp.a
%t26 = load i64, i64* %sn.a
%t27 = call i64 @ax_ord_index_slow(i64 %t23, i64 %t24, i64 %t25, i64 %t26)
store i64 %t27, i64* %res22
br label %end22
else22:
%t28 = load i64, i64* %k.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%lres32 = alloca i64
%t33 = icmp ne i64 %t31, 1
br i1 %t33, label %lb32, label %lsc32
lb32:
%t34 = load i64, i64* %k.a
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
%lres44 = alloca i64
%t45 = icmp ne i64 %t43, 1
br i1 %t45, label %lb44, label %lsc44
lb44:
%t46 = load i64, i64* %k.a
%t47 = load i64, i64* %c.a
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
%res65 = alloca i64
br i1 %t64, label %then65, label %else65
then65:
%t66 = load i64, i64* %c.a
%t67 = ashr i64 33, 1
%t68 = inttoptr i64 %t66 to i8*
%t69 = getelementptr i8, i8* %t68, i64 %t67
%t70 = bitcast i8* %t69 to i64*
%t71 = load i64, i64* %t70
%t72 = load i64, i64* %k.a
%t73 = ashr i64 %t72, 1
%t74 = inttoptr i64 %t71 to i8*
%t75 = getelementptr i8, i8* %t74, i64 %t73
%t76 = load i8, i8* %t75
%t77 = zext i8 %t76 to i64
%t78 = shl i64 %t77, 1
%t79 = or i64 %t78, 1
store i64 %t79, i64* %res65
br label %end65
else65:
%t80 = load i64, i64* %c.a
%t81 = load i64, i64* %k.a
%t82 = load i64, i64* %sp.a
%t83 = load i64, i64* %sn.a
%t84 = call i64 @ax_ord_index_slow(i64 %t80, i64 %t81, i64 %t82, i64 %t83)
store i64 %t84, i64* %res65
br label %end65
end65:
%t85 = load i64, i64* %res65
store i64 %t85, i64* %res22
br label %end22
end22:
%t86 = load i64, i64* %res22
store i64 %t86, i64* %res5
br label %end5
end5:
%t87 = load i64, i64* %res5
ret i64 %t87
}
define available_externally i64 @ax_push(i64 %p0, i64 %p1) inlinehint {
entry:
%l.a = alloca i64
store i64 %p0, i64* %l.a
%x.a = alloca i64
store i64 %p1, i64* %x.a
%t0 = load i64, i64* %l.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%len.s8 = alloca i64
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
%res23 = alloca i64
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
%g.s27 = alloca i64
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
%$stmt$12030.s45 = alloca i64
store i64 %t33, i64* %$stmt$12030.s45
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
%$stmt$12045.s55 = alloca i64
store i64 %t46, i64* %$stmt$12045.s55
%t56 = load i64, i64* %l.a
ret i64 %t56
}
define available_externally i64 @ax_str_eq(i64 %p0, i64 %p1) inlinehint {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%la.s8 = alloca i64
store i64 %t7, i64* %la.s8
%t9 = load i64, i64* %b.a
%t10 = ashr i64 17, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%lb.s17 = alloca i64
store i64 %t16, i64* %lb.s17
%t18 = load i64, i64* %la.s8
%t19 = load i64, i64* %lb.s17
%t20 = sub i64 %t18, %t19
%t21 = add i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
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
%t37 = call i64 @ax_streq_bytes(i64 %t29, i64 %t35, i64 1, i64 %t36)
store i64 %t37, i64* %res23
br label %end23
end23:
%t38 = load i64, i64* %res23
ret i64 %t38
}
define available_externally i64 @ax_streq_bytes(i64 %p0, i64 %p1, i64 %p2, i64 %p3) inlinehint {
entry:
%pa.a = alloca i64
store i64 %p0, i64* %pa.a
%pb.a = alloca i64
store i64 %p1, i64* %pb.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %n.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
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
%res29 = alloca i64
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
define i64 @ax_fold(i64 %p0, i64 %p1, i64 %p2) {
entry:
%pend.a = alloca i64
store i64 %p0, i64* %pend.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%v.a = alloca i64
store i64 %p2, i64* %v.a
%t0 = load i64, i64* %i.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %v.a
store i64 %t7, i64* %res6
br label %end6
else6:
%t8 = load i64, i64* %pend.a
%t9 = load i64, i64* %i.a
%t10 = call i64 @ax_get_p(i64 %t8, i64 %t9, i64 ptrtoint ([226 x i8]* @.str0 to i64), i64 453)
%k.s11 = alloca i64
store i64 %t10, i64* %k.s11
%t12 = load i64, i64* %pend.a
%t13 = load i64, i64* %i.a
%t14 = add i64 3, -1
%t15 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t13, i64 %t14)
%t16 = extractvalue {i64, i1} %t15, 0
%t17 = extractvalue {i64, i1} %t15, 1
br i1 %t17, label %axtrap18, label %axok18
axtrap18:
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str1c, i64 0, i64 1) to i64
%t20 = call i64 @ax_cap_dead(i64 %t19)
unreachable
axok18:
%t21 = load i64, i64* %k.s11
%t22 = call i64 @ax_closure_fn(i64 %t21)
%t23 = call i64 @ax_closure_chk(i64 %t21, i64 5)
%t24 = inttoptr i64 %t22 to i64 (i64, i64)*
%t25 = load i64, i64* %v.a
%t26 = call i64 %t24(i64 %t21, i64 %t25)
%t28 = and i64 %t26, 1
%t29 = icmp ne i64 %t28, 0
br i1 %t29, label %castok27, label %castbad27
castbad27:
%t30 = call i64 @ax_cast_die(i64 %t26, i64 ptrtoint ([112 x i8]* @.str3 to i64), i64 225, i64 ptrtoint ([259 x i8]* @.str4 to i64), i64 519)
unreachable
castok27:
%t31 = call i64 @ax_fold(i64 %t12, i64 %t16, i64 %t26)
store i64 %t31, i64* %res6
br label %end6
end6:
%t32 = load i64, i64* %res6
ret i64 %t32
}
define i64 @ax_main() {
entry:
%t0 = call i64 @ax_argv(i64 3)
%t1 = call i64 @ax_str_to_int(i64 %t0)
%n.s2 = alloca i64
store i64 %t1, i64* %n.s2
%t3 = call i64 @ax_list()
%pend.s4 = alloca i64
store i64 %t3, i64* %pend.s4
%t5 = load i64, i64* @rgnh$1
%t6 = call i64 @ax_region_cur()
store i64 %t6, i64* @rgnh$1
%t7 = load i64, i64* %n.s2
%t8 = load i64, i64* %pend.s4
%t9 = call i64 @ax_work$osh$4(i64 1, i64 %t7, i64 %t8)
store i64 %t5, i64* @rgnh$1
%v.s10 = alloca i64
store i64 %t9, i64* %v.s10
%t11 = load i64, i64* %pend.s4
%t12 = load i64, i64* %pend.s4
%t13 = call i64 @ax_len(i64 %t12)
%t14 = add i64 3, -1
%t15 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t13, i64 %t14)
%t16 = extractvalue {i64, i1} %t15, 0
%t17 = extractvalue {i64, i1} %t15, 1
br i1 %t17, label %axtrap18, label %axok18
axtrap18:
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str24c, i64 0, i64 1) to i64
%t20 = call i64 @ax_cap_dead(i64 %t19)
unreachable
axok18:
%t21 = load i64, i64* %v.s10
%t22 = call i64 @ax_fold(i64 %t11, i64 %t16, i64 %t21)
%t23 = call i64 @ax_display(i64 %t22)
%t24 = call i64 @ax_print(i64 %t23)
%$stmt$198.s25 = alloca i64
store i64 %t22, i64* %$stmt$198.s25
ret i64 1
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
define i64 @ax_lam$3(i64 %p0, i64 %p1) {
entry:
%r.a = alloca i64
store i64 %p1, i64* %r.a
%t0 = load i64, i64* %r.a
%t2 = and i64 %t0, 1
%t3 = icmp ne i64 %t2, 0
br i1 %t3, label %castok1, label %castbad1
castbad1:
%t4 = call i64 @ax_cast_die(i64 %t0, i64 ptrtoint ([117 x i8]* @.str6 to i64), i64 235, i64 ptrtoint ([198 x i8]* @.str7 to i64), i64 397)
unreachable
castok1:
%r.s5 = alloca i64
store i64 %t0, i64* %r.s5
%t6 = load i64, i64* %r.s5
%t7 = add i64 3, -1
%t8 = call {i64, i1} @llvm.ssub.with.overflow.i64(i64 %t6, i64 %t7)
%t9 = extractvalue {i64, i1} %t8, 0
%t10 = extractvalue {i64, i1} %t8, 1
br i1 %t10, label %axtrap11, label %axok11
axtrap11:
%t12 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str8c, i64 0, i64 1) to i64
%t13 = call i64 @ax_cap_dead(i64 %t12)
unreachable
axok11:
ret i64 %t9
}
define i64 @ax_clause$Step$tick$2(i64 %p0, i64 %p1) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%pend.a = alloca i64
store i64 %p1, i64* %pend.a
%t0 = load i64, i64* @rgnh$1
%t1 = call i64 @ax_region_set(i64 %t0)
%$rgsv.s2 = alloca i64
store i64 %t1, i64* %$rgsv.s2
%t3 = load i64, i64* %pend.a
%t4 = call i64 @ax_make_closure(i64 ptrtoint (i64 (i64, i64)* @ax_lam$3 to i64), i64 1, i64 5)
%t5 = call i64 @ax_push(i64 %t3, i64 %t4)
%$stmt$31.s6 = alloca i64
store i64 %t5, i64* %$stmt$31.s6
%t7 = load i64, i64* %i.a
%t9 = and i64 %t7, 15
%t10 = trunc i64 %t9 to i1
br i1 %t10, label %gfx8, label %gdy8
gfx8:
%t11 = ashr i64 %t7, 1
%t12 = ashr i64 15, 1
%t13 = srem i64 %t11, %t12
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
br label %gfe8
gfe8:
br label %gj8
gdy8:
%t16 = call i64 @ax_arith_ok(i64 3, i64 %t7, i64 15)
%t17 = icmp eq i64 %t16, 1
br i1 %t17, label %axdtrap18, label %axdok18
axdtrap18:
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str10c, i64 0, i64 1) to i64
%t20 = call i64 @ax_cap_dead(i64 %t19)
unreachable
axdok18:
%t21 = call i64 @ax_arith_mod(i64 %t7, i64 15)
br label %gde8
gde8:
br label %gj8
gj8:
%t22 = phi i64 [ %t15, %gfe8 ], [ %t21, %gde8 ]
%$rgres.s23 = alloca i64
store i64 %t22, i64* %$rgres.s23
%t24 = load i64, i64* %$rgsv.s2
%t25 = call i64 @ax_region_set(i64 %t24)
%$rgu.s26 = alloca i64
store i64 %t25, i64* %$rgu.s26
%t27 = load i64, i64* %$rgres.s23
ret i64 %t27
}
define i64 @ax_work$osh$4(i64 %p0, i64 %p1, i64 %p2) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%pend.a = alloca i64
store i64 %p2, i64* %pend.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %n.a
%t2 = icmp sge i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
store i64 1, i64* %res7
br label %end7
else7:
%t8 = load i64, i64* %i.a
%t9 = load i64, i64* %pend.a
%t10 = call i64 @ax_clause$Step$tick$2(i64 %t8, i64 %t9)
%t12 = and i64 %t10, 3
%t13 = trunc i64 %t12 to i1
br i1 %t13, label %gfx11, label %gdy11
gfx11:
%t14 = add i64 3, -1
%t15 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t10, i64 %t14)
%t16 = extractvalue {i64, i1} %t15, 0
%t17 = extractvalue {i64, i1} %t15, 1
br i1 %t17, label %axtrap18, label %axok18
axtrap18:
%t19 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str12c, i64 0, i64 1) to i64
%t20 = call i64 @ax_cap_dead(i64 %t19)
unreachable
axok18:
br label %gfe11
gfe11:
br label %gj11
gdy11:
%t21 = call i64 @ax_arith_ok(i64 1, i64 %t10, i64 3)
%t22 = icmp eq i64 %t21, 1
br i1 %t22, label %axdtrap23, label %axdok23
axdtrap23:
%t24 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str14c, i64 0, i64 1) to i64
%t25 = call i64 @ax_cap_dead(i64 %t24)
unreachable
axdok23:
%t26 = call i64 @ax_arith_add(i64 %t10, i64 3)
br label %gde11
gde11:
br label %gj11
gj11:
%t27 = phi i64 [ %t16, %gfe11 ], [ %t26, %gde11 ]
%t28 = load i64, i64* %i.a
%t29 = add i64 3, -1
%t30 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t28, i64 %t29)
%t31 = extractvalue {i64, i1} %t30, 0
%t32 = extractvalue {i64, i1} %t30, 1
br i1 %t32, label %axtrap33, label %axok33
axtrap33:
%t34 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str16c, i64 0, i64 1) to i64
%t35 = call i64 @ax_cap_dead(i64 %t34)
unreachable
axok33:
%t36 = load i64, i64* %n.a
%t37 = load i64, i64* %pend.a
%t38 = call i64 @ax_work$osh$4(i64 %t31, i64 %t36, i64 %t37)
%t40 = and i64 %t27, %t38
%t41 = trunc i64 %t40 to i1
br i1 %t41, label %gfx39, label %gdy39
gfx39:
%t42 = add i64 %t38, -1
%t43 = call {i64, i1} @llvm.sadd.with.overflow.i64(i64 %t27, i64 %t42)
%t44 = extractvalue {i64, i1} %t43, 0
%t45 = extractvalue {i64, i1} %t43, 1
br i1 %t45, label %axtrap46, label %axok46
axtrap46:
%t47 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str18c, i64 0, i64 1) to i64
%t48 = call i64 @ax_cap_dead(i64 %t47)
unreachable
axok46:
br label %gfe39
gfe39:
br label %gj39
gdy39:
%t49 = call i64 @ax_arith_ok(i64 1, i64 %t27, i64 %t38)
%t50 = icmp eq i64 %t49, 1
br i1 %t50, label %axdtrap51, label %axdok51
axdtrap51:
%t52 = ptrtoint i64* getelementptr inbounds ([4 x i64], [4 x i64]* @.str20c, i64 0, i64 1) to i64
%t53 = call i64 @ax_cap_dead(i64 %t52)
unreachable
axdok51:
%t54 = call i64 @ax_arith_add(i64 %t27, i64 %t38)
br label %gde39
gde39:
br label %gj39
gj39:
%t55 = phi i64 [ %t44, %gfe39 ], [ %t54, %gde39 ]
%t57 = and i64 %t55, 1
%t58 = icmp ne i64 %t57, 0
br i1 %t58, label %castok56, label %castbad56
castbad56:
%t59 = call i64 @ax_cast_die(i64 %t55, i64 ptrtoint ([118 x i8]* @.str22 to i64), i64 237, i64 ptrtoint ([243 x i8]* @.str23 to i64), i64 487)
unreachable
castok56:
store i64 %t55, i64* %res7
br label %end7
end7:
%t60 = load i64, i64* %res7
ret i64 %t60
}
