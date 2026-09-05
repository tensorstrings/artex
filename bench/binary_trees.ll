@.str0 = private constant [17 x i8] c"\09 trees of depth "
@.str1 = private constant [9 x i8] c"\09 check: "
@.str2 = private constant [3 x i8] c"Nil"
@.str3 = private constant [22 x i8] c"stretch tree of depth "
@.str4 = private constant [9 x i8] c"\09 check: "
@.str5 = private constant [25 x i8] c"long lived tree of depth "
@.str6 = private constant [9 x i8] c"\09 check: "
@.str7 = private constant [3 x i8] c"Nil"
@.str8 = private constant [3 x i8] c"Nil"
@.str9 = private constant [4 x i8] c"Node"
@.str10 = private constant [4 x i8] c"Node"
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
declare i64 @ax_list()
declare i64 @ax_push(i64, i64)
declare i64 @ax_get(i64, i64)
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
define i64 @ax_$loop$main$1(i64 %p0, i64 %p1) {
entry:
%depth.a = alloca i64
store i64 %p0, i64* %depth.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %depth.a
%t1 = load i64, i64* %n.a
%t2 = call i64 @ax_ord_le(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %n.a
%t6 = load i64, i64* %depth.a
%t7 = sub i64 %t5, %t6
%t8 = add i64 %t7, 1
%t9 = add i64 %t8, 9
%t10 = add i64 %t9, -1
%t11 = call i64 @ax_pow2(i64 %t10)
%iters.s12 = alloca i64
store i64 %t11, i64* %iters.s12
%sum.s13 = alloca i64
store i64 1, i64* %sum.s13
%i.s14 = alloca i64
store i64 1, i64* %i.s14
%t15 = load i64, i64* %i.s14
%t16 = load i64, i64* %sum.s13
%t17 = load i64, i64* %depth.a
%t18 = load i64, i64* %iters.s12
%t19 = call i64 @ax_$loop$main$2(i64 %t15, i64 %t16, i64 %t17, i64 %t18)
%$lv$2.s20 = alloca i64
store i64 %t19, i64* %$lv$2.s20
%t21 = load i64, i64* %$lv$2.s20
%t22 = call i64 @ax_get(i64 %t21, i64 1)
%i.s23 = alloca i64
store i64 %t22, i64* %i.s23
%t24 = load i64, i64* %$lv$2.s20
%t25 = call i64 @ax_get(i64 %t24, i64 3)
%sum.s26 = alloca i64
store i64 %t25, i64* %sum.s26
%t27 = load i64, i64* %iters.s12
%t28 = call i64 @ax_to_str(i64 %t27)
%t29 = getelementptr [17 x i8], [17 x i8]* @.str0, i64 0, i64 0
%t30 = ptrtoint i8* %t29 to i64
%t31 = call i64 @ax_str_new(i64 %t30, i64 17)
%t32 = load i64, i64* %depth.a
%t33 = call i64 @ax_to_str(i64 %t32)
%t34 = getelementptr [9 x i8], [9 x i8]* @.str1, i64 0, i64 0
%t35 = ptrtoint i8* %t34 to i64
%t36 = call i64 @ax_str_new(i64 %t35, i64 9)
%t37 = load i64, i64* %sum.s26
%t38 = call i64 @ax_to_str(i64 %t37)
%t39 = call i64 @ax_concat(i64 %t36, i64 %t38)
%t40 = call i64 @ax_concat(i64 %t33, i64 %t39)
%t41 = call i64 @ax_concat(i64 %t31, i64 %t40)
%t42 = call i64 @ax_concat(i64 %t28, i64 %t41)
%t43 = call i64 @ax_display(i64 %t42)
%t44 = call i64 @ax_print(i64 %t43)
%$stmt$245.s45 = alloca i64
store i64 %t42, i64* %$stmt$245.s45
%t46 = load i64, i64* %depth.a
%t47 = add i64 %t46, 5
%t48 = add i64 %t47, -1
%depth.s49 = alloca i64
store i64 %t48, i64* %depth.s49
%$ld$1.s50 = alloca i64
store i64 1, i64* %$ld$1.s50
%t51 = load i64, i64* %depth.s49
%t52 = load i64, i64* %n.a
%t53 = call i64 @ax_$loop$main$1(i64 %t51, i64 %t52)
store i64 %t53, i64* %res4
br label %end4
else4:
%t54 = load i64, i64* %depth.a
store i64 %t54, i64* %res4
br label %end4
end4:
%t55 = load i64, i64* %res4
ret i64 %t55
}
define i64 @ax_$loop$main$2(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%sum.a = alloca i64
store i64 %p1, i64* %sum.a
%depth.a = alloca i64
store i64 %p2, i64* %depth.a
%iters.a = alloca i64
store i64 %p3, i64* %iters.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %iters.a
%t2 = call i64 @ax_ord_lt(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %sum.a
%t6 = load i64, i64* %depth.a
%t7 = call i64 @ax_make(i64 %t6)
%t8 = call i64 @ax_check(i64 %t7)
%t9 = add i64 %t5, %t8
%t10 = add i64 %t9, -1
%sum.s11 = alloca i64
store i64 %t10, i64* %sum.s11
%t12 = load i64, i64* %i.a
%t13 = add i64 %t12, 3
%t14 = add i64 %t13, -1
%i.s15 = alloca i64
store i64 %t14, i64* %i.s15
%$ld$2.s16 = alloca i64
store i64 1, i64* %$ld$2.s16
%t17 = load i64, i64* %i.s15
%t18 = load i64, i64* %sum.s11
%t19 = load i64, i64* %depth.a
%t20 = load i64, i64* %iters.a
%t21 = call i64 @ax_$loop$main$2(i64 %t17, i64 %t18, i64 %t19, i64 %t20)
store i64 %t21, i64* %res4
br label %end4
else4:
%t22 = call i64 @ax_list()
%t23 = load i64, i64* %i.a
%t24 = call i64 @ax_push(i64 %t22, i64 %t23)
%t25 = load i64, i64* %sum.a
%t26 = call i64 @ax_push(i64 %t24, i64 %t25)
store i64 %t26, i64* %res4
br label %end4
end4:
%t27 = load i64, i64* %res4
ret i64 %t27
}
define i64 @ax_$loop$pow2$1(i64 %p0, i64 %p1, i64 %p2) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%r.a = alloca i64
store i64 %p1, i64* %r.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %n.a
%t2 = call i64 @ax_ord_lt(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %r.a
%t6 = ashr i64 %t5, 1
%t7 = ashr i64 5, 1
%t8 = mul i64 %t6, %t7
%t9 = shl i64 %t8, 1
%t10 = or i64 %t9, 1
%r.s11 = alloca i64
store i64 %t10, i64* %r.s11
%t12 = load i64, i64* %i.a
%t13 = add i64 %t12, 3
%t14 = add i64 %t13, -1
%i.s15 = alloca i64
store i64 %t14, i64* %i.s15
%$ld$1.s16 = alloca i64
store i64 1, i64* %$ld$1.s16
%t17 = load i64, i64* %i.s15
%t18 = load i64, i64* %r.s11
%t19 = load i64, i64* %n.a
%t20 = call i64 @ax_$loop$pow2$1(i64 %t17, i64 %t18, i64 %t19)
store i64 %t20, i64* %res4
br label %end4
else4:
%t21 = call i64 @ax_list()
%t22 = load i64, i64* %i.a
%t23 = call i64 @ax_push(i64 %t21, i64 %t22)
%t24 = load i64, i64* %r.a
%t25 = call i64 @ax_push(i64 %t23, i64 %t24)
store i64 %t25, i64* %res4
br label %end4
end4:
%t26 = load i64, i64* %res4
ret i64 %t26
}
define i64 @ax_check(i64 %p0) {
entry:
%t.a = alloca i64
store i64 %p0, i64* %t.a
%t0 = load i64, i64* %t.a
%scrut1 = alloca i64
store i64 %t0, i64* %scrut1
%mres1 = alloca i64
%t2 = load i64, i64* %scrut1
%t3 = getelementptr [3 x i8], [3 x i8]* @.str2, i64 0, i64 0
%t4 = ptrtoint i8* %t3 to i64
%t5 = call i64 @ax_str_new(i64 %t4, i64 3)
%t6 = call i64 @ax_is_variant(i64 %t2, i64 %t5, i64 1)
%t7 = icmp ne i64 %t6, 1
br i1 %t7, label %marm8, label %mnext8
marm8:
%t9 = load i64, i64* %scrut1
store i64 1, i64* %mres1
br label %mend1
mnext8:
%t10 = load i64, i64* %scrut1
%t11 = call i64 @ax_field(i64 %t10, i64 1)
%l.m12 = alloca i64
store i64 %t11, i64* %l.m12
%t13 = call i64 @ax_field(i64 %t10, i64 3)
%r.m14 = alloca i64
store i64 %t13, i64* %r.m14
%t15 = load i64, i64* %l.m12
%t16 = call i64 @ax_check(i64 %t15)
%t17 = add i64 3, %t16
%t18 = add i64 %t17, -1
%t19 = load i64, i64* %r.m14
%t20 = call i64 @ax_check(i64 %t19)
%t21 = add i64 %t18, %t20
%t22 = add i64 %t21, -1
store i64 %t22, i64* %mres1
br label %mend1
mend1:
%t23 = load i64, i64* %mres1
ret i64 %t23
}
define i64 @ax_main() {
entry:
%t0 = call i64 @ax_max_depth()
%n.s1 = alloca i64
store i64 %t0, i64* %n.s1
%t2 = load i64, i64* %n.s1
%t3 = add i64 %t2, 3
%t4 = add i64 %t3, -1
%sd.s5 = alloca i64
store i64 %t4, i64* %sd.s5
%t6 = load i64, i64* %sd.s5
%t7 = call i64 @ax_make(i64 %t6)
%t8 = call i64 @ax_check(i64 %t7)
%stretch.s9 = alloca i64
store i64 %t8, i64* %stretch.s9
%t10 = getelementptr [22 x i8], [22 x i8]* @.str3, i64 0, i64 0
%t11 = ptrtoint i8* %t10 to i64
%t12 = call i64 @ax_str_new(i64 %t11, i64 22)
%t13 = load i64, i64* %sd.s5
%t14 = call i64 @ax_to_str(i64 %t13)
%t15 = getelementptr [9 x i8], [9 x i8]* @.str4, i64 0, i64 0
%t16 = ptrtoint i8* %t15 to i64
%t17 = call i64 @ax_str_new(i64 %t16, i64 9)
%t18 = load i64, i64* %stretch.s9
%t19 = call i64 @ax_to_str(i64 %t18)
%t20 = call i64 @ax_concat(i64 %t17, i64 %t19)
%t21 = call i64 @ax_concat(i64 %t14, i64 %t20)
%t22 = call i64 @ax_concat(i64 %t12, i64 %t21)
%t23 = call i64 @ax_display(i64 %t22)
%t24 = call i64 @ax_print(i64 %t23)
%$stmt$178.s25 = alloca i64
store i64 %t22, i64* %$stmt$178.s25
%t26 = load i64, i64* %n.s1
%t27 = call i64 @ax_make(i64 %t26)
%long.s28 = alloca i64
store i64 %t27, i64* %long.s28
%depth.s29 = alloca i64
store i64 9, i64* %depth.s29
%t30 = load i64, i64* %depth.s29
%t31 = load i64, i64* %n.s1
%t32 = call i64 @ax_$loop$main$1(i64 %t30, i64 %t31)
%depth.s33 = alloca i64
store i64 %t32, i64* %depth.s33
%t34 = load i64, i64* %long.s28
%t35 = call i64 @ax_check(i64 %t34)
%lc.s36 = alloca i64
store i64 %t35, i64* %lc.s36
%t37 = getelementptr [25 x i8], [25 x i8]* @.str5, i64 0, i64 0
%t38 = ptrtoint i8* %t37 to i64
%t39 = call i64 @ax_str_new(i64 %t38, i64 25)
%t40 = load i64, i64* %n.s1
%t41 = call i64 @ax_to_str(i64 %t40)
%t42 = getelementptr [9 x i8], [9 x i8]* @.str6, i64 0, i64 0
%t43 = ptrtoint i8* %t42 to i64
%t44 = call i64 @ax_str_new(i64 %t43, i64 9)
%t45 = load i64, i64* %lc.s36
%t46 = call i64 @ax_to_str(i64 %t45)
%t47 = call i64 @ax_concat(i64 %t44, i64 %t46)
%t48 = call i64 @ax_concat(i64 %t41, i64 %t47)
%t49 = call i64 @ax_concat(i64 %t39, i64 %t48)
%t50 = call i64 @ax_display(i64 %t49)
%t51 = call i64 @ax_print(i64 %t50)
%$stmt$263.s52 = alloca i64
store i64 %t49, i64* %$stmt$263.s52
ret i64 1
}
define i64 @ax_make(i64 %p0) {
entry:
%d.a = alloca i64
store i64 %p0, i64* %d.a
%t0 = load i64, i64* %d.a
%t1 = call i64 @ax_eq(i64 %t0, i64 1)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = getelementptr [3 x i8], [3 x i8]* @.str7, i64 0, i64 0
%t5 = ptrtoint i8* %t4 to i64
%t6 = call i64 @ax_str_new(i64 %t5, i64 3)
%t7 = call i64 @ax_ctor(i64 %t6, i64 1, i64 1, i64 1, i64 1)
%t8 = getelementptr [3 x i8], [3 x i8]* @.str8, i64 0, i64 0
%t9 = ptrtoint i8* %t8 to i64
%t10 = call i64 @ax_str_new(i64 %t9, i64 3)
%t11 = call i64 @ax_ctor(i64 %t10, i64 1, i64 1, i64 1, i64 1)
%t12 = getelementptr [4 x i8], [4 x i8]* @.str9, i64 0, i64 0
%t13 = ptrtoint i8* %t12 to i64
%t14 = call i64 @ax_str_new(i64 %t13, i64 4)
%t15 = call i64 @ax_ctor(i64 %t14, i64 5, i64 %t7, i64 %t11, i64 1)
store i64 %t15, i64* %res3
br label %end3
else3:
%t16 = load i64, i64* %d.a
%t17 = sub i64 %t16, 3
%t18 = add i64 %t17, 1
%t19 = call i64 @ax_make(i64 %t18)
%t20 = load i64, i64* %d.a
%t21 = sub i64 %t20, 3
%t22 = add i64 %t21, 1
%t23 = call i64 @ax_make(i64 %t22)
%t24 = getelementptr [4 x i8], [4 x i8]* @.str10, i64 0, i64 0
%t25 = ptrtoint i8* %t24 to i64
%t26 = call i64 @ax_str_new(i64 %t25, i64 4)
%t27 = call i64 @ax_ctor(i64 %t26, i64 5, i64 %t19, i64 %t23, i64 1)
store i64 %t27, i64* %res3
br label %end3
end3:
%t28 = load i64, i64* %res3
ret i64 %t28
}
define i64 @ax_max_depth() {
entry:
ret i64 35
}
define i64 @ax_pow2(i64 %p0) {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%r.s0 = alloca i64
store i64 3, i64* %r.s0
%i.s1 = alloca i64
store i64 1, i64* %i.s1
%t2 = load i64, i64* %i.s1
%t3 = load i64, i64* %r.s0
%t4 = load i64, i64* %n.a
%t5 = call i64 @ax_$loop$pow2$1(i64 %t2, i64 %t3, i64 %t4)
%$lv$1.s6 = alloca i64
store i64 %t5, i64* %$lv$1.s6
%t7 = load i64, i64* %$lv$1.s6
%t8 = call i64 @ax_get(i64 %t7, i64 1)
%i.s9 = alloca i64
store i64 %t8, i64* %i.s9
%t10 = load i64, i64* %$lv$1.s6
%t11 = call i64 @ax_get(i64 %t10, i64 3)
%r.s12 = alloca i64
store i64 %t11, i64* %r.s12
%t13 = load i64, i64* %r.s12
ret i64 %t13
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
