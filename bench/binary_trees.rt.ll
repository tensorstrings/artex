declare i8* @malloc(i64)
declare void @exit(i32)
declare i8* @memcpy(i8*, i8*, i64)
declare i8* @realloc(i8*, i64)
declare void @free(i8*)
declare i64 @write(i32, i8*, i64)
declare i8* @getenv(i8*)
declare i64 @strlen(i8*)
declare i32 @system(i8*)
declare i32 @open(i8*, i32, ...)
declare i64 @read(i32, i8*, i64)
declare i32 @close(i32)
declare i64 @lseek(i32, i64, i32)
declare i32 @poll(i8*, i64, i32)
declare i8* @dlopen(i8*, i32)
declare i8* @dlsym(i8*, i8*)
declare i8* @calloc(i64, i64)
declare double @strtod(i8*, i8*)
declare i64 @ax_args_n()
declare i64 @ax_args_p()
declare double @sqrt(double)
declare double @cbrt(double)
declare double @exp(double)
declare double @log(double)
declare double @log2(double)
declare double @log10(double)
declare double @sin(double)
declare double @cos(double)
declare double @tan(double)
declare double @asin(double)
declare double @acos(double)
declare double @atan(double)
declare double @sinh(double)
declare double @cosh(double)
declare double @tanh(double)
declare double @floor(double)
declare double @ceil(double)
declare double @round(double)
declare double @trunc(double)
declare double @pow(double, double)
declare double @atan2(double, double)
declare double @hypot(double, double)
define i64 @ax_fadd(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %r = fadd double %da, %db
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_fsub(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %r = fsub double %da, %db
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_fmul(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %r = fmul double %da, %db
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_fdiv(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %r = fdiv double %da, %db
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_flt(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %c = fcmp olt double %da, %db
  %z = zext i1 %c to i64
  %s = shl i64 %z, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_fle(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %c = fcmp ole double %da, %db
  %z = zext i1 %c to i64
  %s = shl i64 %z, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_feq(i64 %a, i64 %b) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %db = load double, double* %ppb
  %c = fcmp oeq double %da, %db
  %z = zext i1 %c to i64
  %s = shl i64 %z, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_ftoi(i64 %a) {
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  %i = fptosi double %da to i64
  %s = shl i64 %i, 1
  %f = or i64 %s, 1
  ret i64 %f
}
define i64 @ax_itof(i64 %n) {
  %un = ashr i64 %n, 1
  %r = sitofp i64 %un to double
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_boxf(double %d) {
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %d, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define double @ax_unboxf(i64 %v) {
  %pva = inttoptr i64 %v to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %da = load double, double* %ppa
  ret double %da
}
define i64 @ax_sqrt(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @sqrt(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_cbrt(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @cbrt(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_exp(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @exp(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_log(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @log(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_log2(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @log2(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_log10(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @log10(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_sin(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @sin(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_cos(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @cos(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_tan(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @tan(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_asin(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @asin(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_acos(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @acos(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_atan(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @atan(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_sinh(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @sinh(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_cosh(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @cosh(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_tanh(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @tanh(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_floor(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @floor(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_ceil(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @ceil(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_round(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @round(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_trunc(i64 %a) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %r = call double @trunc(double %da)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_pow(i64 %a, i64 %b) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %tb = and i64 %b, 1
  %isfxb = icmp eq i64 %tb, 1
  br i1 %isfxb, label %fixb, label %boxb
fixb:
  %ub = ashr i64 %b, 1
  %dfb = sitofp i64 %ub to double
  br label %jb
boxb:
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %dbb = load double, double* %ppb
  br label %jb
jb:
  %db = phi double [ %dfb, %fixb ], [ %dbb, %boxb ]
  %r = call double @pow(double %da, double %db)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_atan2(i64 %a, i64 %b) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %tb = and i64 %b, 1
  %isfxb = icmp eq i64 %tb, 1
  br i1 %isfxb, label %fixb, label %boxb
fixb:
  %ub = ashr i64 %b, 1
  %dfb = sitofp i64 %ub to double
  br label %jb
boxb:
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %dbb = load double, double* %ppb
  br label %jb
jb:
  %db = phi double [ %dfb, %fixb ], [ %dbb, %boxb ]
  %r = call double @atan2(double %da, double %db)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_hypot(i64 %a, i64 %b) {
  %ta = and i64 %a, 1
  %isfxa = icmp eq i64 %ta, 1
  br i1 %isfxa, label %fixa, label %boxa
fixa:
  %ua = ashr i64 %a, 1
  %dfa = sitofp i64 %ua to double
  br label %ja
boxa:
  %pva = inttoptr i64 %a to i8*
  %pda = getelementptr i8, i8* %pva, i64 8
  %ppa = bitcast i8* %pda to double*
  %dba = load double, double* %ppa
  br label %ja
ja:
  %da = phi double [ %dfa, %fixa ], [ %dba, %boxa ]
  %tb = and i64 %b, 1
  %isfxb = icmp eq i64 %tb, 1
  br i1 %isfxb, label %fixb, label %boxb
fixb:
  %ub = ashr i64 %b, 1
  %dfb = sitofp i64 %ub to double
  br label %jb
boxb:
  %pvb = inttoptr i64 %b to i8*
  %pdb = getelementptr i8, i8* %pvb, i64 8
  %ppb = bitcast i8* %pdb to double*
  %dbb = load double, double* %ppb
  br label %jb
jb:
  %db = phi double [ %dfb, %fixb ], [ %dbb, %boxb ]
  %r = call double @hypot(double %da, double %db)
  %cell = call i8* @malloc(i64 16)
  %ctp = bitcast i8* %cell to i64*
  store i64 6, i64* %ctp
  %cd8 = getelementptr i8, i8* %cell, i64 8
  %cdp = bitcast i8* %cd8 to double*
  store double %r, double* %cdp
  %res = ptrtoint i8* %cell to i64
  ret i64 %res
}
define i64 @ax_abs(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %v.a
%t5 = call i64 @ax_itof(i64 1)
%t6 = call i64 @ax_flt(i64 %t4, i64 %t5)
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
%t9 = call i64 @ax_itof(i64 1)
%t10 = load i64, i64* %v.a
%t11 = call i64 @ax_fsub(i64 %t9, i64 %t10)
store i64 %t11, i64* %res8
br label %end8
else8:
%t12 = load i64, i64* %v.a
%t13 = call i64 @ax_itof(i64 1)
%t14 = call i64 @ax_feq(i64 %t12, i64 %t13)
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
%t17 = call i64 @ax_itof(i64 1)
store i64 %t17, i64* %res16
br label %end16
else16:
%t18 = load i64, i64* %v.a
store i64 %t18, i64* %res16
br label %end16
end16:
%t19 = load i64, i64* %res16
store i64 %t19, i64* %res8
br label %end8
end8:
%t20 = load i64, i64* %res8
store i64 %t20, i64* %res3
br label %end3
else3:
%t21 = load i64, i64* %v.a
%t22 = icmp slt i64 %t21, 1
%t23 = zext i1 %t22 to i64
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %v.a
%t29 = sub i64 1, %t28
%t30 = add i64 %t29, 1
store i64 %t30, i64* %res27
br label %end27
else27:
%t31 = load i64, i64* %v.a
store i64 %t31, i64* %res27
br label %end27
end27:
%t32 = load i64, i64* %res27
store i64 %t32, i64* %res3
br label %end3
end3:
%t33 = load i64, i64* %res3
ret i64 %t33
}
define i64 @ax_argv(i64 %p0) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%t0 = load i64, i64* %i.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = call i64 @ax_str_alloc(i64 1)
store i64 %t7, i64* %res6
br label %end6
else6:
%t8 = load i64, i64* %i.a
%t9 = call i64 @ax_args_n()
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp slt i64 %t8, %t11
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = call i64 @ax_args_p()
%t19 = load i64, i64* %i.a
%t20 = ashr i64 %t19, 1
%t21 = ashr i64 17, 1
%t22 = mul i64 %t20, %t21
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = ashr i64 %t24, 1
%t26 = inttoptr i64 %t18 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%p.s30 = alloca i64
store i64 %t29, i64* %p.s30
%t31 = load i64, i64* %p.s30
%t32 = load i64, i64* %p.s30
%t33 = inttoptr i64 %t32 to i8*
%t34 = call i64 @strlen(i8* %t33)
%t35 = shl i64 %t34, 1
%t36 = or i64 %t35, 1
%t37 = ashr i64 %t36, 1
%t38 = call i64 @ax_str_new(i64 %t31, i64 %t37)
store i64 %t38, i64* %res17
br label %end17
else17:
%t39 = call i64 @ax_str_alloc(i64 1)
store i64 %t39, i64* %res17
br label %end17
end17:
%t40 = load i64, i64* %res17
store i64 %t40, i64* %res6
br label %end6
end6:
%t41 = load i64, i64* %res6
ret i64 %t41
}
define i64 @ax_arith_add(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %b.a
%t10 = call i64 @ax_fadd(i64 %t8, i64 %t9)
store i64 %t10, i64* %res7
br label %end7
else7:
%t11 = load i64, i64* %b.a
%t12 = and i64 %t11, 1
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
%t17 = load i64, i64* %a.a
%t18 = load i64, i64* %b.a
%t19 = call i64 @ax_cf(i64 %t18)
%t20 = call i64 @ax_fadd(i64 %t17, i64 %t19)
store i64 %t20, i64* %res16
br label %end16
else16:
%t21 = call i64 @ax_arith_die()
store i64 %t21, i64* %res16
br label %end16
end16:
%t22 = load i64, i64* %res16
store i64 %t22, i64* %res7
br label %end7
end7:
%t23 = load i64, i64* %res7
store i64 %t23, i64* %res3
br label %end3
else3:
%t24 = load i64, i64* %b.a
%t25 = call i64 @ax_isflt(i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %a.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = call i64 @ax_cf(i64 %t34)
%t36 = load i64, i64* %b.a
%t37 = call i64 @ax_fadd(i64 %t35, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = call i64 @ax_arith_die()
store i64 %t38, i64* %res33
br label %end33
end33:
%t39 = load i64, i64* %res33
store i64 %t39, i64* %res27
br label %end27
else27:
%t40 = load i64, i64* %a.a
%t41 = call i64 @ax_isstr(i64 %t40)
%t42 = icmp ne i64 %t41, 1
%res43 = alloca i64
br i1 %t42, label %then43, label %else43
then43:
%t44 = load i64, i64* %b.a
%t45 = call i64 @ax_isstr(i64 %t44)
%t46 = icmp ne i64 %t45, 1
%res47 = alloca i64
br i1 %t46, label %then47, label %else47
then47:
%t48 = load i64, i64* %a.a
%t49 = load i64, i64* %b.a
%t50 = call i64 @ax_concat(i64 %t48, i64 %t49)
store i64 %t50, i64* %res47
br label %end47
else47:
%t51 = call i64 @ax_arith_die()
store i64 %t51, i64* %res47
br label %end47
end47:
%t52 = load i64, i64* %res47
store i64 %t52, i64* %res43
br label %end43
else43:
%t53 = load i64, i64* %a.a
%t54 = call i64 @ax_islist(i64 %t53)
%t55 = icmp ne i64 %t54, 1
%res56 = alloca i64
br i1 %t55, label %then56, label %else56
then56:
%t57 = load i64, i64* %b.a
%t58 = call i64 @ax_islist(i64 %t57)
%t59 = icmp ne i64 %t58, 1
%res60 = alloca i64
br i1 %t59, label %then60, label %else60
then60:
%t61 = load i64, i64* %a.a
%t62 = load i64, i64* %b.a
%t63 = call i64 @ax_list_cat(i64 %t61, i64 %t62)
store i64 %t63, i64* %res60
br label %end60
else60:
%t64 = call i64 @ax_arith_die()
store i64 %t64, i64* %res60
br label %end60
end60:
%t65 = load i64, i64* %res60
store i64 %t65, i64* %res56
br label %end56
else56:
%t66 = load i64, i64* %a.a
%t67 = and i64 %t66, 1
%t68 = shl i64 %t67, 1
%t69 = or i64 %t68, 1
%t70 = icmp ne i64 %t69, 1
%res71 = alloca i64
br i1 %t70, label %then71, label %else71
then71:
%t72 = load i64, i64* %b.a
%t73 = and i64 %t72, 1
%t74 = shl i64 %t73, 1
%t75 = or i64 %t74, 1
%t76 = icmp ne i64 %t75, 1
%res77 = alloca i64
br i1 %t76, label %then77, label %else77
then77:
%t78 = load i64, i64* %a.a
%t79 = call i64 @ax_ci(i64 %t78)
%t80 = load i64, i64* %b.a
%t81 = call i64 @ax_ci(i64 %t80)
%t82 = add i64 %t79, %t81
%t83 = add i64 %t82, -1
store i64 %t83, i64* %res77
br label %end77
else77:
%t84 = call i64 @ax_arith_die()
store i64 %t84, i64* %res77
br label %end77
end77:
%t85 = load i64, i64* %res77
store i64 %t85, i64* %res71
br label %end71
else71:
%t86 = call i64 @ax_arith_die()
store i64 %t86, i64* %res71
br label %end71
end71:
%t87 = load i64, i64* %res71
store i64 %t87, i64* %res56
br label %end56
end56:
%t88 = load i64, i64* %res56
store i64 %t88, i64* %res43
br label %end43
end43:
%t89 = load i64, i64* %res43
store i64 %t89, i64* %res27
br label %end27
end27:
%t90 = load i64, i64* %res27
store i64 %t90, i64* %res3
br label %end3
end3:
%t91 = load i64, i64* %res3
ret i64 %t91
}
define i64 @ax_arith_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 57098536089740483, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 18257245637104361, i64 15)
%t4 = call i64 @ax_spack(i64 62024399554625731, i64 15)
%t5 = call i64 @ax_spack(i64 18233007593413355, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_concat(i64 %t3, i64 %t6)
%t8 = call i64 @ax_concat(i64 %t2, i64 %t7)
%t9 = call i64 @ax_spack(i64 22589238404498157, i64 15)
%t10 = call i64 @ax_spack(i64 64970796512372903, i64 15)
%t11 = call i64 @ax_spack(i64 26714588448317161, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_concat(i64 %t9, i64 %t12)
%t14 = call i64 @ax_spack(i64 26714588852840679, i64 15)
%t15 = call i64 @ax_spack(i64 61016705671552203, i64 15)
%t16 = call i64 @ax_spack(i64 18105429886953183, i64 15)
%t17 = call i64 @ax_concat(i64 %t15, i64 %t16)
%t18 = call i64 @ax_concat(i64 %t14, i64 %t17)
%t19 = call i64 @ax_concat(i64 %t13, i64 %t18)
%t20 = call i64 @ax_concat(i64 %t8, i64 %t19)
%t21 = call i64 @ax_spack(i64 58226694871375581, i64 15)
%t22 = call i64 @ax_spack(i64 64399352847721675, i64 15)
%t23 = call i64 @ax_spack(i64 18259487612127943, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_concat(i64 %t21, i64 %t24)
%t26 = call i64 @ax_spack(i64 59349717226766433, i64 15)
%t27 = call i64 @ax_spack(i64 62191162328926961, i64 15)
%t28 = call i64 @ax_spack(i64 61591243312120385, i64 15)
%t29 = call i64 @ax_concat(i64 %t27, i64 %t28)
%t30 = call i64 @ax_concat(i64 %t26, i64 %t29)
%t31 = call i64 @ax_concat(i64 %t25, i64 %t30)
%t32 = call i64 @ax_spack(i64 54694384625707211, i64 15)
%t33 = call i64 @ax_spack(i64 30089625792604389, i64 15)
%t34 = call i64 @ax_spack(i64 46311989189173361, i64 15)
%t35 = call i64 @ax_concat(i64 %t33, i64 %t34)
%t36 = call i64 @ax_concat(i64 %t32, i64 %t35)
%t37 = call i64 @ax_spack(i64 60869446434185307, i64 15)
%t38 = call i64 @ax_spack(i64 54829107347253983, i64 15)
%t39 = call i64 @ax_spack(i64 340971753, i64 9)
%t40 = call i64 @ax_concat(i64 %t38, i64 %t39)
%t41 = call i64 @ax_concat(i64 %t37, i64 %t40)
%t42 = call i64 @ax_concat(i64 %t36, i64 %t41)
%t43 = call i64 @ax_concat(i64 %t31, i64 %t42)
%t44 = call i64 @ax_concat(i64 %t20, i64 %t43)
%m.s45 = alloca i64
store i64 %t44, i64* %m.s45
%t46 = load i64, i64* %m.s45
%t47 = call i64 @ax_print(i64 %t46)
%p.s48 = alloca i64
store i64 %t47, i64* %p.s48
%t49 = ashr i64 3, 1
%t50 = trunc i64 %t49 to i32
call void @exit(i32 %t50)
unreachable
sxd51:
ret i64 1
}
define i64 @ax_arith_div(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %b.a
%t10 = call i64 @ax_fdiv(i64 %t8, i64 %t9)
store i64 %t10, i64* %res7
br label %end7
else7:
%t11 = load i64, i64* %b.a
%t12 = and i64 %t11, 1
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
%t17 = load i64, i64* %a.a
%t18 = load i64, i64* %b.a
%t19 = call i64 @ax_cf(i64 %t18)
%t20 = call i64 @ax_fdiv(i64 %t17, i64 %t19)
store i64 %t20, i64* %res16
br label %end16
else16:
%t21 = call i64 @ax_arith_die()
store i64 %t21, i64* %res16
br label %end16
end16:
%t22 = load i64, i64* %res16
store i64 %t22, i64* %res7
br label %end7
end7:
%t23 = load i64, i64* %res7
store i64 %t23, i64* %res3
br label %end3
else3:
%t24 = load i64, i64* %b.a
%t25 = call i64 @ax_isflt(i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %a.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = call i64 @ax_cf(i64 %t34)
%t36 = load i64, i64* %b.a
%t37 = call i64 @ax_fdiv(i64 %t35, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = call i64 @ax_arith_die()
store i64 %t38, i64* %res33
br label %end33
end33:
%t39 = load i64, i64* %res33
store i64 %t39, i64* %res27
br label %end27
else27:
%t40 = load i64, i64* %a.a
%t41 = and i64 %t40, 1
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = icmp ne i64 %t43, 1
%res45 = alloca i64
br i1 %t44, label %then45, label %else45
then45:
%t46 = load i64, i64* %b.a
%t47 = and i64 %t46, 1
%t48 = shl i64 %t47, 1
%t49 = or i64 %t48, 1
%t50 = icmp ne i64 %t49, 1
%res51 = alloca i64
br i1 %t50, label %then51, label %else51
then51:
%t52 = load i64, i64* %a.a
%t53 = call i64 @ax_ci(i64 %t52)
%t54 = load i64, i64* %b.a
%t55 = call i64 @ax_ci(i64 %t54)
%t56 = ashr i64 %t53, 1
%t57 = ashr i64 %t55, 1
%t58 = sdiv i64 %t56, %t57
%t59 = shl i64 %t58, 1
%t60 = or i64 %t59, 1
store i64 %t60, i64* %res51
br label %end51
else51:
%t61 = call i64 @ax_arith_die()
store i64 %t61, i64* %res51
br label %end51
end51:
%t62 = load i64, i64* %res51
store i64 %t62, i64* %res45
br label %end45
else45:
%t63 = call i64 @ax_arith_die()
store i64 %t63, i64* %res45
br label %end45
end45:
%t64 = load i64, i64* %res45
store i64 %t64, i64* %res27
br label %end27
end27:
%t65 = load i64, i64* %res27
store i64 %t65, i64* %res3
br label %end3
end3:
%t66 = load i64, i64* %res3
ret i64 %t66
}
define i64 @ax_arith_mod(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %b.a
%t10 = call i64 @ax_fmod(i64 %t8, i64 %t9)
store i64 %t10, i64* %res7
br label %end7
else7:
%t11 = load i64, i64* %b.a
%t12 = and i64 %t11, 1
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
%t17 = load i64, i64* %a.a
%t18 = load i64, i64* %b.a
%t19 = call i64 @ax_cf(i64 %t18)
%t20 = call i64 @ax_fmod(i64 %t17, i64 %t19)
store i64 %t20, i64* %res16
br label %end16
else16:
%t21 = call i64 @ax_arith_die()
store i64 %t21, i64* %res16
br label %end16
end16:
%t22 = load i64, i64* %res16
store i64 %t22, i64* %res7
br label %end7
end7:
%t23 = load i64, i64* %res7
store i64 %t23, i64* %res3
br label %end3
else3:
%t24 = load i64, i64* %b.a
%t25 = call i64 @ax_isflt(i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %a.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = call i64 @ax_cf(i64 %t34)
%t36 = load i64, i64* %b.a
%t37 = call i64 @ax_fmod(i64 %t35, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = call i64 @ax_arith_die()
store i64 %t38, i64* %res33
br label %end33
end33:
%t39 = load i64, i64* %res33
store i64 %t39, i64* %res27
br label %end27
else27:
%t40 = load i64, i64* %a.a
%t41 = and i64 %t40, 1
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = icmp ne i64 %t43, 1
%res45 = alloca i64
br i1 %t44, label %then45, label %else45
then45:
%t46 = load i64, i64* %b.a
%t47 = and i64 %t46, 1
%t48 = shl i64 %t47, 1
%t49 = or i64 %t48, 1
%t50 = icmp ne i64 %t49, 1
%res51 = alloca i64
br i1 %t50, label %then51, label %else51
then51:
%t52 = load i64, i64* %a.a
%t53 = call i64 @ax_ci(i64 %t52)
%t54 = load i64, i64* %b.a
%t55 = call i64 @ax_ci(i64 %t54)
%t56 = ashr i64 %t53, 1
%t57 = ashr i64 %t55, 1
%t58 = srem i64 %t56, %t57
%t59 = shl i64 %t58, 1
%t60 = or i64 %t59, 1
store i64 %t60, i64* %res51
br label %end51
else51:
%t61 = call i64 @ax_arith_die()
store i64 %t61, i64* %res51
br label %end51
end51:
%t62 = load i64, i64* %res51
store i64 %t62, i64* %res45
br label %end45
else45:
%t63 = call i64 @ax_arith_die()
store i64 %t63, i64* %res45
br label %end45
end45:
%t64 = load i64, i64* %res45
store i64 %t64, i64* %res27
br label %end27
end27:
%t65 = load i64, i64* %res27
store i64 %t65, i64* %res3
br label %end3
end3:
%t66 = load i64, i64* %res3
ret i64 %t66
}
define i64 @ax_arith_mul(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %b.a
%t10 = call i64 @ax_fmul(i64 %t8, i64 %t9)
store i64 %t10, i64* %res7
br label %end7
else7:
%t11 = load i64, i64* %b.a
%t12 = and i64 %t11, 1
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
%t17 = load i64, i64* %a.a
%t18 = load i64, i64* %b.a
%t19 = call i64 @ax_cf(i64 %t18)
%t20 = call i64 @ax_fmul(i64 %t17, i64 %t19)
store i64 %t20, i64* %res16
br label %end16
else16:
%t21 = call i64 @ax_arith_die()
store i64 %t21, i64* %res16
br label %end16
end16:
%t22 = load i64, i64* %res16
store i64 %t22, i64* %res7
br label %end7
end7:
%t23 = load i64, i64* %res7
store i64 %t23, i64* %res3
br label %end3
else3:
%t24 = load i64, i64* %b.a
%t25 = call i64 @ax_isflt(i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %a.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = call i64 @ax_cf(i64 %t34)
%t36 = load i64, i64* %b.a
%t37 = call i64 @ax_fmul(i64 %t35, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = call i64 @ax_arith_die()
store i64 %t38, i64* %res33
br label %end33
end33:
%t39 = load i64, i64* %res33
store i64 %t39, i64* %res27
br label %end27
else27:
%t40 = load i64, i64* %a.a
%t41 = and i64 %t40, 1
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = icmp ne i64 %t43, 1
%res45 = alloca i64
br i1 %t44, label %then45, label %else45
then45:
%t46 = load i64, i64* %b.a
%t47 = and i64 %t46, 1
%t48 = shl i64 %t47, 1
%t49 = or i64 %t48, 1
%t50 = icmp ne i64 %t49, 1
%res51 = alloca i64
br i1 %t50, label %then51, label %else51
then51:
%t52 = load i64, i64* %a.a
%t53 = call i64 @ax_ci(i64 %t52)
%t54 = load i64, i64* %b.a
%t55 = call i64 @ax_ci(i64 %t54)
%t56 = ashr i64 %t53, 1
%t57 = ashr i64 %t55, 1
%t58 = mul i64 %t56, %t57
%t59 = shl i64 %t58, 1
%t60 = or i64 %t59, 1
store i64 %t60, i64* %res51
br label %end51
else51:
%t61 = call i64 @ax_arith_die()
store i64 %t61, i64* %res51
br label %end51
end51:
%t62 = load i64, i64* %res51
store i64 %t62, i64* %res45
br label %end45
else45:
%t63 = call i64 @ax_arith_die()
store i64 %t63, i64* %res45
br label %end45
end45:
%t64 = load i64, i64* %res45
store i64 %t64, i64* %res27
br label %end27
end27:
%t65 = load i64, i64* %res27
store i64 %t65, i64* %res3
br label %end3
end3:
%t66 = load i64, i64* %res3
ret i64 %t66
}
define i64 @ax_arith_sub(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %b.a
%t10 = call i64 @ax_fsub(i64 %t8, i64 %t9)
store i64 %t10, i64* %res7
br label %end7
else7:
%t11 = load i64, i64* %b.a
%t12 = and i64 %t11, 1
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
%t17 = load i64, i64* %a.a
%t18 = load i64, i64* %b.a
%t19 = call i64 @ax_cf(i64 %t18)
%t20 = call i64 @ax_fsub(i64 %t17, i64 %t19)
store i64 %t20, i64* %res16
br label %end16
else16:
%t21 = call i64 @ax_arith_die()
store i64 %t21, i64* %res16
br label %end16
end16:
%t22 = load i64, i64* %res16
store i64 %t22, i64* %res7
br label %end7
end7:
%t23 = load i64, i64* %res7
store i64 %t23, i64* %res3
br label %end3
else3:
%t24 = load i64, i64* %b.a
%t25 = call i64 @ax_isflt(i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %a.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = call i64 @ax_cf(i64 %t34)
%t36 = load i64, i64* %b.a
%t37 = call i64 @ax_fsub(i64 %t35, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = call i64 @ax_arith_die()
store i64 %t38, i64* %res33
br label %end33
end33:
%t39 = load i64, i64* %res33
store i64 %t39, i64* %res27
br label %end27
else27:
%t40 = load i64, i64* %a.a
%t41 = and i64 %t40, 1
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = icmp ne i64 %t43, 1
%res45 = alloca i64
br i1 %t44, label %then45, label %else45
then45:
%t46 = load i64, i64* %b.a
%t47 = and i64 %t46, 1
%t48 = shl i64 %t47, 1
%t49 = or i64 %t48, 1
%t50 = icmp ne i64 %t49, 1
%res51 = alloca i64
br i1 %t50, label %then51, label %else51
then51:
%t52 = load i64, i64* %a.a
%t53 = call i64 @ax_ci(i64 %t52)
%t54 = load i64, i64* %b.a
%t55 = call i64 @ax_ci(i64 %t54)
%t56 = sub i64 %t53, %t55
%t57 = add i64 %t56, 1
store i64 %t57, i64* %res51
br label %end51
else51:
%t58 = call i64 @ax_arith_die()
store i64 %t58, i64* %res51
br label %end51
end51:
%t59 = load i64, i64* %res51
store i64 %t59, i64* %res45
br label %end45
else45:
%t60 = call i64 @ax_arith_die()
store i64 %t60, i64* %res45
br label %end45
end45:
%t61 = load i64, i64* %res45
store i64 %t61, i64* %res27
br label %end27
end27:
%t62 = load i64, i64* %res27
store i64 %t62, i64* %res3
br label %end3
end3:
%t63 = load i64, i64* %res3
ret i64 %t63
}
define i64 @ax_build_list(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%arr.a = alloca i64
store i64 %p0, i64* %arr.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%acc.a = alloca i64
store i64 %p3, i64* %acc.a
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
%t8 = load i64, i64* %arr.a
%t9 = load i64, i64* %i.a
%t10 = add i64 %t9, 3
%t11 = add i64 %t10, -1
%t12 = load i64, i64* %n.a
%t13 = load i64, i64* %acc.a
%t14 = load i64, i64* %arr.a
%t15 = load i64, i64* %i.a
%t16 = ashr i64 %t15, 1
%t17 = ashr i64 17, 1
%t18 = mul i64 %t16, %t17
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = ashr i64 %t20, 1
%t22 = inttoptr i64 %t14 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
%t25 = load i64, i64* %t24
%t26 = call i64 @ax_push(i64 %t13, i64 %t25)
%t27 = call i64 @ax_build_list(i64 %t8, i64 %t11, i64 %t12, i64 %t26)
store i64 %t27, i64* %res7
br label %end7
else7:
%t28 = load i64, i64* %acc.a
store i64 %t28, i64* %res7
br label %end7
end7:
%t29 = load i64, i64* %res7
ret i64 %t29
}
define i64 @ax_cap_dead(i64 %p0) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%t0 = load i64, i64* %m.a
%t1 = call i64 @ax_print(i64 %t0)
%p.s2 = alloca i64
store i64 %t1, i64* %p.s2
%t3 = ashr i64 3, 1
%t4 = trunc i64 %t3 to i32
call void @exit(i32 %t4)
unreachable
sxd5:
ret i64 1
}
define i64 @ax_cf(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %v.a
store i64 %t4, i64* %res3
br label %end3
else3:
%t5 = load i64, i64* %v.a
%t6 = call i64 @ax_ci(i64 %t5)
%t7 = call i64 @ax_itof(i64 %t6)
store i64 %t7, i64* %res3
br label %end3
end3:
%t8 = load i64, i64* %res3
ret i64 %t8
}
define i64 @ax_char_at(i64 %p0, i64 %p1) {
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
%t16 = call i64 @ax_str_alloc(i64 1)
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
%t25 = call i64 @ax_str_alloc(i64 3)
%out.s26 = alloca i64
store i64 %t25, i64* %out.s26
%t27 = load i64, i64* %out.s26
%t28 = ashr i64 33, 1
%t29 = inttoptr i64 %t27 to i8*
%t30 = getelementptr i8, i8* %t29, i64 %t28
%t31 = bitcast i8* %t30 to i64*
%t32 = load i64, i64* %t31
%t33 = load i64, i64* %h.a
%t34 = ashr i64 33, 1
%t35 = inttoptr i64 %t33 to i8*
%t36 = getelementptr i8, i8* %t35, i64 %t34
%t37 = bitcast i8* %t36 to i64*
%t38 = load i64, i64* %t37
%t39 = load i64, i64* %i.a
%t40 = ashr i64 %t39, 1
%t41 = inttoptr i64 %t38 to i8*
%t42 = getelementptr i8, i8* %t41, i64 %t40
%t43 = load i8, i8* %t42
%t44 = zext i8 %t43 to i64
%t45 = shl i64 %t44, 1
%t46 = or i64 %t45, 1
%t47 = ashr i64 %t46, 1
%t48 = trunc i64 %t47 to i8
%t49 = ashr i64 1, 1
%t50 = inttoptr i64 %t32 to i8*
%t51 = getelementptr i8, i8* %t50, i64 %t49
store i8 %t48, i8* %t51
%$stmt$5199.s52 = alloca i64
store i64 %t32, i64* %$stmt$5199.s52
%t53 = load i64, i64* %out.s26
store i64 %t53, i64* %res24
br label %end24
else24:
%t54 = call i64 @ax_str_alloc(i64 1)
store i64 %t54, i64* %res24
br label %end24
end24:
%t55 = load i64, i64* %res24
store i64 %t55, i64* %res15
br label %end15
end15:
%t56 = load i64, i64* %res15
ret i64 %t56
}
define i64 @ax_chr(i64 %p0) {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%t0 = call i64 @ax_str_alloc(i64 3)
%out.s1 = alloca i64
store i64 %t0, i64* %out.s1
%t2 = load i64, i64* %out.s1
%t3 = ashr i64 33, 1
%t4 = inttoptr i64 %t2 to i8*
%t5 = getelementptr i8, i8* %t4, i64 %t3
%t6 = bitcast i8* %t5 to i64*
%t7 = load i64, i64* %t6
%t8 = load i64, i64* %n.a
%t9 = ashr i64 %t8, 1
%t10 = trunc i64 %t9 to i8
%t11 = ashr i64 1, 1
%t12 = inttoptr i64 %t7 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
store i8 %t10, i8* %t13
%$stmt$5133.s14 = alloca i64
store i64 %t7, i64* %$stmt$5133.s14
%t15 = load i64, i64* %out.s1
ret i64 %t15
}
define i64 @ax_ci(i64 %p0) {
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
%t6 = load i64, i64* %v.a
store i64 %t6, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t7 = load i64, i64* %res5
ret i64 %t7
}
define i64 @ax_clamp(i64 %p0, i64 %p1, i64 %p2) {
entry:
%x.a = alloca i64
store i64 %p0, i64* %x.a
%lo.a = alloca i64
store i64 %p1, i64* %lo.a
%hi.a = alloca i64
store i64 %p2, i64* %hi.a
%t0 = load i64, i64* %x.a
%t1 = load i64, i64* %lo.a
%t2 = call i64 @ax_max(i64 %t0, i64 %t1)
%t3 = load i64, i64* %hi.a
%t4 = call i64 @ax_min(i64 %t2, i64 %t3)
ret i64 %t4
}
define i64 @ax_clampstart(i64 %p0, i64 %p1) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%len.a = alloca i64
store i64 %p1, i64* %len.a
%t0 = load i64, i64* %s.a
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
%t7 = load i64, i64* %len.a
%t8 = load i64, i64* %s.a
%t9 = icmp slt i64 %t7, %t8
%t10 = zext i1 %t9 to i64
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
%t15 = load i64, i64* %len.a
store i64 %t15, i64* %res14
br label %end14
else14:
%t16 = load i64, i64* %s.a
store i64 %t16, i64* %res14
br label %end14
end14:
%t17 = load i64, i64* %res14
store i64 %t17, i64* %res6
br label %end6
end6:
%t18 = load i64, i64* %res6
ret i64 %t18
}
define i64 @ax_closure_arity_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 54865908808302787, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 61012751715855065, i64 15)
%t4 = call i64 @ax_spack(i64 65534115327822553, i64 15)
%t5 = call i64 @ax_concat(i64 %t3, i64 %t4)
%t6 = call i64 @ax_concat(i64 %t2, i64 %t5)
%t7 = call i64 @ax_spack(i64 67062284289589457, i64 15)
%t8 = call i64 @ax_spack(i64 64389878294306533, i64 15)
%t9 = call i64 @ax_concat(i64 %t7, i64 %t8)
%t10 = call i64 @ax_spack(i64 64389944632862931, i64 15)
%t11 = call i64 @ax_spack(i64 58107902563502825, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_concat(i64 %t9, i64 %t12)
%t14 = call i64 @ax_concat(i64 %t6, i64 %t13)
%t15 = call i64 @ax_spack(i64 1331817, i64 7)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%m.s17 = alloca i64
store i64 %t16, i64* %m.s17
%t18 = load i64, i64* %m.s17
%t19 = call i64 @ax_print(i64 %t18)
%p.s20 = alloca i64
store i64 %t19, i64* %p.s20
%t21 = ashr i64 3, 1
%t22 = trunc i64 %t21 to i32
call void @exit(i32 %t22)
unreachable
sxd23:
ret i64 1
}
define i64 @ax_closure_cap(i64 %p0, i64 %p1) {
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
define i64 @ax_closure_chk(i64 %p0, i64 %p1) {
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
define i64 @ax_closure_fn(i64 %p0) {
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
define i64 @ax_closure_set(i64 %p0, i64 %p1, i64 %p2) {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%v.a = alloca i64
store i64 %p2, i64* %v.a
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
%t36 = load i64, i64* %v.a
%t37 = ashr i64 %t35, 1
%t38 = inttoptr i64 %t29 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
store i64 %t36, i64* %t40
store i64 %t29, i64* %res23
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
%g.s43 = alloca i64
store i64 %t42, i64* %g.s43
%t44 = load i64, i64* %h.a
ret i64 %t44
}
define i64 @ax_concat(i64 %p0, i64 %p1) {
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
%t20 = add i64 %t18, %t19
%t21 = add i64 %t20, -1
%t22 = call i64 @ax_str_alloc(i64 %t21)
%out.s23 = alloca i64
store i64 %t22, i64* %out.s23
%t24 = load i64, i64* %out.s23
%t25 = ashr i64 33, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%obuf.s30 = alloca i64
store i64 %t29, i64* %obuf.s30
%t31 = load i64, i64* %a.a
%t32 = ashr i64 33, 1
%t33 = inttoptr i64 %t31 to i8*
%t34 = getelementptr i8, i8* %t33, i64 %t32
%t35 = bitcast i8* %t34 to i64*
%t36 = load i64, i64* %t35
%t37 = load i64, i64* %obuf.s30
%t38 = load i64, i64* %la.s8
%t39 = call i64 @ax_copy(i64 %t36, i64 1, i64 %t37, i64 1, i64 %t38)
%$stmt$5079.s40 = alloca i64
store i64 %t39, i64* %$stmt$5079.s40
%t41 = load i64, i64* %b.a
%t42 = ashr i64 33, 1
%t43 = inttoptr i64 %t41 to i8*
%t44 = getelementptr i8, i8* %t43, i64 %t42
%t45 = bitcast i8* %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = load i64, i64* %obuf.s30
%t48 = load i64, i64* %la.s8
%t49 = load i64, i64* %lb.s17
%t50 = call i64 @ax_copy(i64 %t46, i64 1, i64 %t47, i64 %t48, i64 %t49)
%$stmt$5096.s51 = alloca i64
store i64 %t50, i64* %$stmt$5096.s51
%t52 = load i64, i64* %out.s23
ret i64 %t52
}
define i64 @ax_copy(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%so.a = alloca i64
store i64 %p1, i64* %so.a
%dst.a = alloca i64
store i64 %p2, i64* %dst.a
%doo.a = alloca i64
store i64 %p3, i64* %doo.a
%n.a = alloca i64
store i64 %p4, i64* %n.a
%t0 = load i64, i64* %dst.a
%t1 = load i64, i64* %doo.a
%t2 = load i64, i64* %src.a
%t3 = load i64, i64* %so.a
%t4 = load i64, i64* %n.a
%t5 = ashr i64 %t1, 1
%t6 = inttoptr i64 %t0 to i8*
%t7 = getelementptr i8, i8* %t6, i64 %t5
%t8 = ashr i64 %t3, 1
%t9 = inttoptr i64 %t2 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = ashr i64 %t4, 1
%t12 = call i8* @memcpy(i8* %t7, i8* %t10, i64 %t11)
ret i64 %t0
}
define i64 @ax_cpd2(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_is_cpd(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_is_cpd(i64 %t4)
store i64 %t5, i64* %res3
br label %end3
else3:
store i64 1, i64* %res3
br label %end3
end3:
%t6 = load i64, i64* %res3
ret i64 %t6
}
define i64 @ax_cstr(i64 %p0) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%t0 = load i64, i64* %s.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %n.s8
%t10 = add i64 %t9, 3
%t11 = add i64 %t10, -1
%t12 = ashr i64 %t11, 1
%t13 = call i8* @malloc(i64 %t12)
%t14 = ptrtoint i8* %t13 to i64
%buf.s15 = alloca i64
store i64 %t14, i64* %buf.s15
%t16 = load i64, i64* %s.a
%t17 = ashr i64 33, 1
%t18 = inttoptr i64 %t16 to i8*
%t19 = getelementptr i8, i8* %t18, i64 %t17
%t20 = bitcast i8* %t19 to i64*
%t21 = load i64, i64* %t20
%t22 = load i64, i64* %buf.s15
%t23 = load i64, i64* %n.s8
%t24 = call i64 @ax_copy(i64 %t21, i64 1, i64 %t22, i64 1, i64 %t23)
%$stmt$11241.s25 = alloca i64
store i64 %t24, i64* %$stmt$11241.s25
%t26 = load i64, i64* %buf.s15
%t27 = load i64, i64* %n.s8
%t28 = ashr i64 1, 1
%t29 = trunc i64 %t28 to i8
%t30 = ashr i64 %t27, 1
%t31 = inttoptr i64 %t26 to i8*
%t32 = getelementptr i8, i8* %t31, i64 %t30
store i8 %t29, i8* %t32
%$stmt$11258.s33 = alloca i64
store i64 %t26, i64* %$stmt$11258.s33
%t34 = load i64, i64* %buf.s15
ret i64 %t34
}
define i64 @ax_ctor(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%name.a = alloca i64
store i64 %p0, i64* %name.a
%arity.a = alloca i64
store i64 %p1, i64* %arity.a
%f0.a = alloca i64
store i64 %p2, i64* %f0.a
%f1.a = alloca i64
store i64 %p3, i64* %f1.a
%f2.a = alloca i64
store i64 %p4, i64* %f2.a
%t0 = load i64, i64* %arity.a
%t1 = icmp slt i64 %t0, 7
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
store i64 7, i64* %res6
br label %end6
else6:
%t7 = load i64, i64* %arity.a
store i64 %t7, i64* %res6
br label %end6
end6:
%t8 = load i64, i64* %res6
%t9 = ashr i64 %t8, 1
%t10 = ashr i64 17, 1
%t11 = mul i64 %t9, %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = add i64 49, %t13
%t15 = add i64 %t14, -1
%t16 = ashr i64 %t15, 1
%t17 = call i8* @malloc(i64 %t16)
%t18 = ptrtoint i8* %t17 to i64
%cell.s19 = alloca i64
store i64 %t18, i64* %cell.s19
%t20 = load i64, i64* %cell.s19
%t21 = ashr i64 9, 1
%t22 = ashr i64 1, 1
%t23 = inttoptr i64 %t20 to i8*
%t24 = getelementptr i8, i8* %t23, i64 %t22
%t25 = bitcast i8* %t24 to i64*
store i64 %t21, i64* %t25
%$stmt$8358.s26 = alloca i64
store i64 %t20, i64* %$stmt$8358.s26
%t27 = load i64, i64* %cell.s19
%t28 = load i64, i64* %name.a
%t29 = ashr i64 17, 1
%t30 = inttoptr i64 %t27 to i8*
%t31 = getelementptr i8, i8* %t30, i64 %t29
%t32 = bitcast i8* %t31 to i64*
store i64 %t28, i64* %t32
%$stmt$8369.s33 = alloca i64
store i64 %t27, i64* %$stmt$8369.s33
%t34 = load i64, i64* %cell.s19
%t35 = load i64, i64* %arity.a
%t36 = ashr i64 %t35, 1
%t37 = ashr i64 33, 1
%t38 = inttoptr i64 %t34 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
store i64 %t36, i64* %t40
%$stmt$8377.s41 = alloca i64
store i64 %t34, i64* %$stmt$8377.s41
%t42 = load i64, i64* %cell.s19
%t43 = load i64, i64* %f0.a
%t44 = ashr i64 49, 1
%t45 = inttoptr i64 %t42 to i8*
%t46 = getelementptr i8, i8* %t45, i64 %t44
%t47 = bitcast i8* %t46 to i64*
store i64 %t43, i64* %t47
%$stmt$8388.s48 = alloca i64
store i64 %t42, i64* %$stmt$8388.s48
%t49 = load i64, i64* %cell.s19
%t50 = load i64, i64* %f1.a
%t51 = ashr i64 65, 1
%t52 = inttoptr i64 %t49 to i8*
%t53 = getelementptr i8, i8* %t52, i64 %t51
%t54 = bitcast i8* %t53 to i64*
store i64 %t50, i64* %t54
%$stmt$8396.s55 = alloca i64
store i64 %t49, i64* %$stmt$8396.s55
%t56 = load i64, i64* %cell.s19
%t57 = load i64, i64* %f2.a
%t58 = ashr i64 81, 1
%t59 = inttoptr i64 %t56 to i8*
%t60 = getelementptr i8, i8* %t59, i64 %t58
%t61 = bitcast i8* %t60 to i64*
store i64 %t57, i64* %t61
%$stmt$8404.s62 = alloca i64
store i64 %t56, i64* %$stmt$8404.s62
%t63 = load i64, i64* %cell.s19
ret i64 %t63
}
define i64 @ax_ctor_set(i64 %p0, i64 %p1, i64 %p2) {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%v.a = alloca i64
store i64 %p2, i64* %v.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%arity.s8 = alloca i64
store i64 %t7, i64* %arity.s8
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
%t17 = load i64, i64* %arity.s8
%t18 = icmp slt i64 %t16, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %h.a
%t25 = load i64, i64* %i.a
%t26 = ashr i64 %t25, 1
%t27 = ashr i64 17, 1
%t28 = mul i64 %t26, %t27
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = add i64 49, %t30
%t32 = add i64 %t31, -1
%t33 = load i64, i64* %v.a
%t34 = ashr i64 %t32, 1
%t35 = inttoptr i64 %t24 to i8*
%t36 = getelementptr i8, i8* %t35, i64 %t34
%t37 = bitcast i8* %t36 to i64*
store i64 %t33, i64* %t37
store i64 %t24, i64* %res23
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
%g.s40 = alloca i64
store i64 %t39, i64* %g.s40
%t41 = load i64, i64* %h.a
ret i64 %t41
}
define i64 @ax_dict() {
entry:
%t0 = ashr i64 113, 1
%t1 = call i8* @malloc(i64 %t0)
%t2 = ptrtoint i8* %t1 to i64
%cell.s3 = alloca i64
store i64 %t2, i64* %cell.s3
%t4 = load i64, i64* %cell.s3
%t5 = ashr i64 7, 1
%t6 = ashr i64 1, 1
%t7 = inttoptr i64 %t4 to i8*
%t8 = getelementptr i8, i8* %t7, i64 %t6
%t9 = bitcast i8* %t8 to i64*
store i64 %t5, i64* %t9
%$stmt$6840.s10 = alloca i64
store i64 %t4, i64* %$stmt$6840.s10
%t11 = load i64, i64* %cell.s3
%t12 = ashr i64 1, 1
%t13 = ashr i64 17, 1
%t14 = inttoptr i64 %t11 to i8*
%t15 = getelementptr i8, i8* %t14, i64 %t13
%t16 = bitcast i8* %t15 to i64*
store i64 %t12, i64* %t16
%$stmt$6851.s17 = alloca i64
store i64 %t11, i64* %$stmt$6851.s17
%t18 = load i64, i64* %cell.s3
%t19 = ashr i64 1, 1
%t20 = ashr i64 33, 1
%t21 = inttoptr i64 %t18 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
store i64 %t19, i64* %t23
%$stmt$6862.s24 = alloca i64
store i64 %t18, i64* %$stmt$6862.s24
%t25 = load i64, i64* %cell.s3
%t26 = ashr i64 1, 1
%t27 = ashr i64 49, 1
%t28 = inttoptr i64 %t25 to i8*
%t29 = getelementptr i8, i8* %t28, i64 %t27
%t30 = bitcast i8* %t29 to i64*
store i64 %t26, i64* %t30
%$stmt$6873.s31 = alloca i64
store i64 %t25, i64* %$stmt$6873.s31
%t32 = load i64, i64* %cell.s3
%t33 = ashr i64 1, 1
%t34 = ashr i64 65, 1
%t35 = inttoptr i64 %t32 to i8*
%t36 = getelementptr i8, i8* %t35, i64 %t34
%t37 = bitcast i8* %t36 to i64*
store i64 %t33, i64* %t37
%$stmt$6884.s38 = alloca i64
store i64 %t32, i64* %$stmt$6884.s38
%t39 = load i64, i64* %cell.s3
%t40 = ashr i64 1, 1
%t41 = ashr i64 81, 1
%t42 = inttoptr i64 %t39 to i8*
%t43 = getelementptr i8, i8* %t42, i64 %t41
%t44 = bitcast i8* %t43 to i64*
store i64 %t40, i64* %t44
%$stmt$6895.s45 = alloca i64
store i64 %t39, i64* %$stmt$6895.s45
%t46 = load i64, i64* %cell.s3
%t47 = ashr i64 1, 1
%t48 = ashr i64 97, 1
%t49 = inttoptr i64 %t46 to i8*
%t50 = getelementptr i8, i8* %t49, i64 %t48
%t51 = bitcast i8* %t50 to i64*
store i64 %t47, i64* %t51
%$stmt$6906.s52 = alloca i64
store i64 %t46, i64* %$stmt$6906.s52
%t53 = load i64, i64* %cell.s3
ret i64 %t53
}
define i64 @ax_dict_copy(i64 %p0) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%t0 = load i64, i64* %m.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = ashr i64 113, 1
%t10 = call i8* @malloc(i64 %t9)
%t11 = ptrtoint i8* %t10 to i64
%cell.s12 = alloca i64
store i64 %t11, i64* %cell.s12
%t13 = load i64, i64* %cell.s12
%t14 = ashr i64 7, 1
%t15 = ashr i64 1, 1
%t16 = inttoptr i64 %t13 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
store i64 %t14, i64* %t18
%$stmt$7677.s19 = alloca i64
store i64 %t13, i64* %$stmt$7677.s19
%t20 = load i64, i64* %cell.s12
%t21 = load i64, i64* %n.s8
%t22 = ashr i64 %t21, 1
%t23 = ashr i64 17, 1
%t24 = inttoptr i64 %t20 to i8*
%t25 = getelementptr i8, i8* %t24, i64 %t23
%t26 = bitcast i8* %t25 to i64*
store i64 %t22, i64* %t26
%$stmt$7688.s27 = alloca i64
store i64 %t20, i64* %$stmt$7688.s27
%t28 = load i64, i64* %cell.s12
%t29 = load i64, i64* %n.s8
%t30 = ashr i64 %t29, 1
%t31 = ashr i64 33, 1
%t32 = inttoptr i64 %t28 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
store i64 %t30, i64* %t34
%$stmt$7699.s35 = alloca i64
store i64 %t28, i64* %$stmt$7699.s35
%t36 = load i64, i64* %n.s8
%t37 = icmp slt i64 %t36, 3
%t38 = zext i1 %t37 to i64
%t39 = shl i64 %t38, 1
%t40 = or i64 %t39, 1
%t41 = icmp ne i64 %t40, 1
%res42 = alloca i64
br i1 %t41, label %then42, label %else42
then42:
store i64 17, i64* %res42
br label %end42
else42:
%t43 = load i64, i64* %n.s8
%t44 = ashr i64 %t43, 1
%t45 = ashr i64 17, 1
%t46 = mul i64 %t44, %t45
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
store i64 %t48, i64* %res42
br label %end42
end42:
%t49 = load i64, i64* %res42
%sz.s50 = alloca i64
store i64 %t49, i64* %sz.s50
%t51 = load i64, i64* %sz.s50
%t52 = ashr i64 %t51, 1
%t53 = call i8* @malloc(i64 %t52)
%t54 = ptrtoint i8* %t53 to i64
%nk.s55 = alloca i64
store i64 %t54, i64* %nk.s55
%t56 = load i64, i64* %sz.s50
%t57 = ashr i64 %t56, 1
%t58 = call i8* @malloc(i64 %t57)
%t59 = ptrtoint i8* %t58 to i64
%nv.s60 = alloca i64
store i64 %t59, i64* %nv.s60
%t61 = load i64, i64* %m.a
%t62 = ashr i64 49, 1
%t63 = inttoptr i64 %t61 to i8*
%t64 = getelementptr i8, i8* %t63, i64 %t62
%t65 = bitcast i8* %t64 to i64*
%t66 = load i64, i64* %t65
%t67 = load i64, i64* %nk.s55
%t68 = load i64, i64* %n.s8
%t69 = call i64 @ax_wcopy(i64 %t66, i64 %t67, i64 %t68)
%$stmt$7740.s70 = alloca i64
store i64 %t69, i64* %$stmt$7740.s70
%t71 = load i64, i64* %m.a
%t72 = ashr i64 65, 1
%t73 = inttoptr i64 %t71 to i8*
%t74 = getelementptr i8, i8* %t73, i64 %t72
%t75 = bitcast i8* %t74 to i64*
%t76 = load i64, i64* %t75
%t77 = load i64, i64* %nv.s60
%t78 = load i64, i64* %n.s8
%t79 = call i64 @ax_wcopy(i64 %t76, i64 %t77, i64 %t78)
%$stmt$7753.s80 = alloca i64
store i64 %t79, i64* %$stmt$7753.s80
%t81 = load i64, i64* %cell.s12
%t82 = load i64, i64* %nk.s55
%t83 = ashr i64 49, 1
%t84 = inttoptr i64 %t81 to i8*
%t85 = getelementptr i8, i8* %t84, i64 %t83
%t86 = bitcast i8* %t85 to i64*
store i64 %t82, i64* %t86
%$stmt$7766.s87 = alloca i64
store i64 %t81, i64* %$stmt$7766.s87
%t88 = load i64, i64* %cell.s12
%t89 = load i64, i64* %nv.s60
%t90 = ashr i64 65, 1
%t91 = inttoptr i64 %t88 to i8*
%t92 = getelementptr i8, i8* %t91, i64 %t90
%t93 = bitcast i8* %t92 to i64*
store i64 %t89, i64* %t93
%$stmt$7774.s94 = alloca i64
store i64 %t88, i64* %$stmt$7774.s94
%t95 = load i64, i64* %cell.s12
%t96 = ashr i64 1, 1
%t97 = ashr i64 81, 1
%t98 = inttoptr i64 %t95 to i8*
%t99 = getelementptr i8, i8* %t98, i64 %t97
%t100 = bitcast i8* %t99 to i64*
store i64 %t96, i64* %t100
%$stmt$7782.s101 = alloca i64
store i64 %t95, i64* %$stmt$7782.s101
%t102 = load i64, i64* %cell.s12
%t103 = ashr i64 1, 1
%t104 = ashr i64 97, 1
%t105 = inttoptr i64 %t102 to i8*
%t106 = getelementptr i8, i8* %t105, i64 %t104
%t107 = bitcast i8* %t106 to i64*
store i64 %t103, i64* %t107
%$stmt$7793.s108 = alloca i64
store i64 %t102, i64* %$stmt$7793.s108
%t109 = load i64, i64* %n.s8
%t110 = icmp sgt i64 %t109, 17
%t111 = zext i1 %t110 to i64
%t112 = shl i64 %t111, 1
%t113 = or i64 %t112, 1
%t114 = icmp ne i64 %t113, 1
%res115 = alloca i64
br i1 %t114, label %then115, label %else115
then115:
%t116 = load i64, i64* %cell.s12
%t117 = load i64, i64* %n.s8
%t118 = call i64 @ax_icap_for(i64 %t117, i64 65)
%t119 = call i64 @ax_idx_build(i64 %t116, i64 %t118)
store i64 %t119, i64* %res115
br label %end115
else115:
store i64 1, i64* %res115
br label %end115
end115:
%t120 = load i64, i64* %res115
%b.s121 = alloca i64
store i64 %t120, i64* %b.s121
%t122 = load i64, i64* %cell.s12
ret i64 %t122
}
define i64 @ax_digits(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%bp.a = alloca i64
store i64 %p0, i64* %bp.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%acc.a = alloca i64
store i64 %p3, i64* %acc.a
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
%t8 = load i64, i64* %bp.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = inttoptr i64 %t8 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = load i8, i8* %t12
%t14 = zext i8 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%c.s17 = alloca i64
store i64 %t16, i64* %c.s17
%t18 = load i64, i64* %c.s17
%t19 = icmp slt i64 %t18, 97
%t20 = zext i1 %t19 to i64
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = icmp ne i64 %t22, 1
%res24 = alloca i64
br i1 %t23, label %then24, label %else24
then24:
%t25 = load i64, i64* %acc.a
store i64 %t25, i64* %res24
br label %end24
else24:
%t26 = load i64, i64* %c.s17
%t27 = icmp slt i64 115, %t26
%t28 = zext i1 %t27 to i64
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
%res32 = alloca i64
br i1 %t31, label %then32, label %else32
then32:
%t33 = load i64, i64* %acc.a
store i64 %t33, i64* %res32
br label %end32
else32:
%t34 = load i64, i64* %bp.a
%t35 = load i64, i64* %i.a
%t36 = add i64 %t35, 3
%t37 = add i64 %t36, -1
%t38 = load i64, i64* %n.a
%t39 = load i64, i64* %acc.a
%t40 = ashr i64 %t39, 1
%t41 = ashr i64 21, 1
%t42 = mul i64 %t40, %t41
%t43 = shl i64 %t42, 1
%t44 = or i64 %t43, 1
%t45 = load i64, i64* %c.s17
%t46 = sub i64 %t45, 97
%t47 = add i64 %t46, 1
%t48 = add i64 %t44, %t47
%t49 = add i64 %t48, -1
%t50 = call i64 @ax_digits(i64 %t34, i64 %t37, i64 %t38, i64 %t49)
store i64 %t50, i64* %res32
br label %end32
end32:
%t51 = load i64, i64* %res32
store i64 %t51, i64* %res24
br label %end24
end24:
%t52 = load i64, i64* %res24
store i64 %t52, i64* %res7
br label %end7
else7:
%t53 = load i64, i64* %acc.a
store i64 %t53, i64* %res7
br label %end7
end7:
%t54 = load i64, i64* %res7
ret i64 %t54
}
define i64 @ax_display(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = call i64 @ax_render(i64 %t0)
%t2 = call i64 @ax_spack(i64 21, i64 3)
%t3 = call i64 @ax_concat(i64 %t1, i64 %t2)
ret i64 %t3
}
define i64 @ax_dkey_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 57093519567147721, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 18270476989776115, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 65484991664016069, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 61995697923834085, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 59361434057497823, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 18281351501369053, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 18259436072518353, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 56526171567215305, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 25036879735348427, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 64399387586117697, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 64953446479872233, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 54299153278197441, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 57111841428137025, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 61575796160516673, i64 15)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%t29 = call i64 @ax_spack(i64 46311989454096587, i64 15)
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%t31 = call i64 @ax_spack(i64 5720090769252443, i64 15)
%t32 = call i64 @ax_concat(i64 %t30, i64 %t31)
%m.s33 = alloca i64
store i64 %t32, i64* %m.s33
%t34 = load i64, i64* %m.s33
%t35 = call i64 @ax_print(i64 %t34)
%p.s36 = alloca i64
store i64 %t35, i64* %p.s36
%t37 = ashr i64 3, 1
%t38 = trunc i64 %t37 to i32
call void @exit(i32 %t38)
unreachable
sxd39:
ret i64 1
}
define i64 @ax_dlopen(i64 %p0) {
entry:
%path.a = alloca i64
store i64 %p0, i64* %path.a
%t0 = load i64, i64* %path.a
%t1 = call i64 @ax_cstr(i64 %t0)
%cs.s2 = alloca i64
store i64 %t1, i64* %cs.s2
%t3 = load i64, i64* %cs.s2
%t4 = call i64 @ax_gc_loader_enter()
%t5 = inttoptr i64 %t3 to i8*
%t6 = call i8* @dlopen(i8* %t5, i32 2)
%t7 = call i64 @ax_gc_loader_exit()
%t8 = ptrtoint i8* %t6 to i64
%h.s9 = alloca i64
store i64 %t8, i64* %h.s9
%t10 = load i64, i64* %cs.s2
%t11 = inttoptr i64 %t10 to i8*
call void @free(i8* %t11)
%$stmt$11607.s12 = alloca i64
store i64 1, i64* %$stmt$11607.s12
%t13 = load i64, i64* %h.s9
ret i64 %t13
}
define i64 @ax_dlsym(i64 %p0, i64 %p1) {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%name.a = alloca i64
store i64 %p1, i64* %name.a
%t0 = load i64, i64* %name.a
%t1 = call i64 @ax_cstr(i64 %t0)
%cs.s2 = alloca i64
store i64 %t1, i64* %cs.s2
%t3 = load i64, i64* %h.a
%t4 = load i64, i64* %cs.s2
%t5 = call i64 @ax_gc_loader_enter()
%t6 = inttoptr i64 %t3 to i8*
%t7 = inttoptr i64 %t4 to i8*
%t8 = call i8* @dlsym(i8* %t6, i8* %t7)
%t9 = call i64 @ax_gc_loader_exit()
%t10 = ptrtoint i8* %t8 to i64
%a.s11 = alloca i64
store i64 %t10, i64* %a.s11
%t12 = load i64, i64* %cs.s2
%t13 = inttoptr i64 %t12 to i8*
call void @free(i8* %t13)
%$stmt$11644.s14 = alloca i64
store i64 1, i64* %$stmt$11644.s14
%t15 = load i64, i64* %a.s11
ret i64 %t15
}
define i64 @ax_ent_m(i64 %p0, i64 %p1) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %reg.a
%t1 = load i64, i64* %i.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 49, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = add i64 %t6, 33
%t8 = add i64 %t7, -1
%t9 = ashr i64 %t8, 1
%t10 = inttoptr i64 %t0 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
ret i64 %t13
}
define i64 @ax_ent_n(i64 %p0, i64 %p1) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %reg.a
%t1 = load i64, i64* %i.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 49, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = add i64 %t6, 17
%t8 = add i64 %t7, -1
%t9 = ashr i64 %t8, 1
%t10 = inttoptr i64 %t0 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
ret i64 %t13
}
define i64 @ax_ent_p(i64 %p0, i64 %p1) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %reg.a
%t1 = load i64, i64* %i.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 49, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = ashr i64 %t6, 1
%t8 = inttoptr i64 %t0 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
ret i64 %t11
}
define i64 @ax_ent_setm(i64 %p0, i64 %p1, i64 %p2) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%m.a = alloca i64
store i64 %p2, i64* %m.a
%t0 = load i64, i64* %reg.a
%t1 = load i64, i64* %i.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 49, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = add i64 %t6, 33
%t8 = add i64 %t7, -1
%t9 = load i64, i64* %m.a
%t10 = ashr i64 %t8, 1
%t11 = inttoptr i64 %t0 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
store i64 %t9, i64* %t13
ret i64 %t0
}
define i64 @ax_ent_setn(i64 %p0, i64 %p1, i64 %p2) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%t0 = load i64, i64* %reg.a
%t1 = load i64, i64* %i.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 49, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = add i64 %t6, 17
%t8 = add i64 %t7, -1
%t9 = load i64, i64* %n.a
%t10 = ashr i64 %t8, 1
%t11 = inttoptr i64 %t0 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
store i64 %t9, i64* %t13
ret i64 %t0
}
define i64 @ax_ent_setp(i64 %p0, i64 %p1, i64 %p2) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%p.a = alloca i64
store i64 %p2, i64* %p.a
%t0 = load i64, i64* %reg.a
%t1 = load i64, i64* %i.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 49, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = load i64, i64* %p.a
%t8 = ashr i64 %t6, 1
%t9 = inttoptr i64 %t0 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = bitcast i8* %t10 to i64*
store i64 %t7, i64* %t11
ret i64 %t0
}
define i64 @ax_eq(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = call i64 @ax_eqd(i64 %t0, i64 %t1, i64 1)
ret i64 %t2
}
define i64 @ax_eq_ctor(i64 %p0, i64 %p1, i64 %p2) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%d.a = alloca i64
store i64 %p2, i64* %d.a
%t0 = load i64, i64* %a.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = call i64 @ax_eq_ovr(i64 %t5)
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
%t9 = call i64 @ax_eq_over_die()
store i64 %t9, i64* %res8
br label %end8
else8:
%t10 = load i64, i64* %b.a
%t11 = ashr i64 17, 1
%t12 = inttoptr i64 %t10 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = call i64 @ax_eq_ovr(i64 %t15)
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = call i64 @ax_eq_over_die()
store i64 %t19, i64* %res18
br label %end18
else18:
%t20 = load i64, i64* %a.a
%t21 = ashr i64 17, 1
%t22 = inttoptr i64 %t20 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
%t25 = load i64, i64* %t24
%t26 = call i64 @ax_spack(i64 3437937737, i64 9)
%t27 = call i64 @ax_str_eq(i64 %t25, i64 %t26)
%t28 = icmp ne i64 %t27, 1
%res29 = alloca i64
br i1 %t28, label %then29, label %else29
then29:
%t30 = call i64 @ax_eq_undef_die()
store i64 %t30, i64* %res29
br label %end29
else29:
%t31 = load i64, i64* %b.a
%t32 = ashr i64 17, 1
%t33 = inttoptr i64 %t31 to i8*
%t34 = getelementptr i8, i8* %t33, i64 %t32
%t35 = bitcast i8* %t34 to i64*
%t36 = load i64, i64* %t35
%t37 = call i64 @ax_spack(i64 3437937737, i64 9)
%t38 = call i64 @ax_str_eq(i64 %t36, i64 %t37)
%t39 = icmp ne i64 %t38, 1
%res40 = alloca i64
br i1 %t39, label %then40, label %else40
then40:
%t41 = call i64 @ax_eq_undef_die()
store i64 %t41, i64* %res40
br label %end40
else40:
%t42 = load i64, i64* %a.a
%t43 = ashr i64 33, 1
%t44 = inttoptr i64 %t42 to i8*
%t45 = getelementptr i8, i8* %t44, i64 %t43
%t46 = bitcast i8* %t45 to i64*
%t47 = load i64, i64* %t46
%t48 = shl i64 %t47, 1
%t49 = or i64 %t48, 1
%ar.s50 = alloca i64
store i64 %t49, i64* %ar.s50
%t51 = load i64, i64* %ar.s50
%t52 = load i64, i64* %b.a
%t53 = ashr i64 33, 1
%t54 = inttoptr i64 %t52 to i8*
%t55 = getelementptr i8, i8* %t54, i64 %t53
%t56 = bitcast i8* %t55 to i64*
%t57 = load i64, i64* %t56
%t58 = shl i64 %t57, 1
%t59 = or i64 %t58, 1
%t60 = sub i64 %t51, %t59
%t61 = add i64 %t60, 1
%t62 = icmp ne i64 %t61, 1
%res63 = alloca i64
br i1 %t62, label %then63, label %else63
then63:
store i64 1, i64* %res63
br label %end63
else63:
%t64 = load i64, i64* %a.a
%t65 = ashr i64 17, 1
%t66 = inttoptr i64 %t64 to i8*
%t67 = getelementptr i8, i8* %t66, i64 %t65
%t68 = bitcast i8* %t67 to i64*
%t69 = load i64, i64* %t68
%t70 = load i64, i64* %b.a
%t71 = ashr i64 17, 1
%t72 = inttoptr i64 %t70 to i8*
%t73 = getelementptr i8, i8* %t72, i64 %t71
%t74 = bitcast i8* %t73 to i64*
%t75 = load i64, i64* %t74
%t76 = call i64 @ax_str_eq(i64 %t69, i64 %t75)
%t77 = icmp ne i64 %t76, 1
%res78 = alloca i64
br i1 %t77, label %then78, label %else78
then78:
%t79 = load i64, i64* %a.a
%t80 = load i64, i64* %b.a
%t81 = load i64, i64* %ar.s50
%t82 = load i64, i64* %d.a
%t83 = call i64 @ax_eqc_go(i64 %t79, i64 %t80, i64 1, i64 %t81, i64 %t82)
store i64 %t83, i64* %res78
br label %end78
else78:
store i64 1, i64* %res78
br label %end78
end78:
%t84 = load i64, i64* %res78
store i64 %t84, i64* %res63
br label %end63
end63:
%t85 = load i64, i64* %res63
store i64 %t85, i64* %res40
br label %end40
end40:
%t86 = load i64, i64* %res40
store i64 %t86, i64* %res29
br label %end29
end29:
%t87 = load i64, i64* %res29
store i64 %t87, i64* %res18
br label %end18
end18:
%t88 = load i64, i64* %res18
store i64 %t88, i64* %res8
br label %end8
end8:
%t89 = load i64, i64* %res8
ret i64 %t89
}
define i64 @ax_eq_cycle_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 18233007391830727, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 58802718839465183, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 54824754198010079, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 57080906727479513, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 57116161999651041, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 34474913299223105, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 25513654112764097, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 22344071012961, i64 13)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%m.s17 = alloca i64
store i64 %t16, i64* %m.s17
%t18 = load i64, i64* %m.s17
%t19 = call i64 @ax_print(i64 %t18)
%p.s20 = alloca i64
store i64 %t19, i64* %p.s20
%t21 = ashr i64 3, 1
%t22 = trunc i64 %t21 to i32
call void @exit(i32 %t22)
unreachable
sxd23:
ret i64 1
}
define i64 @ax_eq_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 18788861651614401, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 54677462847635579, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 66110201876366913, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 66103476249217245, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 65555987843530955, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 64843538979670623, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 56399349204837609, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 64970418354177747, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 57111841428137025, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 59330595731292361, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 18237397108051677, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 65534023021814475, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 58215733888827635, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 59363624030191837, i64 15)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%t29 = call i64 @ax_spack(i64 46311989454101727, i64 15)
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%t31 = call i64 @ax_spack(i64 49047506069381211, i64 15)
%t32 = call i64 @ax_concat(i64 %t30, i64 %t31)
%t33 = call i64 @ax_spack(i64 57114014504744545, i64 15)
%t34 = call i64 @ax_concat(i64 %t32, i64 %t33)
%t35 = call i64 @ax_spack(i64 23334793079053041, i64 15)
%t36 = call i64 @ax_concat(i64 %t34, i64 %t35)
%t37 = call i64 @ax_spack(i64 21, i64 3)
%t38 = call i64 @ax_concat(i64 %t36, i64 %t37)
%m.s39 = alloca i64
store i64 %t38, i64* %m.s39
%t40 = load i64, i64* %m.s39
%t41 = call i64 @ax_print(i64 %t40)
%p.s42 = alloca i64
store i64 %t41, i64* %p.s42
%t43 = ashr i64 3, 1
%t44 = trunc i64 %t43 to i32
call void @exit(i32 %t44)
unreachable
sxd45:
ret i64 1
}
define i64 @ax_eq_list(i64 %p0, i64 %p1, i64 %p2) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%d.a = alloca i64
store i64 %p2, i64* %d.a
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
%t9 = load i64, i64* %la.s8
%t10 = load i64, i64* %b.a
%t11 = ashr i64 17, 1
%t12 = inttoptr i64 %t10 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%t18 = sub i64 %t9, %t17
%t19 = add i64 %t18, 1
%t20 = icmp ne i64 %t19, 1
%res21 = alloca i64
br i1 %t20, label %then21, label %else21
then21:
store i64 1, i64* %res21
br label %end21
else21:
%t22 = load i64, i64* %a.a
%t23 = load i64, i64* %b.a
%t24 = load i64, i64* %la.s8
%t25 = load i64, i64* %d.a
%t26 = call i64 @ax_eql_go(i64 %t22, i64 %t23, i64 1, i64 %t24, i64 %t25)
store i64 %t26, i64* %res21
br label %end21
end21:
%t27 = load i64, i64* %res21
ret i64 %t27
}
define i64 @ax_eq_map(i64 %p0, i64 %p1, i64 %p2) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%d.a = alloca i64
store i64 %p2, i64* %d.a
%t0 = load i64, i64* %a.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%na.s8 = alloca i64
store i64 %t7, i64* %na.s8
%t9 = load i64, i64* %na.s8
%t10 = load i64, i64* %b.a
%t11 = ashr i64 17, 1
%t12 = inttoptr i64 %t10 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%t18 = sub i64 %t9, %t17
%t19 = add i64 %t18, 1
%t20 = icmp ne i64 %t19, 1
%res21 = alloca i64
br i1 %t20, label %then21, label %else21
then21:
store i64 1, i64* %res21
br label %end21
else21:
%t22 = load i64, i64* %a.a
%t23 = load i64, i64* %b.a
%t24 = load i64, i64* %na.s8
%t25 = load i64, i64* %d.a
%t26 = call i64 @ax_eqm_go(i64 %t22, i64 %t23, i64 1, i64 %t24, i64 %t25)
store i64 %t26, i64* %res21
br label %end21
end21:
%t27 = load i64, i64* %res21
ret i64 %t27
}
define i64 @ax_eq_over_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 18788861651614401, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 62739030730653819, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 62191161893244651, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 65373397652921921, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 54835841419895027, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 64427854898544873, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 63835724835375315, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 18281480293237483, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 54853376126894171, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 65373563300924133, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 36679986149253363, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 27701518473536649, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 5203, i64 5)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%m.s27 = alloca i64
store i64 %t26, i64* %m.s27
%t28 = load i64, i64* %m.s27
%t29 = call i64 @ax_print(i64 %t28)
%p.s30 = alloca i64
store i64 %t29, i64* %p.s30
%t31 = ashr i64 3, 1
%t32 = trunc i64 %t31 to i32
call void @exit(i32 %t32)
unreachable
sxd33:
ret i64 1
}
define i64 @ax_eq_undef_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 18788861651614401, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 54677462847635579, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 59365685916781633, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 57492246974487775, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 18257179367367903, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 18237430941139665, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 59180985376883437, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 56366364257698023, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 18235172123233483, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 27690490141377105, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 340943467, i64 9)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%m.s23 = alloca i64
store i64 %t22, i64* %m.s23
%t24 = load i64, i64* %m.s23
%t25 = call i64 @ax_print(i64 %t24)
%p.s26 = alloca i64
store i64 %t25, i64* %p.s26
%t27 = ashr i64 3, 1
%t28 = trunc i64 %t27 to i32
call void @exit(i32 %t28)
unreachable
sxd29:
ret i64 1
}
define i64 @ax_eqc_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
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
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 17, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = add i64 49, %t14
%t16 = add i64 %t15, -1
%t17 = ashr i64 %t16, 1
%t18 = inttoptr i64 %t8 to i8*
%t19 = getelementptr i8, i8* %t18, i64 %t17
%t20 = bitcast i8* %t19 to i64*
%t21 = load i64, i64* %t20
%t22 = load i64, i64* %b.a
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
%t36 = load i64, i64* %d.a
%t37 = add i64 %t36, 3
%t38 = add i64 %t37, -1
%t39 = call i64 @ax_eqd(i64 %t21, i64 %t35, i64 %t38)
%t40 = icmp ne i64 %t39, 1
%res41 = alloca i64
br i1 %t40, label %then41, label %else41
then41:
%t42 = load i64, i64* %a.a
%t43 = load i64, i64* %b.a
%t44 = load i64, i64* %i.a
%t45 = add i64 %t44, 3
%t46 = add i64 %t45, -1
%t47 = load i64, i64* %n.a
%t48 = load i64, i64* %d.a
%t49 = call i64 @ax_eqc_go(i64 %t42, i64 %t43, i64 %t46, i64 %t47, i64 %t48)
store i64 %t49, i64* %res41
br label %end41
else41:
store i64 1, i64* %res41
br label %end41
end41:
%t50 = load i64, i64* %res41
store i64 %t50, i64* %res7
br label %end7
else7:
store i64 3, i64* %res7
br label %end7
end7:
%t51 = load i64, i64* %res7
ret i64 %t51
}
define i64 @ax_eqd(i64 %p0, i64 %p1, i64 %p2) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%d.a = alloca i64
store i64 %p2, i64* %d.a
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
%t27 = ashr i64 1, 1
%t28 = inttoptr i64 %t26 to i8*
%t29 = getelementptr i8, i8* %t28, i64 %t27
%t30 = bitcast i8* %t29 to i64*
%t31 = load i64, i64* %t30
%t32 = shl i64 %t31, 1
%t33 = or i64 %t32, 1
%ta.s34 = alloca i64
store i64 %t33, i64* %ta.s34
%t35 = load i64, i64* %ta.s34
%t36 = load i64, i64* %b.a
%t37 = ashr i64 1, 1
%t38 = inttoptr i64 %t36 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
%t41 = load i64, i64* %t40
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = sub i64 %t35, %t43
%t45 = add i64 %t44, 1
%t46 = icmp ne i64 %t45, 1
%res47 = alloca i64
br i1 %t46, label %then47, label %else47
then47:
store i64 1, i64* %res47
br label %end47
else47:
%t48 = load i64, i64* %ta.s34
%t49 = sub i64 %t48, 13
%t50 = add i64 %t49, 1
%t51 = icmp ne i64 %t50, 1
%res52 = alloca i64
br i1 %t51, label %then52, label %else52
then52:
%t53 = load i64, i64* %a.a
%t54 = load i64, i64* %b.a
%t55 = sub i64 %t53, %t54
%t56 = add i64 %t55, 1
%t57 = icmp ne i64 %t56, 1
%res58 = alloca i64
br i1 %t57, label %then58, label %else58
then58:
%t59 = load i64, i64* %d.a
%t60 = icmp sgt i64 %t59, 20001
%t61 = zext i1 %t60 to i64
%t62 = shl i64 %t61, 1
%t63 = or i64 %t62, 1
%t64 = icmp ne i64 %t63, 1
%res65 = alloca i64
br i1 %t64, label %then65, label %else65
then65:
%t66 = call i64 @ax_eq_cycle_die()
store i64 %t66, i64* %res65
br label %end65
else65:
%t67 = load i64, i64* %ta.s34
%t68 = sub i64 %t67, 3
%t69 = add i64 %t68, 1
%t70 = icmp ne i64 %t69, 1
%res71 = alloca i64
br i1 %t70, label %then71, label %else71
then71:
%t72 = load i64, i64* %ta.s34
%t73 = sub i64 %t72, 5
%t74 = add i64 %t73, 1
%t75 = icmp ne i64 %t74, 1
%res76 = alloca i64
br i1 %t75, label %then76, label %else76
then76:
%t77 = load i64, i64* %ta.s34
%t78 = sub i64 %t77, 7
%t79 = add i64 %t78, 1
%t80 = icmp ne i64 %t79, 1
%res81 = alloca i64
br i1 %t80, label %then81, label %else81
then81:
%t82 = load i64, i64* %ta.s34
%t83 = sub i64 %t82, 9
%t84 = add i64 %t83, 1
%t85 = icmp ne i64 %t84, 1
%res86 = alloca i64
br i1 %t85, label %then86, label %else86
then86:
%t87 = call i64 @ax_eq_undef_die()
store i64 %t87, i64* %res86
br label %end86
else86:
%t88 = load i64, i64* %a.a
%t89 = load i64, i64* %b.a
%t90 = load i64, i64* %d.a
%t91 = call i64 @ax_eq_ctor(i64 %t88, i64 %t89, i64 %t90)
store i64 %t91, i64* %res86
br label %end86
end86:
%t92 = load i64, i64* %res86
store i64 %t92, i64* %res81
br label %end81
else81:
%t93 = load i64, i64* %a.a
%t94 = load i64, i64* %b.a
%t95 = load i64, i64* %d.a
%t96 = call i64 @ax_eq_map(i64 %t93, i64 %t94, i64 %t95)
store i64 %t96, i64* %res81
br label %end81
end81:
%t97 = load i64, i64* %res81
store i64 %t97, i64* %res76
br label %end76
else76:
%t98 = load i64, i64* %a.a
%t99 = load i64, i64* %b.a
%t100 = load i64, i64* %d.a
%t101 = call i64 @ax_eq_list(i64 %t98, i64 %t99, i64 %t100)
store i64 %t101, i64* %res76
br label %end76
end76:
%t102 = load i64, i64* %res76
store i64 %t102, i64* %res71
br label %end71
else71:
%t103 = load i64, i64* %a.a
%t104 = load i64, i64* %b.a
%t105 = call i64 @ax_str_eq(i64 %t103, i64 %t104)
store i64 %t105, i64* %res71
br label %end71
end71:
%t106 = load i64, i64* %res71
store i64 %t106, i64* %res65
br label %end65
end65:
%t107 = load i64, i64* %res65
store i64 %t107, i64* %res58
br label %end58
else58:
store i64 3, i64* %res58
br label %end58
end58:
%t108 = load i64, i64* %res58
store i64 %t108, i64* %res52
br label %end52
else52:
%t109 = load i64, i64* %a.a
%t110 = load i64, i64* %b.a
%t111 = call i64 @ax_feq(i64 %t109, i64 %t110)
store i64 %t111, i64* %res52
br label %end52
end52:
%t112 = load i64, i64* %res52
store i64 %t112, i64* %res47
br label %end47
end47:
%t113 = load i64, i64* %res47
store i64 %t113, i64* %res25
br label %end25
end25:
%t114 = load i64, i64* %res25
store i64 %t114, i64* %res5
br label %end5
end5:
%t115 = load i64, i64* %res5
ret i64 %t115
}
define i64 @ax_eql_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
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
%t8 = load i64, i64* %a.a
%t9 = ashr i64 49, 1
%t10 = inttoptr i64 %t8 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
%t14 = load i64, i64* %i.a
%t15 = ashr i64 %t14, 1
%t16 = ashr i64 17, 1
%t17 = mul i64 %t15, %t16
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = ashr i64 %t19, 1
%t21 = inttoptr i64 %t13 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
%t24 = load i64, i64* %t23
%t25 = load i64, i64* %b.a
%t26 = ashr i64 49, 1
%t27 = inttoptr i64 %t25 to i8*
%t28 = getelementptr i8, i8* %t27, i64 %t26
%t29 = bitcast i8* %t28 to i64*
%t30 = load i64, i64* %t29
%t31 = load i64, i64* %i.a
%t32 = ashr i64 %t31, 1
%t33 = ashr i64 17, 1
%t34 = mul i64 %t32, %t33
%t35 = shl i64 %t34, 1
%t36 = or i64 %t35, 1
%t37 = ashr i64 %t36, 1
%t38 = inttoptr i64 %t30 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
%t41 = load i64, i64* %t40
%t42 = load i64, i64* %d.a
%t43 = add i64 %t42, 3
%t44 = add i64 %t43, -1
%t45 = call i64 @ax_eqd(i64 %t24, i64 %t41, i64 %t44)
%t46 = icmp ne i64 %t45, 1
%res47 = alloca i64
br i1 %t46, label %then47, label %else47
then47:
%t48 = load i64, i64* %a.a
%t49 = load i64, i64* %b.a
%t50 = load i64, i64* %i.a
%t51 = add i64 %t50, 3
%t52 = add i64 %t51, -1
%t53 = load i64, i64* %n.a
%t54 = load i64, i64* %d.a
%t55 = call i64 @ax_eql_go(i64 %t48, i64 %t49, i64 %t52, i64 %t53, i64 %t54)
store i64 %t55, i64* %res47
br label %end47
else47:
store i64 1, i64* %res47
br label %end47
end47:
%t56 = load i64, i64* %res47
store i64 %t56, i64* %res7
br label %end7
else7:
store i64 3, i64* %res7
br label %end7
end7:
%t57 = load i64, i64* %res7
ret i64 %t57
}
define i64 @ax_eqm_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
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
%t8 = load i64, i64* %a.a
%t9 = ashr i64 49, 1
%t10 = inttoptr i64 %t8 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
%t14 = load i64, i64* %i.a
%t15 = ashr i64 %t14, 1
%t16 = ashr i64 17, 1
%t17 = mul i64 %t15, %t16
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = ashr i64 %t19, 1
%t21 = inttoptr i64 %t13 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
%t24 = load i64, i64* %t23
%k.s25 = alloca i64
store i64 %t24, i64* %k.s25
%t26 = load i64, i64* %b.a
%t27 = load i64, i64* %k.s25
%t28 = call i64 @ax_map_find(i64 %t26, i64 %t27)
%j.s29 = alloca i64
store i64 %t28, i64* %j.s29
%t30 = load i64, i64* %j.s29
%t31 = icmp slt i64 %t30, 1
%t32 = zext i1 %t31 to i64
%t33 = shl i64 %t32, 1
%t34 = or i64 %t33, 1
%t35 = icmp ne i64 %t34, 1
%res36 = alloca i64
br i1 %t35, label %then36, label %else36
then36:
store i64 1, i64* %res36
br label %end36
else36:
%t37 = load i64, i64* %a.a
%t38 = ashr i64 65, 1
%t39 = inttoptr i64 %t37 to i8*
%t40 = getelementptr i8, i8* %t39, i64 %t38
%t41 = bitcast i8* %t40 to i64*
%t42 = load i64, i64* %t41
%t43 = load i64, i64* %i.a
%t44 = ashr i64 %t43, 1
%t45 = ashr i64 17, 1
%t46 = mul i64 %t44, %t45
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
%t49 = ashr i64 %t48, 1
%t50 = inttoptr i64 %t42 to i8*
%t51 = getelementptr i8, i8* %t50, i64 %t49
%t52 = bitcast i8* %t51 to i64*
%t53 = load i64, i64* %t52
%t54 = load i64, i64* %b.a
%t55 = ashr i64 65, 1
%t56 = inttoptr i64 %t54 to i8*
%t57 = getelementptr i8, i8* %t56, i64 %t55
%t58 = bitcast i8* %t57 to i64*
%t59 = load i64, i64* %t58
%t60 = load i64, i64* %j.s29
%t61 = ashr i64 %t60, 1
%t62 = ashr i64 17, 1
%t63 = mul i64 %t61, %t62
%t64 = shl i64 %t63, 1
%t65 = or i64 %t64, 1
%t66 = ashr i64 %t65, 1
%t67 = inttoptr i64 %t59 to i8*
%t68 = getelementptr i8, i8* %t67, i64 %t66
%t69 = bitcast i8* %t68 to i64*
%t70 = load i64, i64* %t69
%t71 = load i64, i64* %d.a
%t72 = add i64 %t71, 3
%t73 = add i64 %t72, -1
%t74 = call i64 @ax_eqd(i64 %t53, i64 %t70, i64 %t73)
%t75 = icmp ne i64 %t74, 1
%res76 = alloca i64
br i1 %t75, label %then76, label %else76
then76:
%t77 = load i64, i64* %a.a
%t78 = load i64, i64* %b.a
%t79 = load i64, i64* %i.a
%t80 = add i64 %t79, 3
%t81 = add i64 %t80, -1
%t82 = load i64, i64* %n.a
%t83 = load i64, i64* %d.a
%t84 = call i64 @ax_eqm_go(i64 %t77, i64 %t78, i64 %t81, i64 %t82, i64 %t83)
store i64 %t84, i64* %res76
br label %end76
else76:
store i64 1, i64* %res76
br label %end76
end76:
%t85 = load i64, i64* %res76
store i64 %t85, i64* %res36
br label %end36
end36:
%t86 = load i64, i64* %res36
store i64 %t86, i64* %res7
br label %end7
else7:
store i64 3, i64* %res7
br label %end7
end7:
%t87 = load i64, i64* %res7
ret i64 %t87
}
define i64 @ax_field(i64 %p0, i64 %p1) {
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
define i64 @ax_field_chk(i64 %p0, i64 %p1) {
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
define i64 @ax_field_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 65406411320513229, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 62155670599295211, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 65560434890033865, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 62138780471844417, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 62734011826490063, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 54848995061191399, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 64962199730405593, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 18270476319080679, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 61012914924605673, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 64389878687648491, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 57643976939989203, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 54848316789941995, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 38423878028544731, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 23191356170066597, i64 15)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%t29 = call i64 @ax_spack(i64 21, i64 3)
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%m.s31 = alloca i64
store i64 %t30, i64* %m.s31
%t32 = load i64, i64* %m.s31
%t33 = call i64 @ax_print(i64 %t32)
%p.s34 = alloca i64
store i64 %t33, i64* %p.s34
%t35 = ashr i64 3, 1
%t36 = trunc i64 %t35 to i32
call void @exit(i32 %t36)
unreachable
sxd37:
ret i64 1
}
define i64 @ax_fix2(i64 %p0, i64 %p1) {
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
store i64 %t9, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t10 = load i64, i64* %res5
ret i64 %t10
}
define i64 @ax_fmod(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %a.a
%t2 = load i64, i64* %b.a
%t3 = call i64 @ax_fdiv(i64 %t1, i64 %t2)
%t4 = call i64 @ax_ftoi(i64 %t3)
%t5 = call i64 @ax_itof(i64 %t4)
%t6 = load i64, i64* %b.a
%t7 = call i64 @ax_fmul(i64 %t5, i64 %t6)
%t8 = call i64 @ax_fsub(i64 %t0, i64 %t7)
ret i64 %t8
}
define i64 @ax_fs_e(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%e.a = alloca i64
store i64 %p1, i64* %e.a
%p16.a = alloca i64
store i64 %p2, i64* %p16.a
%p17.a = alloca i64
store i64 %p3, i64* %p17.a
%p33.a = alloca i64
store i64 %p4, i64* %p33.a
%t0 = load i64, i64* %p33.a
%t1 = load i64, i64* %s.a
%t2 = call i64 @ax_fle(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %s.a
%t6 = load i64, i64* %p16.a
%t7 = call i64 @ax_fdiv(i64 %t5, i64 %t6)
%t8 = load i64, i64* %e.a
%t9 = add i64 %t8, 33
%t10 = add i64 %t9, -1
%t11 = load i64, i64* %p16.a
%t12 = load i64, i64* %p17.a
%t13 = load i64, i64* %p33.a
%t14 = call i64 @ax_fs_e(i64 %t7, i64 %t10, i64 %t11, i64 %t12, i64 %t13)
store i64 %t14, i64* %res4
br label %end4
else4:
%t15 = load i64, i64* %p17.a
%t16 = load i64, i64* %s.a
%t17 = call i64 @ax_fle(i64 %t15, i64 %t16)
%t18 = icmp ne i64 %t17, 1
%res19 = alloca i64
br i1 %t18, label %then19, label %else19
then19:
%t20 = load i64, i64* %s.a
%t21 = call i64 @ax_itof(i64 21)
%t22 = call i64 @ax_fdiv(i64 %t20, i64 %t21)
%t23 = load i64, i64* %e.a
%t24 = add i64 %t23, 3
%t25 = add i64 %t24, -1
%t26 = load i64, i64* %p16.a
%t27 = load i64, i64* %p17.a
%t28 = load i64, i64* %p33.a
%t29 = call i64 @ax_fs_e(i64 %t22, i64 %t25, i64 %t26, i64 %t27, i64 %t28)
store i64 %t29, i64* %res19
br label %end19
else19:
%t30 = load i64, i64* %s.a
%t31 = call i64 @ax_itof(i64 3)
%t32 = call i64 @ax_flt(i64 %t30, i64 %t31)
%t33 = icmp ne i64 %t32, 1
%res34 = alloca i64
br i1 %t33, label %then34, label %else34
then34:
%t35 = load i64, i64* %s.a
%t36 = load i64, i64* %p16.a
%t37 = call i64 @ax_fmul(i64 %t35, i64 %t36)
%t38 = load i64, i64* %e.a
%t39 = sub i64 %t38, 33
%t40 = add i64 %t39, 1
%t41 = load i64, i64* %p16.a
%t42 = load i64, i64* %p17.a
%t43 = load i64, i64* %p33.a
%t44 = call i64 @ax_fs_e(i64 %t37, i64 %t40, i64 %t41, i64 %t42, i64 %t43)
store i64 %t44, i64* %res34
br label %end34
else34:
%t45 = load i64, i64* %s.a
%t46 = load i64, i64* %p16.a
%t47 = call i64 @ax_flt(i64 %t45, i64 %t46)
%t48 = icmp ne i64 %t47, 1
%res49 = alloca i64
br i1 %t48, label %then49, label %else49
then49:
%t50 = load i64, i64* %s.a
%t51 = call i64 @ax_itof(i64 21)
%t52 = call i64 @ax_fmul(i64 %t50, i64 %t51)
%t53 = load i64, i64* %e.a
%t54 = sub i64 %t53, 3
%t55 = add i64 %t54, 1
%t56 = load i64, i64* %p16.a
%t57 = load i64, i64* %p17.a
%t58 = load i64, i64* %p33.a
%t59 = call i64 @ax_fs_e(i64 %t52, i64 %t55, i64 %t56, i64 %t57, i64 %t58)
store i64 %t59, i64* %res49
br label %end49
else49:
%t60 = load i64, i64* %e.a
store i64 %t60, i64* %res49
br label %end49
end49:
%t61 = load i64, i64* %res49
store i64 %t61, i64* %res34
br label %end34
end34:
%t62 = load i64, i64* %res34
store i64 %t62, i64* %res19
br label %end19
end19:
%t63 = load i64, i64* %res19
store i64 %t63, i64* %res4
br label %end4
end4:
%t64 = load i64, i64* %res4
ret i64 %t64
}
define i64 @ax_fs_fin(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%e.a = alloca i64
store i64 %p1, i64* %e.a
%p16.a = alloca i64
store i64 %p2, i64* %p16.a
%p17.a = alloca i64
store i64 %p3, i64* %p17.a
%t0 = load i64, i64* %p17.a
%t1 = load i64, i64* %s.a
%t2 = call i64 @ax_fle(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %s.a
%t6 = call i64 @ax_itof(i64 21)
%t7 = call i64 @ax_fdiv(i64 %t5, i64 %t6)
%t8 = load i64, i64* %e.a
%t9 = add i64 %t8, 3
%t10 = add i64 %t9, -1
%t11 = load i64, i64* %p16.a
%t12 = load i64, i64* %p17.a
%t13 = call i64 @ax_fs_fin(i64 %t7, i64 %t10, i64 %t11, i64 %t12)
store i64 %t13, i64* %res4
br label %end4
else4:
%t14 = load i64, i64* %s.a
%t15 = load i64, i64* %p16.a
%t16 = call i64 @ax_flt(i64 %t14, i64 %t15)
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %s.a
%t20 = call i64 @ax_itof(i64 21)
%t21 = call i64 @ax_fmul(i64 %t19, i64 %t20)
%t22 = load i64, i64* %e.a
%t23 = sub i64 %t22, 3
%t24 = add i64 %t23, 1
%t25 = load i64, i64* %p16.a
%t26 = load i64, i64* %p17.a
%t27 = call i64 @ax_fs_fin(i64 %t21, i64 %t24, i64 %t25, i64 %t26)
store i64 %t27, i64* %res18
br label %end18
else18:
%t28 = load i64, i64* %s.a
%t29 = call i64 @ax_itof(i64 3)
%t30 = call i64 @ax_itof(i64 5)
%t31 = call i64 @ax_fdiv(i64 %t29, i64 %t30)
%t32 = call i64 @ax_fadd(i64 %t28, i64 %t31)
%t33 = call i64 @ax_ftoi(i64 %t32)
%t34 = load i64, i64* %e.a
%t35 = call i64 @ax_fs_round(i64 %t33, i64 %t34)
store i64 %t35, i64* %res18
br label %end18
end18:
%t36 = load i64, i64* %res18
store i64 %t36, i64* %res4
br label %end4
end4:
%t37 = load i64, i64* %res4
ret i64 %t37
}
define i64 @ax_fs_fmt(i64 %p0, i64 %p1, i64 %p2) {
entry:
%d.a = alloca i64
store i64 %p0, i64* %d.a
%e.a = alloca i64
store i64 %p1, i64* %e.a
%nd.a = alloca i64
store i64 %p2, i64* %nd.a
%t0 = load i64, i64* %e.a
%t1 = icmp slt i64 %t0, 35
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %e.a
%t8 = sub i64 1, 9
%t9 = add i64 %t8, 1
%t10 = icmp slt i64 %t7, %t9
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
%t16 = load i64, i64* %d.a
%t17 = load i64, i64* %e.a
%t18 = load i64, i64* %nd.a
%t19 = call i64 @ax_fs_sci(i64 %t16, i64 %t17, i64 %t18)
store i64 %t19, i64* %res15
br label %end15
else15:
%t20 = load i64, i64* %e.a
%t21 = icmp slt i64 %t20, 1
%t22 = zext i1 %t21 to i64
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = icmp ne i64 %t24, 1
%res26 = alloca i64
br i1 %t25, label %then26, label %else26
then26:
%t27 = ashr i64 513, 1
%t28 = ashr i64 93, 1
%t29 = mul i64 %t27, %t28
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = add i64 97, %t31
%t33 = add i64 %t32, -1
%t34 = call i64 @ax_spack(i64 %t33, i64 5)
%t35 = sub i64 1, 3
%t36 = add i64 %t35, 1
%t37 = load i64, i64* %e.a
%t38 = sub i64 %t36, %t37
%t39 = add i64 %t38, 1
%t40 = call i64 @ax_fs_zeros(i64 %t39)
%t41 = call i64 @ax_concat(i64 %t34, i64 %t40)
%t42 = load i64, i64* %d.a
%t43 = call i64 @ax_concat(i64 %t41, i64 %t42)
store i64 %t43, i64* %res26
br label %end26
else26:
%t44 = load i64, i64* %nd.a
%t45 = load i64, i64* %e.a
%t46 = add i64 %t45, 3
%t47 = add i64 %t46, -1
%t48 = icmp sgt i64 %t44, %t47
%t49 = zext i1 %t48 to i64
%t50 = shl i64 %t49, 1
%t51 = or i64 %t50, 1
%t52 = icmp ne i64 %t51, 1
%res53 = alloca i64
br i1 %t52, label %then53, label %else53
then53:
%t54 = load i64, i64* %d.a
%t55 = load i64, i64* %e.a
%t56 = add i64 %t55, 3
%t57 = add i64 %t56, -1
%t58 = call i64 @ax_substr(i64 %t54, i64 1, i64 %t57)
%t59 = call i64 @ax_spack(i64 93, i64 3)
%t60 = call i64 @ax_concat(i64 %t58, i64 %t59)
%t61 = load i64, i64* %d.a
%t62 = load i64, i64* %e.a
%t63 = add i64 %t62, 3
%t64 = add i64 %t63, -1
%t65 = load i64, i64* %nd.a
%t66 = load i64, i64* %e.a
%t67 = sub i64 %t65, %t66
%t68 = add i64 %t67, 1
%t69 = sub i64 %t68, 3
%t70 = add i64 %t69, 1
%t71 = call i64 @ax_substr(i64 %t61, i64 %t64, i64 %t70)
%t72 = call i64 @ax_concat(i64 %t60, i64 %t71)
store i64 %t72, i64* %res53
br label %end53
else53:
%t73 = load i64, i64* %d.a
%t74 = load i64, i64* %e.a
%t75 = add i64 %t74, 3
%t76 = add i64 %t75, -1
%t77 = load i64, i64* %nd.a
%t78 = sub i64 %t76, %t77
%t79 = add i64 %t78, 1
%t80 = call i64 @ax_fs_zeros(i64 %t79)
%t81 = call i64 @ax_concat(i64 %t73, i64 %t80)
%t82 = ashr i64 513, 1
%t83 = ashr i64 97, 1
%t84 = mul i64 %t82, %t83
%t85 = shl i64 %t84, 1
%t86 = or i64 %t85, 1
%t87 = add i64 93, %t86
%t88 = add i64 %t87, -1
%t89 = call i64 @ax_spack(i64 %t88, i64 5)
%t90 = call i64 @ax_concat(i64 %t81, i64 %t89)
store i64 %t90, i64* %res53
br label %end53
end53:
%t91 = load i64, i64* %res53
store i64 %t91, i64* %res26
br label %end26
end26:
%t92 = load i64, i64* %res26
store i64 %t92, i64* %res15
br label %end15
end15:
%t93 = load i64, i64* %res15
store i64 %t93, i64* %res6
br label %end6
else6:
%t94 = load i64, i64* %d.a
%t95 = load i64, i64* %e.a
%t96 = load i64, i64* %nd.a
%t97 = call i64 @ax_fs_sci(i64 %t94, i64 %t95, i64 %t96)
store i64 %t97, i64* %res6
br label %end6
end6:
%t98 = load i64, i64* %res6
ret i64 %t98
}
define i64 @ax_fs_isneg(i64 %p0, i64 %p1, i64 %p2) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%zero.a = alloca i64
store i64 %p1, i64* %zero.a
%one.a = alloca i64
store i64 %p2, i64* %one.a
%t0 = load i64, i64* %v.a
%t1 = load i64, i64* %zero.a
%t2 = call i64 @ax_flt(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
store i64 3, i64* %res4
br label %end4
else4:
%t5 = load i64, i64* %v.a
%t6 = load i64, i64* %zero.a
%t7 = call i64 @ax_feq(i64 %t5, i64 %t6)
%t8 = icmp ne i64 %t7, 1
%res9 = alloca i64
br i1 %t8, label %then9, label %else9
then9:
%t10 = load i64, i64* %one.a
%t11 = load i64, i64* %v.a
%t12 = call i64 @ax_fdiv(i64 %t10, i64 %t11)
%t13 = load i64, i64* %zero.a
%t14 = call i64 @ax_flt(i64 %t12, i64 %t13)
%t15 = icmp ne i64 %t14, 1
%res16 = alloca i64
br i1 %t15, label %then16, label %else16
then16:
store i64 3, i64* %res16
br label %end16
else16:
store i64 1, i64* %res16
br label %end16
end16:
%t17 = load i64, i64* %res16
store i64 %t17, i64* %res9
br label %end9
else9:
store i64 1, i64* %res9
br label %end9
end9:
%t18 = load i64, i64* %res9
store i64 %t18, i64* %res4
br label %end4
end4:
%t19 = load i64, i64* %res4
ret i64 %t19
}
define i64 @ax_fs_mag(i64 %p0) {
entry:
%mag.a = alloca i64
store i64 %p0, i64* %mag.a
%t0 = call i64 @ax_fs_p10(i64 33)
%p16.s1 = alloca i64
store i64 %t0, i64* %p16.s1
%t2 = call i64 @ax_itof(i64 21)
%t3 = load i64, i64* %p16.s1
%t4 = call i64 @ax_fmul(i64 %t2, i64 %t3)
%p17.s5 = alloca i64
store i64 %t4, i64* %p17.s5
%t6 = load i64, i64* %mag.a
%t7 = load i64, i64* %p16.s1
%t8 = load i64, i64* %p17.s5
%t9 = load i64, i64* %p16.s1
%t10 = load i64, i64* %p17.s5
%t11 = call i64 @ax_fmul(i64 %t9, i64 %t10)
%t12 = call i64 @ax_fs_e(i64 %t6, i64 33, i64 %t7, i64 %t8, i64 %t11)
%e.s13 = alloca i64
store i64 %t12, i64* %e.s13
%t14 = load i64, i64* %mag.a
%t15 = load i64, i64* %e.s13
%t16 = sub i64 33, %t15
%t17 = add i64 %t16, 1
%t18 = call i64 @ax_fs_scale(i64 %t14, i64 %t17)
%t19 = load i64, i64* %e.s13
%t20 = load i64, i64* %p16.s1
%t21 = load i64, i64* %p17.s5
%t22 = call i64 @ax_fs_fin(i64 %t18, i64 %t19, i64 %t20, i64 %t21)
ret i64 %t22
}
define i64 @ax_fs_p10(i64 %p0) {
entry:
%k.a = alloca i64
store i64 %p0, i64* %k.a
%t0 = load i64, i64* %k.a
%t1 = icmp slt i64 %t0, 3
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = call i64 @ax_itof(i64 3)
store i64 %t7, i64* %res6
br label %end6
else6:
%t8 = call i64 @ax_itof(i64 21)
%t9 = load i64, i64* %k.a
%t10 = sub i64 %t9, 3
%t11 = add i64 %t10, 1
%t12 = call i64 @ax_fs_p10(i64 %t11)
%t13 = call i64 @ax_fmul(i64 %t8, i64 %t12)
store i64 %t13, i64* %res6
br label %end6
end6:
%t14 = load i64, i64* %res6
ret i64 %t14
}
define i64 @ax_fs_round(i64 %p0, i64 %p1) {
entry:
%mi.a = alloca i64
store i64 %p0, i64* %mi.a
%e.a = alloca i64
store i64 %p1, i64* %e.a
%t0 = load i64, i64* %mi.a
%t1 = icmp slt i64 %t0, 200000000000000001
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %mi.a
%t8 = load i64, i64* %e.a
%t9 = call i64 @ax_fs_trim(i64 %t7, i64 %t8, i64 35)
store i64 %t9, i64* %res6
br label %end6
else6:
%t10 = load i64, i64* %mi.a
%t11 = ashr i64 %t10, 1
%t12 = ashr i64 21, 1
%t13 = sdiv i64 %t11, %t12
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = load i64, i64* %e.a
%t17 = add i64 %t16, 3
%t18 = add i64 %t17, -1
%t19 = call i64 @ax_fs_trim(i64 %t15, i64 %t18, i64 35)
store i64 %t19, i64* %res6
br label %end6
end6:
%t20 = load i64, i64* %res6
ret i64 %t20
}
define i64 @ax_fs_scale(i64 %p0, i64 %p1) {
entry:
%x.a = alloca i64
store i64 %p0, i64* %x.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %k.a
%t1 = icmp sgt i64 %t0, 45
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %x.a
%t8 = call i64 @ax_fs_p10(i64 45)
%t9 = call i64 @ax_fmul(i64 %t7, i64 %t8)
%t10 = load i64, i64* %k.a
%t11 = sub i64 %t10, 45
%t12 = add i64 %t11, 1
%t13 = call i64 @ax_fs_scale(i64 %t9, i64 %t12)
store i64 %t13, i64* %res6
br label %end6
else6:
%t14 = load i64, i64* %k.a
%t15 = sub i64 1, 45
%t16 = add i64 %t15, 1
%t17 = icmp slt i64 %t14, %t16
%t18 = zext i1 %t17 to i64
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = icmp ne i64 %t20, 1
%res22 = alloca i64
br i1 %t21, label %then22, label %else22
then22:
%t23 = load i64, i64* %x.a
%t24 = call i64 @ax_fs_p10(i64 45)
%t25 = call i64 @ax_fdiv(i64 %t23, i64 %t24)
%t26 = load i64, i64* %k.a
%t27 = add i64 %t26, 45
%t28 = add i64 %t27, -1
%t29 = call i64 @ax_fs_scale(i64 %t25, i64 %t28)
store i64 %t29, i64* %res22
br label %end22
else22:
%t30 = load i64, i64* %k.a
%t31 = icmp slt i64 %t30, 1
%t32 = zext i1 %t31 to i64
%t33 = shl i64 %t32, 1
%t34 = or i64 %t33, 1
%t35 = icmp ne i64 %t34, 1
%res36 = alloca i64
br i1 %t35, label %then36, label %else36
then36:
%t37 = load i64, i64* %x.a
%t38 = load i64, i64* %k.a
%t39 = sub i64 1, %t38
%t40 = add i64 %t39, 1
%t41 = call i64 @ax_fs_p10(i64 %t40)
%t42 = call i64 @ax_fdiv(i64 %t37, i64 %t41)
store i64 %t42, i64* %res36
br label %end36
else36:
%t43 = load i64, i64* %x.a
%t44 = load i64, i64* %k.a
%t45 = call i64 @ax_fs_p10(i64 %t44)
%t46 = call i64 @ax_fmul(i64 %t43, i64 %t45)
store i64 %t46, i64* %res36
br label %end36
end36:
%t47 = load i64, i64* %res36
store i64 %t47, i64* %res22
br label %end22
end22:
%t48 = load i64, i64* %res22
store i64 %t48, i64* %res6
br label %end6
end6:
%t49 = load i64, i64* %res6
ret i64 %t49
}
define i64 @ax_fs_sci(i64 %p0, i64 %p1, i64 %p2) {
entry:
%d.a = alloca i64
store i64 %p0, i64* %d.a
%e.a = alloca i64
store i64 %p1, i64* %e.a
%nd.a = alloca i64
store i64 %p2, i64* %nd.a
%t0 = load i64, i64* %nd.a
%t1 = icmp slt i64 %t0, 5
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %d.a
store i64 %t7, i64* %res6
br label %end6
else6:
%t8 = load i64, i64* %d.a
%t9 = call i64 @ax_substr(i64 %t8, i64 1, i64 3)
%t10 = call i64 @ax_spack(i64 93, i64 3)
%t11 = call i64 @ax_concat(i64 %t9, i64 %t10)
%t12 = load i64, i64* %d.a
%t13 = load i64, i64* %nd.a
%t14 = sub i64 %t13, 3
%t15 = add i64 %t14, 1
%t16 = call i64 @ax_substr(i64 %t12, i64 3, i64 %t15)
%t17 = call i64 @ax_concat(i64 %t11, i64 %t16)
store i64 %t17, i64* %res6
br label %end6
end6:
%t18 = load i64, i64* %res6
%m.s19 = alloca i64
store i64 %t18, i64* %m.s19
%t20 = load i64, i64* %m.s19
%t21 = call i64 @ax_spack(i64 203, i64 3)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = load i64, i64* %e.a
%t24 = call i64 @ax_int_to_str(i64 %t23)
%t25 = call i64 @ax_concat(i64 %t22, i64 %t24)
ret i64 %t25
}
define i64 @ax_fs_trim(i64 %p0, i64 %p1, i64 %p2) {
entry:
%mi.a = alloca i64
store i64 %p0, i64* %mi.a
%e.a = alloca i64
store i64 %p1, i64* %e.a
%nd.a = alloca i64
store i64 %p2, i64* %nd.a
%t0 = load i64, i64* %nd.a
%t1 = icmp sgt i64 %t0, 3
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %mi.a
%t8 = ashr i64 %t7, 1
%t9 = ashr i64 21, 1
%t10 = srem i64 %t8, %t9
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
%t15 = load i64, i64* %mi.a
%t16 = call i64 @ax_int_to_str(i64 %t15)
%t17 = load i64, i64* %e.a
%t18 = load i64, i64* %nd.a
%t19 = call i64 @ax_fs_fmt(i64 %t16, i64 %t17, i64 %t18)
store i64 %t19, i64* %res14
br label %end14
else14:
%t20 = load i64, i64* %mi.a
%t21 = ashr i64 %t20, 1
%t22 = ashr i64 21, 1
%t23 = sdiv i64 %t21, %t22
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%t26 = load i64, i64* %e.a
%t27 = load i64, i64* %nd.a
%t28 = sub i64 %t27, 3
%t29 = add i64 %t28, 1
%t30 = call i64 @ax_fs_trim(i64 %t25, i64 %t26, i64 %t29)
store i64 %t30, i64* %res14
br label %end14
end14:
%t31 = load i64, i64* %res14
store i64 %t31, i64* %res6
br label %end6
else6:
%t32 = load i64, i64* %mi.a
%t33 = call i64 @ax_int_to_str(i64 %t32)
%t34 = load i64, i64* %e.a
%t35 = load i64, i64* %nd.a
%t36 = call i64 @ax_fs_fmt(i64 %t33, i64 %t34, i64 %t35)
store i64 %t36, i64* %res6
br label %end6
end6:
%t37 = load i64, i64* %res6
ret i64 %t37
}
define i64 @ax_fs_zeros(i64 %p0) {
entry:
%k.a = alloca i64
store i64 %p0, i64* %k.a
%t0 = load i64, i64* %k.a
%t1 = icmp slt i64 %t0, 3
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = call i64 @ax_spack(i64 1, i64 1)
store i64 %t7, i64* %res6
br label %end6
else6:
%t8 = call i64 @ax_spack(i64 97, i64 3)
%t9 = load i64, i64* %k.a
%t10 = sub i64 %t9, 3
%t11 = add i64 %t10, 1
%t12 = call i64 @ax_fs_zeros(i64 %t11)
%t13 = call i64 @ax_concat(i64 %t8, i64 %t12)
store i64 %t13, i64* %res6
br label %end6
end6:
%t14 = load i64, i64* %res6
ret i64 %t14
}
define i64 @ax_fstr(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = call i64 @ax_itof(i64 1)
%zero.s1 = alloca i64
store i64 %t0, i64* %zero.s1
%t2 = call i64 @ax_itof(i64 3)
%one.s3 = alloca i64
store i64 %t2, i64* %one.s3
%t4 = load i64, i64* %v.a
%t5 = load i64, i64* %v.a
%t6 = call i64 @ax_feq(i64 %t4, i64 %t5)
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
%t9 = load i64, i64* %one.s3
%t10 = load i64, i64* %zero.s1
%t11 = call i64 @ax_fdiv(i64 %t9, i64 %t10)
%inf.s12 = alloca i64
store i64 %t11, i64* %inf.s12
%t13 = load i64, i64* %v.a
%t14 = load i64, i64* %inf.s12
%t15 = call i64 @ax_feq(i64 %t13, i64 %t14)
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = ashr i64 513, 1
%t19 = ashr i64 205, 1
%t20 = mul i64 %t18, %t19
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = add i64 221, %t22
%t24 = add i64 %t23, -1
%t25 = ashr i64 513, 1
%t26 = ashr i64 %t24, 1
%t27 = mul i64 %t25, %t26
%t28 = shl i64 %t27, 1
%t29 = or i64 %t28, 1
%t30 = add i64 211, %t29
%t31 = add i64 %t30, -1
%t32 = call i64 @ax_spack(i64 %t31, i64 7)
store i64 %t32, i64* %res17
br label %end17
else17:
%t33 = load i64, i64* %v.a
%t34 = load i64, i64* %zero.s1
%t35 = load i64, i64* %inf.s12
%t36 = call i64 @ax_fsub(i64 %t34, i64 %t35)
%t37 = call i64 @ax_feq(i64 %t33, i64 %t36)
%t38 = icmp ne i64 %t37, 1
%res39 = alloca i64
br i1 %t38, label %then39, label %else39
then39:
%t40 = ashr i64 513, 1
%t41 = ashr i64 205, 1
%t42 = mul i64 %t40, %t41
%t43 = shl i64 %t42, 1
%t44 = or i64 %t43, 1
%t45 = add i64 221, %t44
%t46 = add i64 %t45, -1
%t47 = ashr i64 513, 1
%t48 = ashr i64 %t46, 1
%t49 = mul i64 %t47, %t48
%t50 = shl i64 %t49, 1
%t51 = or i64 %t50, 1
%t52 = add i64 211, %t51
%t53 = add i64 %t52, -1
%t54 = ashr i64 513, 1
%t55 = ashr i64 %t53, 1
%t56 = mul i64 %t54, %t55
%t57 = shl i64 %t56, 1
%t58 = or i64 %t57, 1
%t59 = add i64 91, %t58
%t60 = add i64 %t59, -1
%t61 = call i64 @ax_spack(i64 %t60, i64 9)
store i64 %t61, i64* %res39
br label %end39
else39:
%t62 = load i64, i64* %v.a
%t63 = load i64, i64* %zero.s1
%t64 = load i64, i64* %one.s3
%t65 = call i64 @ax_fs_isneg(i64 %t62, i64 %t63, i64 %t64)
%neg.s66 = alloca i64
store i64 %t65, i64* %neg.s66
%t67 = load i64, i64* %neg.s66
%t68 = icmp ne i64 %t67, 1
%res69 = alloca i64
br i1 %t68, label %then69, label %else69
then69:
%t70 = load i64, i64* %zero.s1
%t71 = load i64, i64* %v.a
%t72 = call i64 @ax_fsub(i64 %t70, i64 %t71)
store i64 %t72, i64* %res69
br label %end69
else69:
%t73 = load i64, i64* %v.a
store i64 %t73, i64* %res69
br label %end69
end69:
%t74 = load i64, i64* %res69
%mag.s75 = alloca i64
store i64 %t74, i64* %mag.s75
%t76 = load i64, i64* %mag.s75
%t77 = load i64, i64* %zero.s1
%t78 = call i64 @ax_feq(i64 %t76, i64 %t77)
%t79 = icmp ne i64 %t78, 1
%res80 = alloca i64
br i1 %t79, label %then80, label %else80
then80:
%t81 = load i64, i64* %neg.s66
%t82 = icmp ne i64 %t81, 1
%res83 = alloca i64
br i1 %t82, label %then83, label %else83
then83:
%t84 = ashr i64 513, 1
%t85 = ashr i64 97, 1
%t86 = mul i64 %t84, %t85
%t87 = shl i64 %t86, 1
%t88 = or i64 %t87, 1
%t89 = add i64 93, %t88
%t90 = add i64 %t89, -1
%t91 = ashr i64 513, 1
%t92 = ashr i64 %t90, 1
%t93 = mul i64 %t91, %t92
%t94 = shl i64 %t93, 1
%t95 = or i64 %t94, 1
%t96 = add i64 97, %t95
%t97 = add i64 %t96, -1
%t98 = ashr i64 513, 1
%t99 = ashr i64 %t97, 1
%t100 = mul i64 %t98, %t99
%t101 = shl i64 %t100, 1
%t102 = or i64 %t101, 1
%t103 = add i64 91, %t102
%t104 = add i64 %t103, -1
%t105 = call i64 @ax_spack(i64 %t104, i64 9)
store i64 %t105, i64* %res83
br label %end83
else83:
%t106 = ashr i64 513, 1
%t107 = ashr i64 97, 1
%t108 = mul i64 %t106, %t107
%t109 = shl i64 %t108, 1
%t110 = or i64 %t109, 1
%t111 = add i64 93, %t110
%t112 = add i64 %t111, -1
%t113 = ashr i64 513, 1
%t114 = ashr i64 %t112, 1
%t115 = mul i64 %t113, %t114
%t116 = shl i64 %t115, 1
%t117 = or i64 %t116, 1
%t118 = add i64 97, %t117
%t119 = add i64 %t118, -1
%t120 = call i64 @ax_spack(i64 %t119, i64 7)
store i64 %t120, i64* %res83
br label %end83
end83:
%t121 = load i64, i64* %res83
store i64 %t121, i64* %res80
br label %end80
else80:
%t122 = load i64, i64* %neg.s66
%t123 = icmp ne i64 %t122, 1
%res124 = alloca i64
br i1 %t123, label %then124, label %else124
then124:
%t125 = call i64 @ax_spack(i64 91, i64 3)
%t126 = load i64, i64* %mag.s75
%t127 = call i64 @ax_fs_mag(i64 %t126)
%t128 = call i64 @ax_concat(i64 %t125, i64 %t127)
store i64 %t128, i64* %res124
br label %end124
else124:
%t129 = load i64, i64* %mag.s75
%t130 = call i64 @ax_fs_mag(i64 %t129)
store i64 %t130, i64* %res124
br label %end124
end124:
%t131 = load i64, i64* %res124
store i64 %t131, i64* %res80
br label %end80
end80:
%t132 = load i64, i64* %res80
store i64 %t132, i64* %res39
br label %end39
end39:
%t133 = load i64, i64* %res39
store i64 %t133, i64* %res17
br label %end17
end17:
%t134 = load i64, i64* %res17
store i64 %t134, i64* %res8
br label %end8
else8:
%t135 = ashr i64 513, 1
%t136 = ashr i64 221, 1
%t137 = mul i64 %t135, %t136
%t138 = shl i64 %t137, 1
%t139 = or i64 %t138, 1
%t140 = add i64 195, %t139
%t141 = add i64 %t140, -1
%t142 = ashr i64 513, 1
%t143 = ashr i64 %t141, 1
%t144 = mul i64 %t142, %t143
%t145 = shl i64 %t144, 1
%t146 = or i64 %t145, 1
%t147 = add i64 221, %t146
%t148 = add i64 %t147, -1
%t149 = call i64 @ax_spack(i64 %t148, i64 7)
store i64 %t149, i64* %res8
br label %end8
end8:
%t150 = load i64, i64* %res8
ret i64 %t150
}
define i64 @ax_fval(i64 %p0) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%t0 = load i64, i64* %s.a
%t1 = call i64 @ax_cstr(i64 %t0)
%cs.s2 = alloca i64
store i64 %t1, i64* %cs.s2
%t3 = load i64, i64* %cs.s2
%t4 = call i64 @ax_strtod_bits(i64 %t3)
%bits.s5 = alloca i64
store i64 %t4, i64* %bits.s5
%t6 = load i64, i64* %cs.s2
%t7 = inttoptr i64 %t6 to i8*
call void @free(i8* %t7)
%$stmt$10419.s8 = alloca i64
store i64 1, i64* %$stmt$10419.s8
%t9 = ashr i64 33, 1
%t10 = call i8* @malloc(i64 %t9)
%t11 = ptrtoint i8* %t10 to i64
%cell.s12 = alloca i64
store i64 %t11, i64* %cell.s12
%t13 = load i64, i64* %cell.s12
%t14 = ashr i64 13, 1
%t15 = ashr i64 1, 1
%t16 = inttoptr i64 %t13 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
store i64 %t14, i64* %t18
%$stmt$10430.s19 = alloca i64
store i64 %t13, i64* %$stmt$10430.s19
%t20 = load i64, i64* %cell.s12
%t21 = load i64, i64* %bits.s5
%t22 = ashr i64 17, 1
%t23 = inttoptr i64 %t20 to i8*
%t24 = getelementptr i8, i8* %t23, i64 %t22
%t25 = bitcast i8* %t24 to i64*
store i64 %t21, i64* %t25
%$stmt$10441.s26 = alloca i64
store i64 %t20, i64* %$stmt$10441.s26
%t27 = load i64, i64* %cell.s12
ret i64 %t27
}
define i64 @ax_gc_collect(i64 %p0, i64 %p1) {
entry:
%roots.a = alloca i64
store i64 %p0, i64* %roots.a
%nroots.a = alloca i64
store i64 %p1, i64* %nroots.a
%t0 = call i64 @ax_gc_state()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_gcw(i64 %t2, i64 113, i64 3)
%$stmt$15534.s4 = alloca i64
store i64 %t3, i64* %$stmt$15534.s4
%t5 = call i64 @ax_gc_reset_all()
%$stmt$15542.s6 = alloca i64
store i64 %t5, i64* %$stmt$15542.s6
%t7 = call i64 @ax_gc_snapb()
%$stmt$15545.s8 = alloca i64
store i64 %t7, i64* %$stmt$15545.s8
%t9 = call i64 @ax_gc_region_mark()
%$stmt$15548.s10 = alloca i64
store i64 %t9, i64* %$stmt$15548.s10
%t11 = load i64, i64* %roots.a
%t12 = load i64, i64* %nroots.a
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = call i64 @ax_gc_mark_roots(i64 %t11, i64 1, i64 %t14)
%$stmt$15551.s16 = alloca i64
store i64 %t15, i64* %$stmt$15551.s16
%t17 = call i64 @ax_gc_sweep()
%$stmt$15562.s18 = alloca i64
store i64 %t17, i64* %$stmt$15562.s18
%t19 = load i64, i64* %st.s1
%t20 = call i64 @ax_gcw(i64 %t19, i64 113, i64 1)
ret i64 %t20
}
define i64 @ax_gc_find(i64 %p0) {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%t0 = load i64, i64* %p.a
%t1 = call i64 @ax_gc_snapfind(i64 %t0)
ret i64 %t1
}
define i64 @ax_gc_grow(i64 %p0, i64 %p1) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%cap.a = alloca i64
store i64 %p1, i64* %cap.a
%t0 = load i64, i64* %cap.a
%t1 = icmp ne i64 %t0, 1
%res2 = alloca i64
br i1 %t1, label %then2, label %else2
then2:
%t3 = load i64, i64* %cap.a
%t4 = ashr i64 %t3, 1
%t5 = ashr i64 5, 1
%t6 = mul i64 %t4, %t5
%t7 = shl i64 %t6, 1
%t8 = or i64 %t7, 1
store i64 %t8, i64* %res2
br label %end2
else2:
store i64 513, i64* %res2
br label %end2
end2:
%t9 = load i64, i64* %res2
%newcap.s10 = alloca i64
store i64 %t9, i64* %newcap.s10
%t11 = load i64, i64* %st.a
%t12 = call i64 @ax_gcp(i64 %t11, i64 1)
%t13 = load i64, i64* %newcap.s10
%t14 = ashr i64 %t13, 1
%t15 = ashr i64 49, 1
%t16 = mul i64 %t14, %t15
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%t19 = call i64 @ax_raw_realloc(i64 %t12, i64 %t18)
%nreg.s20 = alloca i64
store i64 %t19, i64* %nreg.s20
%t21 = load i64, i64* %st.a
%t22 = load i64, i64* %nreg.s20
%t23 = call i64 @ax_gcwp(i64 %t21, i64 1, i64 %t22)
%$stmt$14806.s24 = alloca i64
store i64 %t23, i64* %$stmt$14806.s24
%t25 = load i64, i64* %st.a
%t26 = load i64, i64* %newcap.s10
%t27 = call i64 @ax_gcw(i64 %t25, i64 33, i64 %t26)
ret i64 %t27
}
define i64 @ax_gc_loader_enter() {
entry:
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = load i64, i64* %st.s1
%t8 = call i64 @ax_gcf(i64 %t7, i64 193)
%t9 = add i64 %t8, 3
%t10 = add i64 %t9, -1
%t11 = call i64 @ax_gcw(i64 %t6, i64 193, i64 %t10)
store i64 %t11, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t12 = load i64, i64* %res5
ret i64 %t12
}
define i64 @ax_gc_loader_exit() {
entry:
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcf(i64 %t6, i64 193)
%c.s8 = alloca i64
store i64 %t7, i64* %c.s8
%t9 = load i64, i64* %c.s8
%t10 = icmp slt i64 1, %t9
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
%t16 = load i64, i64* %st.s1
%t17 = load i64, i64* %c.s8
%t18 = sub i64 %t17, 3
%t19 = add i64 %t18, 1
%t20 = call i64 @ax_gcw(i64 %t16, i64 193, i64 %t19)
store i64 %t20, i64* %res15
br label %end15
else15:
store i64 1, i64* %res15
br label %end15
end15:
%t21 = load i64, i64* %res15
store i64 %t21, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t22 = load i64, i64* %res5
ret i64 %t22
}
define i64 @ax_gc_mark(i64 %p0) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%t0 = call i64 @ax_gc_state()
%t1 = call i64 @ax_gcp(i64 %t0, i64 1)
%t2 = load i64, i64* %i.a
%t3 = ashr i64 3, 1
%t4 = call i64 @ax_ent_setm(i64 %t1, i64 %t2, i64 %t3)
%s.s5 = alloca i64
store i64 %t4, i64* %s.s5
ret i64 1
}
define i64 @ax_gc_mark_buf(i64 %p0, i64 %p1) {
entry:
%buf.a = alloca i64
store i64 %p0, i64* %buf.a
%cnt.a = alloca i64
store i64 %p1, i64* %cnt.a
%t0 = load i64, i64* %buf.a
%t1 = call i64 @ax_gc_find(i64 %t0)
%bi.s2 = alloca i64
store i64 %t1, i64* %bi.s2
%t3 = load i64, i64* %bi.s2
%t4 = icmp slt i64 %t3, 1
%t5 = zext i1 %t4 to i64
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = icmp ne i64 %t7, 1
%res9 = alloca i64
br i1 %t8, label %then9, label %else9
then9:
store i64 1, i64* %res9
br label %end9
else9:
%t10 = load i64, i64* %bi.s2
%t11 = call i64 @ax_gc_mark(i64 %t10)
%mk.s12 = alloca i64
store i64 %t11, i64* %mk.s12
%t13 = call i64 @ax_gc_state()
%t14 = call i64 @ax_gcp(i64 %t13, i64 1)
%t15 = load i64, i64* %bi.s2
%t16 = call i64 @ax_ent_n(i64 %t14, i64 %t15)
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%t19 = ashr i64 %t18, 1
%t20 = ashr i64 17, 1
%t21 = sdiv i64 %t19, %t20
%t22 = shl i64 %t21, 1
%t23 = or i64 %t22, 1
%cap.s24 = alloca i64
store i64 %t23, i64* %cap.s24
%t25 = load i64, i64* %cnt.a
%t26 = load i64, i64* %cap.s24
%t27 = icmp slt i64 %t25, %t26
%t28 = zext i1 %t27 to i64
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
%res32 = alloca i64
br i1 %t31, label %then32, label %else32
then32:
%t33 = load i64, i64* %cnt.a
store i64 %t33, i64* %res32
br label %end32
else32:
%t34 = load i64, i64* %cap.s24
store i64 %t34, i64* %res32
br label %end32
end32:
%t35 = load i64, i64* %res32
%c.s36 = alloca i64
store i64 %t35, i64* %c.s36
%t37 = load i64, i64* %buf.a
%t38 = load i64, i64* %c.s36
%t39 = call i64 @ax_gc_mark_vals(i64 %t37, i64 1, i64 %t38)
store i64 %t39, i64* %res9
br label %end9
end9:
%t40 = load i64, i64* %res9
ret i64 %t40
}
define i64 @ax_gc_mark_bytes(i64 %p0) {
entry:
%buf.a = alloca i64
store i64 %p0, i64* %buf.a
%t0 = load i64, i64* %buf.a
%t1 = call i64 @ax_gc_find(i64 %t0)
%bi.s2 = alloca i64
store i64 %t1, i64* %bi.s2
%t3 = load i64, i64* %bi.s2
%t4 = icmp slt i64 %t3, 1
%t5 = zext i1 %t4 to i64
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = icmp ne i64 %t7, 1
%res9 = alloca i64
br i1 %t8, label %then9, label %else9
then9:
store i64 1, i64* %res9
br label %end9
else9:
%t10 = load i64, i64* %bi.s2
%t11 = call i64 @ax_gc_mark(i64 %t10)
store i64 %t11, i64* %res9
br label %end9
end9:
%t12 = load i64, i64* %res9
ret i64 %t12
}
define i64 @ax_gc_mark_cell(i64 %p0) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%t0 = load i64, i64* %i.a
%t1 = call i64 @ax_gc_marked(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
store i64 1, i64* %res3
br label %end3
else3:
%t4 = load i64, i64* %i.a
%t5 = call i64 @ax_gc_mark(i64 %t4)
%$stmt$15814.s6 = alloca i64
store i64 %t5, i64* %$stmt$15814.s6
%t7 = load i64, i64* %i.a
%t8 = call i64 @ax_gc_ptr(i64 %t7)
%cell.s9 = alloca i64
store i64 %t8, i64* %cell.s9
%t10 = load i64, i64* %cell.s9
%t11 = ashr i64 1, 1
%t12 = inttoptr i64 %t10 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%t.s18 = alloca i64
store i64 %t17, i64* %t.s18
%t19 = load i64, i64* %t.s18
%t20 = sub i64 %t19, 3
%t21 = add i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %t.s18
%t25 = sub i64 %t24, 5
%t26 = add i64 %t25, 1
%t27 = icmp ne i64 %t26, 1
%res28 = alloca i64
br i1 %t27, label %then28, label %else28
then28:
%t29 = load i64, i64* %t.s18
%t30 = sub i64 %t29, 7
%t31 = add i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %t.s18
%t35 = sub i64 %t34, 9
%t36 = add i64 %t35, 1
%t37 = icmp ne i64 %t36, 1
%res38 = alloca i64
br i1 %t37, label %then38, label %else38
then38:
%t39 = load i64, i64* %t.s18
%t40 = sub i64 %t39, 11
%t41 = add i64 %t40, 1
%t42 = icmp ne i64 %t41, 1
%res43 = alloca i64
br i1 %t42, label %then43, label %else43
then43:
store i64 1, i64* %res43
br label %end43
else43:
%t44 = load i64, i64* %cell.s9
%t45 = ashr i64 49, 1
%t46 = inttoptr i64 %t44 to i8*
%t47 = getelementptr i8, i8* %t46, i64 %t45
%t48 = bitcast i8* %t47 to i64*
%t49 = load i64, i64* %t48
%t50 = load i64, i64* %cell.s9
%t51 = ashr i64 33, 1
%t52 = inttoptr i64 %t50 to i8*
%t53 = getelementptr i8, i8* %t52, i64 %t51
%t54 = bitcast i8* %t53 to i64*
%t55 = load i64, i64* %t54
%t56 = shl i64 %t55, 1
%t57 = or i64 %t56, 1
%t58 = call i64 @ax_gc_mark_buf(i64 %t49, i64 %t57)
store i64 %t58, i64* %res43
br label %end43
end43:
%t59 = load i64, i64* %res43
store i64 %t59, i64* %res38
br label %end38
else38:
%t60 = load i64, i64* %cell.s9
%t61 = ashr i64 33, 1
%t62 = inttoptr i64 %t60 to i8*
%t63 = getelementptr i8, i8* %t62, i64 %t61
%t64 = bitcast i8* %t63 to i64*
%t65 = load i64, i64* %t64
%t66 = shl i64 %t65, 1
%t67 = or i64 %t66, 1
%na.s68 = alloca i64
store i64 %t67, i64* %na.s68
%t69 = load i64, i64* %cell.s9
%t70 = ashr i64 17, 1
%t71 = inttoptr i64 %t69 to i8*
%t72 = getelementptr i8, i8* %t71, i64 %t70
%t73 = bitcast i8* %t72 to i64*
%t74 = load i64, i64* %t73
%t75 = call i64 @ax_gc_mark_val(i64 %t74)
%$stmt$15901.s76 = alloca i64
store i64 %t75, i64* %$stmt$15901.s76
%t77 = call i64 @ax_gc_state()
%t78 = call i64 @ax_gcp(i64 %t77, i64 1)
%t79 = load i64, i64* %i.a
%t80 = call i64 @ax_ent_n(i64 %t78, i64 %t79)
%t81 = shl i64 %t80, 1
%t82 = or i64 %t81, 1
%t83 = ashr i64 %t82, 1
%t84 = ashr i64 17, 1
%t85 = sdiv i64 %t83, %t84
%t86 = shl i64 %t85, 1
%t87 = or i64 %t86, 1
%ecap.s88 = alloca i64
store i64 %t87, i64* %ecap.s88
%t89 = load i64, i64* %na.s68
%t90 = icmp slt i64 %t89, 7
%t91 = zext i1 %t90 to i64
%t92 = shl i64 %t91, 1
%t93 = or i64 %t92, 1
%t94 = icmp ne i64 %t93, 1
%res95 = alloca i64
br i1 %t94, label %then95, label %else95
then95:
store i64 7, i64* %res95
br label %end95
else95:
%t96 = load i64, i64* %na.s68
store i64 %t96, i64* %res95
br label %end95
end95:
%t97 = load i64, i64* %res95
%t98 = add i64 7, %t97
%t99 = add i64 %t98, -1
%ehi0.s100 = alloca i64
store i64 %t99, i64* %ehi0.s100
%t101 = load i64, i64* %ehi0.s100
%t102 = load i64, i64* %ecap.s88
%t103 = icmp slt i64 %t101, %t102
%t104 = zext i1 %t103 to i64
%t105 = shl i64 %t104, 1
%t106 = or i64 %t105, 1
%t107 = icmp ne i64 %t106, 1
%res108 = alloca i64
br i1 %t107, label %then108, label %else108
then108:
%t109 = load i64, i64* %ehi0.s100
store i64 %t109, i64* %res108
br label %end108
else108:
%t110 = load i64, i64* %ecap.s88
store i64 %t110, i64* %res108
br label %end108
end108:
%t111 = load i64, i64* %res108
%ehi.s112 = alloca i64
store i64 %t111, i64* %ehi.s112
%t113 = load i64, i64* %cell.s9
%t114 = load i64, i64* %ehi.s112
%t115 = call i64 @ax_gc_mark_vals(i64 %t113, i64 7, i64 %t114)
store i64 %t115, i64* %res38
br label %end38
end38:
%t116 = load i64, i64* %res38
store i64 %t116, i64* %res33
br label %end33
else33:
%t117 = load i64, i64* %cell.s9
%t118 = ashr i64 17, 1
%t119 = inttoptr i64 %t117 to i8*
%t120 = getelementptr i8, i8* %t119, i64 %t118
%t121 = bitcast i8* %t120 to i64*
%t122 = load i64, i64* %t121
%t123 = shl i64 %t122, 1
%t124 = or i64 %t123, 1
%n.s125 = alloca i64
store i64 %t124, i64* %n.s125
%t126 = load i64, i64* %cell.s9
%t127 = ashr i64 49, 1
%t128 = inttoptr i64 %t126 to i8*
%t129 = getelementptr i8, i8* %t128, i64 %t127
%t130 = bitcast i8* %t129 to i64*
%t131 = load i64, i64* %t130
%t132 = load i64, i64* %n.s125
%t133 = call i64 @ax_gc_mark_buf(i64 %t131, i64 %t132)
%$stmt$15987.s134 = alloca i64
store i64 %t133, i64* %$stmt$15987.s134
%t135 = load i64, i64* %cell.s9
%t136 = ashr i64 65, 1
%t137 = inttoptr i64 %t135 to i8*
%t138 = getelementptr i8, i8* %t137, i64 %t136
%t139 = bitcast i8* %t138 to i64*
%t140 = load i64, i64* %t139
%t141 = load i64, i64* %n.s125
%t142 = call i64 @ax_gc_mark_buf(i64 %t140, i64 %t141)
%$stmt$15998.s143 = alloca i64
store i64 %t142, i64* %$stmt$15998.s143
%t144 = load i64, i64* %cell.s9
%t145 = ashr i64 81, 1
%t146 = inttoptr i64 %t144 to i8*
%t147 = getelementptr i8, i8* %t146, i64 %t145
%t148 = bitcast i8* %t147 to i64*
%t149 = load i64, i64* %t148
%ix.s150 = alloca i64
store i64 %t149, i64* %ix.s150
%t151 = load i64, i64* %ix.s150
%t152 = call i64 @ax_nn(i64 %t151)
%t153 = icmp ne i64 %t152, 1
%res154 = alloca i64
br i1 %t153, label %then154, label %else154
then154:
%t155 = load i64, i64* %ix.s150
%t156 = call i64 @ax_gc_mark_bytes(i64 %t155)
store i64 %t156, i64* %res154
br label %end154
else154:
store i64 1, i64* %res154
br label %end154
end154:
%t157 = load i64, i64* %res154
store i64 %t157, i64* %res33
br label %end33
end33:
%t158 = load i64, i64* %res33
store i64 %t158, i64* %res28
br label %end28
else28:
%t159 = load i64, i64* %cell.s9
%t160 = ashr i64 49, 1
%t161 = inttoptr i64 %t159 to i8*
%t162 = getelementptr i8, i8* %t161, i64 %t160
%t163 = bitcast i8* %t162 to i64*
%t164 = load i64, i64* %t163
%t165 = load i64, i64* %cell.s9
%t166 = ashr i64 17, 1
%t167 = inttoptr i64 %t165 to i8*
%t168 = getelementptr i8, i8* %t167, i64 %t166
%t169 = bitcast i8* %t168 to i64*
%t170 = load i64, i64* %t169
%t171 = shl i64 %t170, 1
%t172 = or i64 %t171, 1
%t173 = call i64 @ax_gc_mark_buf(i64 %t164, i64 %t172)
store i64 %t173, i64* %res28
br label %end28
end28:
%t174 = load i64, i64* %res28
store i64 %t174, i64* %res23
br label %end23
else23:
%t175 = load i64, i64* %cell.s9
%t176 = ashr i64 33, 1
%t177 = inttoptr i64 %t175 to i8*
%t178 = getelementptr i8, i8* %t177, i64 %t176
%t179 = bitcast i8* %t178 to i64*
%t180 = load i64, i64* %t179
%t181 = call i64 @ax_gc_mark_bytes(i64 %t180)
store i64 %t181, i64* %res23
br label %end23
end23:
%t182 = load i64, i64* %res23
store i64 %t182, i64* %res3
br label %end3
end3:
%t183 = load i64, i64* %res3
ret i64 %t183
}
define i64 @ax_gc_mark_roots(i64 %p0, i64 %p1, i64 %p2) {
entry:
%roots.a = alloca i64
store i64 %p0, i64* %roots.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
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
%t8 = load i64, i64* %roots.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 17, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = ashr i64 %t14, 1
%t16 = inttoptr i64 %t8 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
%t19 = load i64, i64* %t18
%t20 = call i64 @ax_gc_mark_val(i64 %t19)
%mv.s21 = alloca i64
store i64 %t20, i64* %mv.s21
%t22 = load i64, i64* %roots.a
%t23 = load i64, i64* %i.a
%t24 = add i64 %t23, 3
%t25 = add i64 %t24, -1
%t26 = load i64, i64* %n.a
%t27 = call i64 @ax_gc_mark_roots(i64 %t22, i64 %t25, i64 %t26)
store i64 %t27, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t28 = load i64, i64* %res7
ret i64 %t28
}
define i64 @ax_gc_mark_val(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = icmp ne i64 %t0, 1
%res2 = alloca i64
br i1 %t1, label %then2, label %else2
then2:
%t3 = load i64, i64* %v.a
%t4 = and i64 %t3, 1
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
store i64 1, i64* %res8
br label %end8
else8:
%t9 = load i64, i64* %v.a
%t10 = call i64 @ax_gc_find(i64 %t9)
%i.s11 = alloca i64
store i64 %t10, i64* %i.s11
%t12 = load i64, i64* %i.s11
%t13 = icmp slt i64 %t12, 1
%t14 = zext i1 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
store i64 1, i64* %res18
br label %end18
else18:
%t19 = load i64, i64* %i.s11
%t20 = call i64 @ax_gc_mark_cell(i64 %t19)
store i64 %t20, i64* %res18
br label %end18
end18:
%t21 = load i64, i64* %res18
store i64 %t21, i64* %res8
br label %end8
end8:
%t22 = load i64, i64* %res8
store i64 %t22, i64* %res2
br label %end2
else2:
store i64 1, i64* %res2
br label %end2
end2:
%t23 = load i64, i64* %res2
ret i64 %t23
}
define i64 @ax_gc_mark_vals(i64 %p0, i64 %p1, i64 %p2) {
entry:
%w.a = alloca i64
store i64 %p0, i64* %w.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%cnt.a = alloca i64
store i64 %p2, i64* %cnt.a
%t0 = load i64, i64* %k.a
%t1 = load i64, i64* %cnt.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %w.a
%t9 = load i64, i64* %k.a
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 17, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = ashr i64 %t14, 1
%t16 = inttoptr i64 %t8 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
%t19 = load i64, i64* %t18
%t20 = call i64 @ax_gc_mark_val(i64 %t19)
%$stmt$15650.s21 = alloca i64
store i64 %t20, i64* %$stmt$15650.s21
%t22 = load i64, i64* %w.a
%t23 = load i64, i64* %k.a
%t24 = add i64 %t23, 3
%t25 = add i64 %t24, -1
%t26 = load i64, i64* %cnt.a
%t27 = call i64 @ax_gc_mark_vals(i64 %t22, i64 %t25, i64 %t26)
store i64 %t27, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t28 = load i64, i64* %res7
ret i64 %t28
}
define i64 @ax_gc_marked(i64 %p0) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%t0 = call i64 @ax_gc_state()
%t1 = call i64 @ax_gcp(i64 %t0, i64 1)
%t2 = load i64, i64* %i.a
%t3 = call i64 @ax_ent_m(i64 %t1, i64 %t2)
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
store i64 3, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t8 = load i64, i64* %res7
ret i64 %t8
}
define i64 @ax_gc_ptr(i64 %p0) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%t0 = call i64 @ax_gc_state()
%t1 = call i64 @ax_gcp(i64 %t0, i64 1)
%t2 = load i64, i64* %i.a
%t3 = call i64 @ax_ent_p(i64 %t1, i64 %t2)
ret i64 %t3
}
define i64 @ax_gc_repoint(i64 %p0, i64 %p1, i64 %p2) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%q.a = alloca i64
store i64 %p1, i64* %q.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%t0 = call i64 @ax_gc_state()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_gcp(i64 %t2, i64 1)
%reg.s4 = alloca i64
store i64 %t3, i64* %reg.s4
%t5 = load i64, i64* %reg.s4
%t6 = load i64, i64* %i.a
%t7 = load i64, i64* %q.a
%t8 = call i64 @ax_ent_setp(i64 %t5, i64 %t6, i64 %t7)
%$stmt$15112.s9 = alloca i64
store i64 %t8, i64* %$stmt$15112.s9
%t10 = load i64, i64* %reg.s4
%t11 = load i64, i64* %i.a
%t12 = load i64, i64* %n.a
%t13 = ashr i64 %t12, 1
%t14 = call i64 @ax_ent_setn(i64 %t10, i64 %t11, i64 %t13)
ret i64 %t14
}
define i64 @ax_gc_reset(i64 %p0, i64 %p1, i64 %p2) {
entry:
%reg.a = alloca i64
store i64 %p0, i64* %reg.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%len.a = alloca i64
store i64 %p2, i64* %len.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %len.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %reg.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 1, 1
%t11 = call i64 @ax_ent_setm(i64 %t8, i64 %t9, i64 %t10)
%z.s12 = alloca i64
store i64 %t11, i64* %z.s12
%t13 = load i64, i64* %reg.a
%t14 = load i64, i64* %i.a
%t15 = add i64 %t14, 3
%t16 = add i64 %t15, -1
%t17 = load i64, i64* %len.a
%t18 = call i64 @ax_gc_reset(i64 %t13, i64 %t16, i64 %t17)
store i64 %t18, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t19 = load i64, i64* %res7
ret i64 %t19
}
define i64 @ax_gc_reset_all() {
entry:
%t0 = call i64 @ax_gc_state()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_gcp(i64 %t2, i64 1)
%t4 = load i64, i64* %st.s1
%t5 = call i64 @ax_gcf(i64 %t4, i64 17)
%t6 = call i64 @ax_gc_reset(i64 %t3, i64 1, i64 %t5)
ret i64 %t6
}
define i64 @ax_gc_state() {
entry:
%t0 = call i64 @ax_gcs()
%e.s1 = alloca i64
store i64 %t0, i64* %e.s1
%t2 = load i64, i64* %e.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %e.s1
store i64 %t6, i64* %res5
br label %end5
else5:
%t7 = call i64 @ax_gc_state_new()
store i64 %t7, i64* %res5
br label %end5
end5:
%t8 = load i64, i64* %res5
ret i64 %t8
}
define i64 @ax_gc_state_new() {
entry:
%t0 = call i64 @ax_raw_alloc(i64 353)
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_gcs_set(i64 %t2)
%$stmt$12272.s4 = alloca i64
store i64 %t3, i64* %$stmt$12272.s4
%t5 = ashr i64 513, 1
%t6 = ashr i64 49, 1
%t7 = mul i64 %t5, %t6
%t8 = shl i64 %t7, 1
%t9 = or i64 %t8, 1
%t10 = call i64 @ax_raw_alloc(i64 %t9)
%reg.s11 = alloca i64
store i64 %t10, i64* %reg.s11
%t12 = load i64, i64* %st.s1
%t13 = load i64, i64* %reg.s11
%t14 = call i64 @ax_gcwp(i64 %t12, i64 1, i64 %t13)
%$stmt$12285.s15 = alloca i64
store i64 %t14, i64* %$stmt$12285.s15
%t16 = load i64, i64* %st.s1
%t17 = call i64 @ax_gcw(i64 %t16, i64 33, i64 513)
%$stmt$12293.s18 = alloca i64
store i64 %t17, i64* %$stmt$12293.s18
%t19 = load i64, i64* %st.s1
ret i64 %t19
}
define i64 @ax_gc_sweep() {
entry:
%t0 = call i64 @ax_gc_state()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_gc_sweep_loop(i64 %t2, i64 1)
%s.s4 = alloca i64
store i64 %t3, i64* %s.s4
%t5 = load i64, i64* %st.s1
%t6 = call i64 @ax_gcw(i64 %t5, i64 129, i64 1)
ret i64 %t6
}
define i64 @ax_gc_sweep_loop(i64 %p0, i64 %p1) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %st.a
%t2 = call i64 @ax_gcf(i64 %t1, i64 17)
%t3 = icmp slt i64 %t0, %t2
%t4 = zext i1 %t3 to i64
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
%t9 = load i64, i64* %st.a
%t10 = call i64 @ax_gcp(i64 %t9, i64 1)
%reg.s11 = alloca i64
store i64 %t10, i64* %reg.s11
%t12 = load i64, i64* %reg.s11
%t13 = load i64, i64* %i.a
%t14 = call i64 @ax_ent_m(i64 %t12, i64 %t13)
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %reg.s11
%t20 = load i64, i64* %i.a
%t21 = ashr i64 1, 1
%t22 = call i64 @ax_ent_setm(i64 %t19, i64 %t20, i64 %t21)
%$stmt$15375.s23 = alloca i64
store i64 %t22, i64* %$stmt$15375.s23
%t24 = load i64, i64* %st.a
%t25 = load i64, i64* %i.a
%t26 = add i64 %t25, 3
%t27 = add i64 %t26, -1
%t28 = call i64 @ax_gc_sweep_loop(i64 %t24, i64 %t27)
store i64 %t28, i64* %res18
br label %end18
else18:
%t29 = load i64, i64* %reg.s11
%t30 = load i64, i64* %i.a
%t31 = call i64 @ax_ent_p(i64 %t29, i64 %t30)
%p.s32 = alloca i64
store i64 %t31, i64* %p.s32
%t33 = load i64, i64* %i.a
%t34 = call i64 @ax_gc_untrack(i64 %t33)
%$stmt$15406.s35 = alloca i64
store i64 %t34, i64* %$stmt$15406.s35
%t36 = load i64, i64* %p.s32
%t37 = call i64 @ax_hdr_free(i64 %t36)
%$stmt$15410.s38 = alloca i64
store i64 %t37, i64* %$stmt$15410.s38
%t39 = load i64, i64* %st.a
%t40 = load i64, i64* %i.a
%t41 = call i64 @ax_gc_sweep_loop(i64 %t39, i64 %t40)
store i64 %t41, i64* %res18
br label %end18
end18:
%t42 = load i64, i64* %res18
store i64 %t42, i64* %res8
br label %end8
else8:
store i64 1, i64* %res8
br label %end8
end8:
%t43 = load i64, i64* %res8
ret i64 %t43
}
define i64 @ax_gc_track(i64 %p0, i64 %p1) {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %p.a
%t1 = call i64 @ax_nn(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = call i64 @ax_gc_state()
%st.s5 = alloca i64
store i64 %t4, i64* %st.s5
%t6 = load i64, i64* %st.s5
%t7 = call i64 @ax_gcf(i64 %t6, i64 17)
%len.s8 = alloca i64
store i64 %t7, i64* %len.s8
%t9 = load i64, i64* %st.s5
%t10 = call i64 @ax_gcf(i64 %t9, i64 33)
%cap.s11 = alloca i64
store i64 %t10, i64* %cap.s11
%t12 = load i64, i64* %len.s8
%t13 = load i64, i64* %cap.s11
%t14 = sub i64 %t12, %t13
%t15 = add i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %st.s5
store i64 %t18, i64* %res17
br label %end17
else17:
%t19 = load i64, i64* %st.s5
%t20 = load i64, i64* %cap.s11
%t21 = call i64 @ax_gc_grow(i64 %t19, i64 %t20)
store i64 %t21, i64* %res17
br label %end17
end17:
%t22 = load i64, i64* %res17
%g0.s23 = alloca i64
store i64 %t22, i64* %g0.s23
%t24 = load i64, i64* %st.s5
%t25 = call i64 @ax_gcp(i64 %t24, i64 1)
%reg.s26 = alloca i64
store i64 %t25, i64* %reg.s26
%t27 = load i64, i64* %reg.s26
%t28 = load i64, i64* %len.s8
%t29 = load i64, i64* %p.a
%t30 = call i64 @ax_ent_setp(i64 %t27, i64 %t28, i64 %t29)
%$stmt$14896.s31 = alloca i64
store i64 %t30, i64* %$stmt$14896.s31
%t32 = load i64, i64* %reg.s26
%t33 = load i64, i64* %len.s8
%t34 = load i64, i64* %n.a
%t35 = ashr i64 %t34, 1
%t36 = call i64 @ax_ent_setn(i64 %t32, i64 %t33, i64 %t35)
%$stmt$14904.s37 = alloca i64
store i64 %t36, i64* %$stmt$14904.s37
%t38 = load i64, i64* %reg.s26
%t39 = load i64, i64* %len.s8
%t40 = load i64, i64* %st.s5
%t41 = call i64 @ax_gcf(i64 %t40, i64 113)
%t42 = ashr i64 %t41, 1
%t43 = call i64 @ax_ent_setm(i64 %t38, i64 %t39, i64 %t42)
%$stmt$14915.s44 = alloca i64
store i64 %t43, i64* %$stmt$14915.s44
%t45 = load i64, i64* %st.s5
%t46 = load i64, i64* %len.s8
%t47 = add i64 %t46, 3
%t48 = add i64 %t47, -1
%t49 = call i64 @ax_gcw(i64 %t45, i64 17, i64 %t48)
%$stmt$14931.s50 = alloca i64
store i64 %t49, i64* %$stmt$14931.s50
%t51 = load i64, i64* %len.s8
store i64 %t51, i64* %res3
br label %end3
else3:
%t52 = sub i64 1, 3
%t53 = add i64 %t52, 1
store i64 %t53, i64* %res3
br label %end3
end3:
%t54 = load i64, i64* %res3
ret i64 %t54
}
define i64 @ax_gc_untrack(i64 %p0) {
entry:
%i.a = alloca i64
store i64 %p0, i64* %i.a
%t0 = call i64 @ax_gc_state()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_gcp(i64 %t2, i64 1)
%reg.s4 = alloca i64
store i64 %t3, i64* %reg.s4
%t5 = load i64, i64* %st.s1
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcf(i64 %t6, i64 97)
%t8 = load i64, i64* %reg.s4
%t9 = load i64, i64* %i.a
%t10 = call i64 @ax_ent_n(i64 %t8, i64 %t9)
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = add i64 %t7, %t12
%t14 = add i64 %t13, -1
%t15 = call i64 @ax_gcw(i64 %t5, i64 97, i64 %t14)
%$stmt$14976.s16 = alloca i64
store i64 %t15, i64* %$stmt$14976.s16
%t17 = load i64, i64* %st.s1
%t18 = call i64 @ax_gcf(i64 %t17, i64 17)
%t19 = sub i64 %t18, 3
%t20 = add i64 %t19, 1
%last.s21 = alloca i64
store i64 %t20, i64* %last.s21
%t22 = load i64, i64* %st.s1
%t23 = load i64, i64* %last.s21
%t24 = call i64 @ax_gcw(i64 %t22, i64 17, i64 %t23)
%$stmt$15010.s25 = alloca i64
store i64 %t24, i64* %$stmt$15010.s25
%t26 = load i64, i64* %i.a
%t27 = load i64, i64* %last.s21
%t28 = sub i64 %t26, %t27
%t29 = add i64 %t28, 1
%t30 = icmp ne i64 %t29, 1
%res31 = alloca i64
br i1 %t30, label %then31, label %else31
then31:
%t32 = load i64, i64* %reg.s4
%t33 = load i64, i64* %last.s21
%t34 = call i64 @ax_ent_p(i64 %t32, i64 %t33)
%lp.s35 = alloca i64
store i64 %t34, i64* %lp.s35
%t36 = load i64, i64* %reg.s4
%t37 = load i64, i64* %i.a
%t38 = load i64, i64* %lp.s35
%t39 = call i64 @ax_ent_setp(i64 %t36, i64 %t37, i64 %t38)
%$stmt$15032.s40 = alloca i64
store i64 %t39, i64* %$stmt$15032.s40
%t41 = load i64, i64* %reg.s4
%t42 = load i64, i64* %i.a
%t43 = load i64, i64* %reg.s4
%t44 = load i64, i64* %last.s21
%t45 = call i64 @ax_ent_n(i64 %t43, i64 %t44)
%t46 = call i64 @ax_ent_setn(i64 %t41, i64 %t42, i64 %t45)
%$stmt$15040.s47 = alloca i64
store i64 %t46, i64* %$stmt$15040.s47
%t48 = load i64, i64* %reg.s4
%t49 = load i64, i64* %i.a
%t50 = load i64, i64* %reg.s4
%t51 = load i64, i64* %last.s21
%t52 = call i64 @ax_ent_m(i64 %t50, i64 %t51)
%t53 = call i64 @ax_ent_setm(i64 %t48, i64 %t49, i64 %t52)
%$stmt$15053.s54 = alloca i64
store i64 %t53, i64* %$stmt$15053.s54
%t55 = load i64, i64* %lp.s35
%t56 = load i64, i64* %i.a
%t57 = call i64 @ax_hdr_set(i64 %t55, i64 %t56)
store i64 %t57, i64* %res31
br label %end31
else31:
%t58 = load i64, i64* %st.s1
store i64 %t58, i64* %res31
br label %end31
end31:
%t59 = load i64, i64* %res31
ret i64 %t59
}
define i64 @ax_gcf(i64 %p0, i64 %p1) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%f.a = alloca i64
store i64 %p1, i64* %f.a
%t0 = load i64, i64* %st.a
%t1 = load i64, i64* %f.a
%t2 = ashr i64 %t1, 1
%t3 = inttoptr i64 %t0 to i8*
%t4 = getelementptr i8, i8* %t3, i64 %t2
%t5 = bitcast i8* %t4 to i64*
%t6 = load i64, i64* %t5
%t7 = shl i64 %t6, 1
%t8 = or i64 %t7, 1
ret i64 %t8
}
define i64 @ax_gcp(i64 %p0, i64 %p1) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%f.a = alloca i64
store i64 %p1, i64* %f.a
%t0 = load i64, i64* %st.a
%t1 = load i64, i64* %f.a
%t2 = ashr i64 %t1, 1
%t3 = inttoptr i64 %t0 to i8*
%t4 = getelementptr i8, i8* %t3, i64 %t2
%t5 = bitcast i8* %t4 to i64*
%t6 = load i64, i64* %t5
ret i64 %t6
}
define i64 @ax_gcw(i64 %p0, i64 %p1, i64 %p2) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%f.a = alloca i64
store i64 %p1, i64* %f.a
%v.a = alloca i64
store i64 %p2, i64* %v.a
%t0 = load i64, i64* %st.a
%t1 = load i64, i64* %f.a
%t2 = load i64, i64* %v.a
%t3 = ashr i64 %t2, 1
%t4 = ashr i64 %t1, 1
%t5 = inttoptr i64 %t0 to i8*
%t6 = getelementptr i8, i8* %t5, i64 %t4
%t7 = bitcast i8* %t6 to i64*
store i64 %t3, i64* %t7
ret i64 %t0
}
define i64 @ax_gcwp(i64 %p0, i64 %p1, i64 %p2) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%f.a = alloca i64
store i64 %p1, i64* %f.a
%p.a = alloca i64
store i64 %p2, i64* %p.a
%t0 = load i64, i64* %st.a
%t1 = load i64, i64* %f.a
%t2 = load i64, i64* %p.a
%t3 = ashr i64 %t1, 1
%t4 = inttoptr i64 %t0 to i8*
%t5 = getelementptr i8, i8* %t4, i64 %t3
%t6 = bitcast i8* %t5 to i64*
store i64 %t2, i64* %t6
ret i64 %t0
}
define i64 @ax_get(i64 %p0, i64 %p1) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %c.a
%t1 = ashr i64 1, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%tg.s8 = alloca i64
store i64 %t7, i64* %tg.s8
%t9 = load i64, i64* %tg.s8
%t10 = sub i64 %t9, 5
%t11 = add i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%res13 = alloca i64
br i1 %t12, label %then13, label %else13
then13:
%t14 = load i64, i64* %tg.s8
%t15 = sub i64 %t14, 7
%t16 = add i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %tg.s8
%t20 = sub i64 %t19, 3
%t21 = add i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
br i1 %t22, label %then23, label %else23
then23:
store i64 1, i64* %res23
br label %end23
else23:
%t24 = call i64 @ax_idx_die()
%t25 = call i64 @ax_print(i64 %t24)
%p.s26 = alloca i64
store i64 %t25, i64* %p.s26
store i64 1, i64* %res23
br label %end23
end23:
%t27 = load i64, i64* %res23
store i64 %t27, i64* %res18
br label %end18
else18:
%t28 = load i64, i64* %c.a
%t29 = load i64, i64* %k.a
%t30 = call i64 @ax_map_get(i64 %t28, i64 %t29)
store i64 %t30, i64* %res18
br label %end18
end18:
%t31 = load i64, i64* %res18
store i64 %t31, i64* %res13
br label %end13
else13:
%t32 = load i64, i64* %c.a
%t33 = load i64, i64* %k.a
%t34 = call i64 @ax_list_get(i64 %t32, i64 %t33)
store i64 %t34, i64* %res13
br label %end13
end13:
%t35 = load i64, i64* %res13
ret i64 %t35
}
define i64 @ax_getenv(i64 %p0) {
entry:
%name.a = alloca i64
store i64 %p0, i64* %name.a
%t0 = load i64, i64* %name.a
%t1 = call i64 @ax_cstr(i64 %t0)
%cs.s2 = alloca i64
store i64 %t1, i64* %cs.s2
%t3 = load i64, i64* %cs.s2
%t4 = inttoptr i64 %t3 to i8*
%t5 = call i8* @getenv(i8* %t4)
%t6 = ptrtoint i8* %t5 to i64
%r.s7 = alloca i64
store i64 %t6, i64* %r.s7
%t8 = load i64, i64* %cs.s2
%t9 = inttoptr i64 %t8 to i8*
call void @free(i8* %t9)
%$stmt$11293.s10 = alloca i64
store i64 1, i64* %$stmt$11293.s10
%t11 = load i64, i64* %r.s7
%t12 = icmp slt i64 %t11, 1
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = call i64 @ax_str_alloc(i64 1)
store i64 %t18, i64* %res17
br label %end17
else17:
%t19 = load i64, i64* %r.s7
%t20 = load i64, i64* %r.s7
%t21 = inttoptr i64 %t20 to i8*
%t22 = call i64 @strlen(i8* %t21)
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = ashr i64 %t24, 1
%t26 = call i64 @ax_str_new(i64 %t19, i64 %t25)
store i64 %t26, i64* %res17
br label %end17
end17:
%t27 = load i64, i64* %res17
ret i64 %t27
}
define i64 @ax_grow_list(i64 %p0) {
entry:
%l.a = alloca i64
store i64 %p0, i64* %l.a
%t0 = load i64, i64* %l.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%cap.s8 = alloca i64
store i64 %t7, i64* %cap.s8
%t9 = load i64, i64* %cap.s8
%t10 = icmp slt i64 %t9, 3
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
store i64 9, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %cap.s8
%t17 = ashr i64 %t16, 1
%t18 = ashr i64 5, 1
%t19 = mul i64 %t17, %t18
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
store i64 %t21, i64* %res15
br label %end15
end15:
%t22 = load i64, i64* %res15
%nc.s23 = alloca i64
store i64 %t22, i64* %nc.s23
%t24 = load i64, i64* %l.a
%t25 = ashr i64 49, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %nc.s23
%t31 = ashr i64 %t30, 1
%t32 = ashr i64 17, 1
%t33 = mul i64 %t31, %t32
%t34 = shl i64 %t33, 1
%t35 = or i64 %t34, 1
%t36 = ashr i64 %t35, 1
%t37 = inttoptr i64 %t29 to i8*
%t38 = call i8* @realloc(i8* %t37, i64 %t36)
%t39 = ptrtoint i8* %t38 to i64
%new.s40 = alloca i64
store i64 %t39, i64* %new.s40
%t41 = load i64, i64* %l.a
%t42 = load i64, i64* %new.s40
%t43 = ashr i64 49, 1
%t44 = inttoptr i64 %t41 to i8*
%t45 = getelementptr i8, i8* %t44, i64 %t43
%t46 = bitcast i8* %t45 to i64*
store i64 %t42, i64* %t46
%$stmt$6521.s47 = alloca i64
store i64 %t41, i64* %$stmt$6521.s47
%t48 = load i64, i64* %l.a
%t49 = load i64, i64* %nc.s23
%t50 = ashr i64 %t49, 1
%t51 = ashr i64 33, 1
%t52 = inttoptr i64 %t48 to i8*
%t53 = getelementptr i8, i8* %t52, i64 %t51
%t54 = bitcast i8* %t53 to i64*
store i64 %t50, i64* %t54
%$stmt$6529.s55 = alloca i64
store i64 %t48, i64* %$stmt$6529.s55
ret i64 1
}
define i64 @ax_grow_map(i64 %p0) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%t0 = load i64, i64* %m.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%cap.s8 = alloca i64
store i64 %t7, i64* %cap.s8
%t9 = load i64, i64* %cap.s8
%t10 = icmp slt i64 %t9, 3
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
store i64 9, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %cap.s8
%t17 = ashr i64 %t16, 1
%t18 = ashr i64 5, 1
%t19 = mul i64 %t17, %t18
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
store i64 %t21, i64* %res15
br label %end15
end15:
%t22 = load i64, i64* %res15
%nc.s23 = alloca i64
store i64 %t22, i64* %nc.s23
%t24 = load i64, i64* %m.a
%t25 = ashr i64 49, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = load i64, i64* %nc.s23
%t31 = ashr i64 %t30, 1
%t32 = ashr i64 17, 1
%t33 = mul i64 %t31, %t32
%t34 = shl i64 %t33, 1
%t35 = or i64 %t34, 1
%t36 = ashr i64 %t35, 1
%t37 = inttoptr i64 %t29 to i8*
%t38 = call i8* @realloc(i8* %t37, i64 %t36)
%t39 = ptrtoint i8* %t38 to i64
%nk.s40 = alloca i64
store i64 %t39, i64* %nk.s40
%t41 = load i64, i64* %m.a
%t42 = ashr i64 65, 1
%t43 = inttoptr i64 %t41 to i8*
%t44 = getelementptr i8, i8* %t43, i64 %t42
%t45 = bitcast i8* %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = load i64, i64* %nc.s23
%t48 = ashr i64 %t47, 1
%t49 = ashr i64 17, 1
%t50 = mul i64 %t48, %t49
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = ashr i64 %t52, 1
%t54 = inttoptr i64 %t46 to i8*
%t55 = call i8* @realloc(i8* %t54, i64 %t53)
%t56 = ptrtoint i8* %t55 to i64
%nv.s57 = alloca i64
store i64 %t56, i64* %nv.s57
%t58 = load i64, i64* %m.a
%t59 = load i64, i64* %nk.s40
%t60 = ashr i64 49, 1
%t61 = inttoptr i64 %t58 to i8*
%t62 = getelementptr i8, i8* %t61, i64 %t60
%t63 = bitcast i8* %t62 to i64*
store i64 %t59, i64* %t63
%$stmt$6990.s64 = alloca i64
store i64 %t58, i64* %$stmt$6990.s64
%t65 = load i64, i64* %m.a
%t66 = load i64, i64* %nv.s57
%t67 = ashr i64 65, 1
%t68 = inttoptr i64 %t65 to i8*
%t69 = getelementptr i8, i8* %t68, i64 %t67
%t70 = bitcast i8* %t69 to i64*
store i64 %t66, i64* %t70
%$stmt$6998.s71 = alloca i64
store i64 %t65, i64* %$stmt$6998.s71
%t72 = load i64, i64* %m.a
%t73 = load i64, i64* %nc.s23
%t74 = ashr i64 %t73, 1
%t75 = ashr i64 33, 1
%t76 = inttoptr i64 %t72 to i8*
%t77 = getelementptr i8, i8* %t76, i64 %t75
%t78 = bitcast i8* %t77 to i64*
store i64 %t74, i64* %t78
%$stmt$7006.s79 = alloca i64
store i64 %t72, i64* %$stmt$7006.s79
ret i64 1
}
define i64 @ax_has(i64 %p0, i64 %p1) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %m.a
%t1 = load i64, i64* %k.a
%t2 = call i64 @ax_map_find(i64 %t0, i64 %t1)
%t3 = icmp slt i64 %t2, 1
%t4 = zext i1 %t3 to i64
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
store i64 1, i64* %res8
br label %end8
else8:
store i64 3, i64* %res8
br label %end8
end8:
%t9 = load i64, i64* %res8
ret i64 %t9
}
define i64 @ax_hash_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%bp.a = alloca i64
store i64 %p0, i64* %bp.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%h.a = alloca i64
store i64 %p3, i64* %h.a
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
%t8 = load i64, i64* %bp.a
%t9 = load i64, i64* %i.a
%t10 = add i64 %t9, 3
%t11 = add i64 %t10, -1
%t12 = load i64, i64* %n.a
%t13 = load i64, i64* %h.a
%t14 = load i64, i64* %bp.a
%t15 = load i64, i64* %i.a
%t16 = ashr i64 %t15, 1
%t17 = inttoptr i64 %t14 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = load i8, i8* %t18
%t20 = zext i8 %t19 to i64
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = add i64 %t13, %t22
%t24 = add i64 %t23, -1
%t25 = ashr i64 %t24, 1
%t26 = ashr i64 2199023256423, 1
%t27 = mul i64 %t25, %t26
%t28 = shl i64 %t27, 1
%t29 = or i64 %t28, 1
%t30 = call i64 @ax_hash_go(i64 %t8, i64 %t11, i64 %t12, i64 %t29)
store i64 %t30, i64* %res7
br label %end7
else7:
%t31 = load i64, i64* %h.a
store i64 %t31, i64* %res7
br label %end7
end7:
%t32 = load i64, i64* %res7
ret i64 %t32
}
define i64 @ax_hash_str(i64 %p0) {
entry:
%k.a = alloca i64
store i64 %p0, i64* %k.a
%t0 = load i64, i64* %k.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = load i64, i64* %k.a
%t7 = ashr i64 17, 1
%t8 = inttoptr i64 %t6 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = call i64 @ax_hash_go(i64 %t5, i64 1, i64 %t13, i64 2939196207869331207)
ret i64 %t14
}
define i64 @ax_hmod(i64 %p0, i64 %p1) {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%c.a = alloca i64
store i64 %p1, i64* %c.a
%t0 = load i64, i64* %h.a
%t1 = load i64, i64* %c.a
%t2 = ashr i64 %t0, 1
%t3 = ashr i64 %t1, 1
%t4 = srem i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%r.s7 = alloca i64
store i64 %t6, i64* %r.s7
%t8 = load i64, i64* %r.s7
%t9 = icmp slt i64 %t8, 1
%t10 = zext i1 %t9 to i64
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
%t15 = load i64, i64* %r.s7
%t16 = load i64, i64* %c.a
%t17 = add i64 %t15, %t16
%t18 = add i64 %t17, -1
store i64 %t18, i64* %res14
br label %end14
else14:
%t19 = load i64, i64* %r.s7
store i64 %t19, i64* %res14
br label %end14
end14:
%t20 = load i64, i64* %res14
ret i64 %t20
}
define i64 @ax_icap_for(i64 %p0, i64 %p1) {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%c.a = alloca i64
store i64 %p1, i64* %c.a
%t0 = load i64, i64* %c.a
%t1 = ashr i64 %t0, 1
%t2 = ashr i64 7, 1
%t3 = mul i64 %t1, %t2
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = load i64, i64* %n.a
%t7 = ashr i64 %t6, 1
%t8 = ashr i64 9, 1
%t9 = mul i64 %t7, %t8
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp slt i64 %t5, %t11
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %n.a
%t19 = load i64, i64* %c.a
%t20 = ashr i64 %t19, 1
%t21 = ashr i64 5, 1
%t22 = mul i64 %t20, %t21
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = call i64 @ax_icap_for(i64 %t18, i64 %t24)
store i64 %t25, i64* %res17
br label %end17
else17:
%t26 = load i64, i64* %c.a
store i64 %t26, i64* %res17
br label %end17
end17:
%t27 = load i64, i64* %res17
ret i64 %t27
}
define i64 @ax_idx_add(i64 %p0, i64 %p1, i64 %p2) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%t0 = load i64, i64* %m.a
%t1 = ashr i64 81, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%idx.s6 = alloca i64
store i64 %t5, i64* %idx.s6
%t7 = load i64, i64* %m.a
%t8 = ashr i64 97, 1
%t9 = inttoptr i64 %t7 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = bitcast i8* %t10 to i64*
%t12 = load i64, i64* %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%c.s15 = alloca i64
store i64 %t14, i64* %c.s15
%t16 = load i64, i64* %idx.s6
%t17 = load i64, i64* %c.s15
%t18 = load i64, i64* %k.a
%t19 = call i64 @ax_hash_str(i64 %t18)
%t20 = load i64, i64* %c.s15
%t21 = call i64 @ax_hmod(i64 %t19, i64 %t20)
%t22 = call i64 @ax_idx_slot(i64 %t16, i64 %t17, i64 %t21)
%j.s23 = alloca i64
store i64 %t22, i64* %j.s23
%t24 = load i64, i64* %idx.s6
%t25 = load i64, i64* %j.s23
%t26 = ashr i64 %t25, 1
%t27 = ashr i64 17, 1
%t28 = mul i64 %t26, %t27
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = load i64, i64* %i.a
%t32 = add i64 %t31, 3
%t33 = add i64 %t32, -1
%t34 = ashr i64 %t33, 1
%t35 = ashr i64 %t30, 1
%t36 = inttoptr i64 %t24 to i8*
%t37 = getelementptr i8, i8* %t36, i64 %t35
%t38 = bitcast i8* %t37 to i64*
store i64 %t34, i64* %t38
ret i64 %t24
}
define i64 @ax_idx_build(i64 %p0, i64 %p1) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%c.a = alloca i64
store i64 %p1, i64* %c.a
%t0 = load i64, i64* %m.a
%t1 = ashr i64 81, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%old.s6 = alloca i64
store i64 %t5, i64* %old.s6
%t7 = load i64, i64* %old.s6
%t8 = call i64 @ax_nn(i64 %t7)
%t9 = icmp ne i64 %t8, 1
%res10 = alloca i64
br i1 %t9, label %then10, label %else10
then10:
%t11 = load i64, i64* %old.s6
%t12 = inttoptr i64 %t11 to i8*
call void @free(i8* %t12)
%z.s13 = alloca i64
store i64 1, i64* %z.s13
store i64 1, i64* %res10
br label %end10
else10:
store i64 1, i64* %res10
br label %end10
end10:
%t14 = load i64, i64* %res10
%f.s15 = alloca i64
store i64 %t14, i64* %f.s15
%t16 = load i64, i64* %c.a
%t17 = ashr i64 %t16, 1
%t18 = ashr i64 17, 1
%t19 = mul i64 %t17, %t18
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = ashr i64 %t21, 1
%t23 = call i8* @malloc(i64 %t22)
%t24 = ptrtoint i8* %t23 to i64
%idx.s25 = alloca i64
store i64 %t24, i64* %idx.s25
%t26 = load i64, i64* %idx.s25
%t27 = load i64, i64* %c.a
%t28 = call i64 @ax_idx_zero(i64 %t26, i64 1, i64 %t27)
%zz.s29 = alloca i64
store i64 %t28, i64* %zz.s29
%t30 = load i64, i64* %m.a
%t31 = load i64, i64* %idx.s25
%t32 = ashr i64 81, 1
%t33 = inttoptr i64 %t30 to i8*
%t34 = getelementptr i8, i8* %t33, i64 %t32
%t35 = bitcast i8* %t34 to i64*
store i64 %t31, i64* %t35
%$stmt$7331.s36 = alloca i64
store i64 %t30, i64* %$stmt$7331.s36
%t37 = load i64, i64* %m.a
%t38 = load i64, i64* %c.a
%t39 = ashr i64 %t38, 1
%t40 = ashr i64 97, 1
%t41 = inttoptr i64 %t37 to i8*
%t42 = getelementptr i8, i8* %t41, i64 %t40
%t43 = bitcast i8* %t42 to i64*
store i64 %t39, i64* %t43
%$stmt$7339.s44 = alloca i64
store i64 %t37, i64* %$stmt$7339.s44
%t45 = load i64, i64* %m.a
%t46 = load i64, i64* %m.a
%t47 = ashr i64 17, 1
%t48 = inttoptr i64 %t46 to i8*
%t49 = getelementptr i8, i8* %t48, i64 %t47
%t50 = bitcast i8* %t49 to i64*
%t51 = load i64, i64* %t50
%t52 = shl i64 %t51, 1
%t53 = or i64 %t52, 1
%t54 = call i64 @ax_idx_fill(i64 %t45, i64 1, i64 %t53)
ret i64 %t54
}
define i64 @ax_idx_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 18257245639330511, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 62729614226942119, i64 15)
%t4 = call i64 @ax_spack(i64 18279152253456961, i64 15)
%t5 = call i64 @ax_concat(i64 %t3, i64 %t4)
%t6 = call i64 @ax_concat(i64 %t2, i64 %t5)
%t7 = call i64 @ax_spack(i64 59365779968805607, i64 15)
%t8 = call i64 @ax_spack(i64 46311989454104263, i64 15)
%t9 = call i64 @ax_concat(i64 %t7, i64 %t8)
%t10 = call i64 @ax_spack(i64 18105041183465563, i64 15)
%t11 = call i64 @ax_spack(i64 64810484845133915, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_concat(i64 %t9, i64 %t12)
%t14 = call i64 @ax_concat(i64 %t6, i64 %t13)
%t15 = call i64 @ax_spack(i64 64810018200539831, i64 15)
%t16 = call i64 @ax_spack(i64 64432371183962345, i64 15)
%t17 = call i64 @ax_concat(i64 %t15, i64 %t16)
%t18 = call i64 @ax_spack(i64 21, i64 3)
%t19 = call i64 @ax_concat(i64 %t17, i64 %t18)
%t20 = call i64 @ax_concat(i64 %t14, i64 %t19)
ret i64 %t20
}
define i64 @ax_idx_fill(i64 %p0, i64 %p1, i64 %p2) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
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
%t8 = load i64, i64* %m.a
%t9 = load i64, i64* %m.a
%t10 = ashr i64 49, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = load i64, i64* %i.a
%t16 = ashr i64 %t15, 1
%t17 = ashr i64 17, 1
%t18 = mul i64 %t16, %t17
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = ashr i64 %t20, 1
%t22 = inttoptr i64 %t14 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
%t25 = load i64, i64* %t24
%t26 = load i64, i64* %i.a
%t27 = call i64 @ax_idx_add(i64 %t8, i64 %t25, i64 %t26)
%a.s28 = alloca i64
store i64 %t27, i64* %a.s28
%t29 = load i64, i64* %m.a
%t30 = load i64, i64* %i.a
%t31 = add i64 %t30, 3
%t32 = add i64 %t31, -1
%t33 = load i64, i64* %n.a
%t34 = call i64 @ax_idx_fill(i64 %t29, i64 %t32, i64 %t33)
store i64 %t34, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t35 = load i64, i64* %res7
ret i64 %t35
}
define i64 @ax_idx_note(i64 %p0, i64 %p1, i64 %p2) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%t0 = load i64, i64* %m.a
%t1 = ashr i64 81, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = call i64 @ax_nn(i64 %t5)
%t7 = icmp ne i64 %t6, 1
%res8 = alloca i64
br i1 %t7, label %then8, label %else8
then8:
%t9 = load i64, i64* %m.a
%t10 = ashr i64 97, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%c.s17 = alloca i64
store i64 %t16, i64* %c.s17
%t18 = load i64, i64* %c.s17
%t19 = ashr i64 %t18, 1
%t20 = ashr i64 7, 1
%t21 = mul i64 %t19, %t20
%t22 = shl i64 %t21, 1
%t23 = or i64 %t22, 1
%t24 = load i64, i64* %i.a
%t25 = add i64 %t24, 3
%t26 = add i64 %t25, -1
%t27 = ashr i64 %t26, 1
%t28 = ashr i64 9, 1
%t29 = mul i64 %t27, %t28
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp slt i64 %t23, %t31
%t33 = zext i1 %t32 to i64
%t34 = shl i64 %t33, 1
%t35 = or i64 %t34, 1
%t36 = icmp ne i64 %t35, 1
%res37 = alloca i64
br i1 %t36, label %then37, label %else37
then37:
%t38 = load i64, i64* %m.a
%t39 = load i64, i64* %c.s17
%t40 = ashr i64 %t39, 1
%t41 = ashr i64 5, 1
%t42 = mul i64 %t40, %t41
%t43 = shl i64 %t42, 1
%t44 = or i64 %t43, 1
%t45 = call i64 @ax_idx_build(i64 %t38, i64 %t44)
store i64 %t45, i64* %res37
br label %end37
else37:
%t46 = load i64, i64* %m.a
%t47 = load i64, i64* %k.a
%t48 = load i64, i64* %i.a
%t49 = call i64 @ax_idx_add(i64 %t46, i64 %t47, i64 %t48)
store i64 %t49, i64* %res37
br label %end37
end37:
%t50 = load i64, i64* %res37
store i64 %t50, i64* %res8
br label %end8
else8:
%t51 = load i64, i64* %i.a
%t52 = add i64 %t51, 3
%t53 = add i64 %t52, -1
%t54 = icmp sgt i64 %t53, 17
%t55 = zext i1 %t54 to i64
%t56 = shl i64 %t55, 1
%t57 = or i64 %t56, 1
%t58 = icmp ne i64 %t57, 1
%res59 = alloca i64
br i1 %t58, label %then59, label %else59
then59:
%t60 = load i64, i64* %m.a
%t61 = call i64 @ax_idx_build(i64 %t60, i64 65)
store i64 %t61, i64* %res59
br label %end59
else59:
store i64 1, i64* %res59
br label %end59
end59:
%t62 = load i64, i64* %res59
store i64 %t62, i64* %res8
br label %end8
end8:
%t63 = load i64, i64* %res8
ret i64 %t63
}
define i64 @ax_idx_probe(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%idx.a = alloca i64
store i64 %p1, i64* %idx.a
%c.a = alloca i64
store i64 %p2, i64* %c.a
%k.a = alloca i64
store i64 %p3, i64* %k.a
%j.a = alloca i64
store i64 %p4, i64* %j.a
%t0 = load i64, i64* %idx.a
%t1 = load i64, i64* %j.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 17, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = ashr i64 %t6, 1
%t8 = inttoptr i64 %t0 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%e.s14 = alloca i64
store i64 %t13, i64* %e.s14
%t15 = load i64, i64* %e.s14
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %m.a
%t19 = ashr i64 49, 1
%t20 = inttoptr i64 %t18 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = bitcast i8* %t21 to i64*
%t23 = load i64, i64* %t22
%t24 = load i64, i64* %e.s14
%t25 = sub i64 %t24, 3
%t26 = add i64 %t25, 1
%t27 = ashr i64 %t26, 1
%t28 = ashr i64 17, 1
%t29 = mul i64 %t27, %t28
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = ashr i64 %t31, 1
%t33 = inttoptr i64 %t23 to i8*
%t34 = getelementptr i8, i8* %t33, i64 %t32
%t35 = bitcast i8* %t34 to i64*
%t36 = load i64, i64* %t35
%t37 = load i64, i64* %k.a
%t38 = call i64 @ax_str_eq(i64 %t36, i64 %t37)
%t39 = icmp ne i64 %t38, 1
%res40 = alloca i64
br i1 %t39, label %then40, label %else40
then40:
%t41 = load i64, i64* %e.s14
%t42 = sub i64 %t41, 3
%t43 = add i64 %t42, 1
store i64 %t43, i64* %res40
br label %end40
else40:
%t44 = load i64, i64* %m.a
%t45 = load i64, i64* %idx.a
%t46 = load i64, i64* %c.a
%t47 = load i64, i64* %k.a
%t48 = load i64, i64* %j.a
%t49 = add i64 %t48, 3
%t50 = add i64 %t49, -1
%t51 = load i64, i64* %c.a
%t52 = ashr i64 %t50, 1
%t53 = ashr i64 %t51, 1
%t54 = srem i64 %t52, %t53
%t55 = shl i64 %t54, 1
%t56 = or i64 %t55, 1
%t57 = call i64 @ax_idx_probe(i64 %t44, i64 %t45, i64 %t46, i64 %t47, i64 %t56)
store i64 %t57, i64* %res40
br label %end40
end40:
%t58 = load i64, i64* %res40
store i64 %t58, i64* %res17
br label %end17
else17:
%t59 = sub i64 1, 3
%t60 = add i64 %t59, 1
store i64 %t60, i64* %res17
br label %end17
end17:
%t61 = load i64, i64* %res17
ret i64 %t61
}
define i64 @ax_idx_slot(i64 %p0, i64 %p1, i64 %p2) {
entry:
%idx.a = alloca i64
store i64 %p0, i64* %idx.a
%c.a = alloca i64
store i64 %p1, i64* %c.a
%j.a = alloca i64
store i64 %p2, i64* %j.a
%t0 = load i64, i64* %idx.a
%t1 = load i64, i64* %j.a
%t2 = ashr i64 %t1, 1
%t3 = ashr i64 17, 1
%t4 = mul i64 %t2, %t3
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = ashr i64 %t6, 1
%t8 = inttoptr i64 %t0 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
%t16 = load i64, i64* %idx.a
%t17 = load i64, i64* %c.a
%t18 = load i64, i64* %j.a
%t19 = add i64 %t18, 3
%t20 = add i64 %t19, -1
%t21 = load i64, i64* %c.a
%t22 = ashr i64 %t20, 1
%t23 = ashr i64 %t21, 1
%t24 = srem i64 %t22, %t23
%t25 = shl i64 %t24, 1
%t26 = or i64 %t25, 1
%t27 = call i64 @ax_idx_slot(i64 %t16, i64 %t17, i64 %t26)
store i64 %t27, i64* %res15
br label %end15
else15:
%t28 = load i64, i64* %j.a
store i64 %t28, i64* %res15
br label %end15
end15:
%t29 = load i64, i64* %res15
ret i64 %t29
}
define i64 @ax_idx_zero(i64 %p0, i64 %p1, i64 %p2) {
entry:
%idx.a = alloca i64
store i64 %p0, i64* %idx.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%c.a = alloca i64
store i64 %p2, i64* %c.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %c.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %idx.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 17, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = ashr i64 1, 1
%t16 = ashr i64 %t14, 1
%t17 = inttoptr i64 %t8 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
store i64 %t15, i64* %t19
%z.s20 = alloca i64
store i64 %t8, i64* %z.s20
%t21 = load i64, i64* %idx.a
%t22 = load i64, i64* %i.a
%t23 = add i64 %t22, 3
%t24 = add i64 %t23, -1
%t25 = load i64, i64* %c.a
%t26 = call i64 @ax_idx_zero(i64 %t21, i64 %t24, i64 %t25)
store i64 %t26, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t27 = load i64, i64* %res7
ret i64 %t27
}
define i64 @ax_index_at(i64 %p0, i64 %p1) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %c.a
%t1 = ashr i64 1, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = sub i64 %t7, 3
%t9 = add i64 %t8, 1
%t10 = icmp ne i64 %t9, 1
%res11 = alloca i64
br i1 %t10, label %then11, label %else11
then11:
%t12 = load i64, i64* %c.a
%t13 = load i64, i64* %k.a
%t14 = call i64 @ax_get(i64 %t12, i64 %t13)
store i64 %t14, i64* %res11
br label %end11
else11:
%t15 = load i64, i64* %c.a
%t16 = load i64, i64* %k.a
%t17 = call i64 @ax_char_at(i64 %t15, i64 %t16)
store i64 %t17, i64* %res11
br label %end11
end11:
%t18 = load i64, i64* %res11
ret i64 %t18
}
define i64 @ax_insert(i64 %p0, i64 %p1, i64 %p2) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%v.a = alloca i64
store i64 %p2, i64* %v.a
%t0 = load i64, i64* %m.a
%t1 = load i64, i64* %k.a
%t2 = call i64 @ax_map_find(i64 %t0, i64 %t1)
%i.s3 = alloca i64
store i64 %t2, i64* %i.s3
%t4 = load i64, i64* %i.s3
%t5 = icmp slt i64 %t4, 1
%t6 = zext i1 %t5 to i64
%t7 = shl i64 %t6, 1
%t8 = or i64 %t7, 1
%t9 = icmp ne i64 %t8, 1
%res10 = alloca i64
br i1 %t9, label %then10, label %else10
then10:
%t11 = load i64, i64* %m.a
%t12 = ashr i64 17, 1
%t13 = inttoptr i64 %t11 to i8*
%t14 = getelementptr i8, i8* %t13, i64 %t12
%t15 = bitcast i8* %t14 to i64*
%t16 = load i64, i64* %t15
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%len.s19 = alloca i64
store i64 %t18, i64* %len.s19
%t20 = load i64, i64* %len.s19
%t21 = load i64, i64* %m.a
%t22 = ashr i64 33, 1
%t23 = inttoptr i64 %t21 to i8*
%t24 = getelementptr i8, i8* %t23, i64 %t22
%t25 = bitcast i8* %t24 to i64*
%t26 = load i64, i64* %t25
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = icmp slt i64 %t20, %t28
%t30 = zext i1 %t29 to i64
%t31 = shl i64 %t30, 1
%t32 = or i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
%res34 = alloca i64
br i1 %t33, label %then34, label %else34
then34:
store i64 1, i64* %res34
br label %end34
else34:
%t35 = load i64, i64* %m.a
%t36 = call i64 @ax_grow_map(i64 %t35)
store i64 %t36, i64* %res34
br label %end34
end34:
%t37 = load i64, i64* %res34
%g.s38 = alloca i64
store i64 %t37, i64* %g.s38
%t39 = load i64, i64* %m.a
%t40 = ashr i64 49, 1
%t41 = inttoptr i64 %t39 to i8*
%t42 = getelementptr i8, i8* %t41, i64 %t40
%t43 = bitcast i8* %t42 to i64*
%t44 = load i64, i64* %t43
%t45 = load i64, i64* %len.s19
%t46 = ashr i64 %t45, 1
%t47 = ashr i64 17, 1
%t48 = mul i64 %t46, %t47
%t49 = shl i64 %t48, 1
%t50 = or i64 %t49, 1
%t51 = load i64, i64* %k.a
%t52 = ashr i64 %t50, 1
%t53 = inttoptr i64 %t44 to i8*
%t54 = getelementptr i8, i8* %t53, i64 %t52
%t55 = bitcast i8* %t54 to i64*
store i64 %t51, i64* %t55
%$stmt$7571.s56 = alloca i64
store i64 %t44, i64* %$stmt$7571.s56
%t57 = load i64, i64* %m.a
%t58 = ashr i64 65, 1
%t59 = inttoptr i64 %t57 to i8*
%t60 = getelementptr i8, i8* %t59, i64 %t58
%t61 = bitcast i8* %t60 to i64*
%t62 = load i64, i64* %t61
%t63 = load i64, i64* %len.s19
%t64 = ashr i64 %t63, 1
%t65 = ashr i64 17, 1
%t66 = mul i64 %t64, %t65
%t67 = shl i64 %t66, 1
%t68 = or i64 %t67, 1
%t69 = load i64, i64* %v.a
%t70 = ashr i64 %t68, 1
%t71 = inttoptr i64 %t62 to i8*
%t72 = getelementptr i8, i8* %t71, i64 %t70
%t73 = bitcast i8* %t72 to i64*
store i64 %t69, i64* %t73
%$stmt$7586.s74 = alloca i64
store i64 %t62, i64* %$stmt$7586.s74
%t75 = load i64, i64* %m.a
%t76 = load i64, i64* %len.s19
%t77 = add i64 %t76, 3
%t78 = add i64 %t77, -1
%t79 = ashr i64 %t78, 1
%t80 = ashr i64 17, 1
%t81 = inttoptr i64 %t75 to i8*
%t82 = getelementptr i8, i8* %t81, i64 %t80
%t83 = bitcast i8* %t82 to i64*
store i64 %t79, i64* %t83
%$stmt$7601.s84 = alloca i64
store i64 %t75, i64* %$stmt$7601.s84
%t85 = load i64, i64* %m.a
%t86 = load i64, i64* %k.a
%t87 = load i64, i64* %len.s19
%t88 = call i64 @ax_idx_note(i64 %t85, i64 %t86, i64 %t87)
%nt.s89 = alloca i64
store i64 %t88, i64* %nt.s89
%t90 = load i64, i64* %m.a
store i64 %t90, i64* %res10
br label %end10
else10:
%t91 = load i64, i64* %m.a
%t92 = ashr i64 65, 1
%t93 = inttoptr i64 %t91 to i8*
%t94 = getelementptr i8, i8* %t93, i64 %t92
%t95 = bitcast i8* %t94 to i64*
%t96 = load i64, i64* %t95
%t97 = load i64, i64* %i.s3
%t98 = ashr i64 %t97, 1
%t99 = ashr i64 17, 1
%t100 = mul i64 %t98, %t99
%t101 = shl i64 %t100, 1
%t102 = or i64 %t101, 1
%t103 = load i64, i64* %v.a
%t104 = ashr i64 %t102, 1
%t105 = inttoptr i64 %t96 to i8*
%t106 = getelementptr i8, i8* %t105, i64 %t104
%t107 = bitcast i8* %t106 to i64*
store i64 %t103, i64* %t107
%$stmt$7629.s108 = alloca i64
store i64 %t96, i64* %$stmt$7629.s108
%t109 = load i64, i64* %m.a
store i64 %t109, i64* %res10
br label %end10
end10:
%t110 = load i64, i64* %res10
ret i64 %t110
}
define i64 @ax_int_to_str(i64 %p0) {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 1
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = load i64, i64* %n.a
%t8 = sub i64 1, %t7
%t9 = add i64 %t8, 1
%v.s10 = alloca i64
store i64 %t9, i64* %v.s10
%t11 = load i64, i64* %v.s10
%t12 = call i64 @ax_ndigits(i64 %t11)
%k.s13 = alloca i64
store i64 %t12, i64* %k.s13
%t14 = load i64, i64* %k.s13
%t15 = add i64 %t14, 3
%t16 = add i64 %t15, -1
%t17 = call i64 @ax_str_alloc(i64 %t16)
%out.s18 = alloca i64
store i64 %t17, i64* %out.s18
%t19 = load i64, i64* %out.s18
%t20 = ashr i64 33, 1
%t21 = inttoptr i64 %t19 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
%t24 = load i64, i64* %t23
%buf.s25 = alloca i64
store i64 %t24, i64* %buf.s25
%t26 = load i64, i64* %buf.s25
%t27 = ashr i64 91, 1
%t28 = trunc i64 %t27 to i8
%t29 = ashr i64 1, 1
%t30 = inttoptr i64 %t26 to i8*
%t31 = getelementptr i8, i8* %t30, i64 %t29
store i8 %t28, i8* %t31
%$stmt$6131.s32 = alloca i64
store i64 %t26, i64* %$stmt$6131.s32
%t33 = load i64, i64* %buf.s25
%t34 = load i64, i64* %v.s10
%t35 = load i64, i64* %k.s13
%t36 = call i64 @ax_wdigits(i64 %t33, i64 %t34, i64 %t35)
%$stmt$6139.s37 = alloca i64
store i64 %t36, i64* %$stmt$6139.s37
%t38 = load i64, i64* %out.s18
store i64 %t38, i64* %res6
br label %end6
else6:
%t39 = load i64, i64* %n.a
%t40 = icmp slt i64 %t39, 3
%t41 = zext i1 %t40 to i64
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = icmp ne i64 %t43, 1
%res45 = alloca i64
br i1 %t44, label %then45, label %else45
then45:
%t46 = call i64 @ax_str_alloc(i64 3)
%out.s47 = alloca i64
store i64 %t46, i64* %out.s47
%t48 = load i64, i64* %out.s47
%t49 = ashr i64 33, 1
%t50 = inttoptr i64 %t48 to i8*
%t51 = getelementptr i8, i8* %t50, i64 %t49
%t52 = bitcast i8* %t51 to i64*
%t53 = load i64, i64* %t52
%t54 = ashr i64 97, 1
%t55 = trunc i64 %t54 to i8
%t56 = ashr i64 1, 1
%t57 = inttoptr i64 %t53 to i8*
%t58 = getelementptr i8, i8* %t57, i64 %t56
store i8 %t55, i8* %t58
%$stmt$6162.s59 = alloca i64
store i64 %t53, i64* %$stmt$6162.s59
%t60 = load i64, i64* %out.s47
store i64 %t60, i64* %res45
br label %end45
else45:
%t61 = load i64, i64* %n.a
%t62 = call i64 @ax_ndigits(i64 %t61)
%k.s63 = alloca i64
store i64 %t62, i64* %k.s63
%t64 = load i64, i64* %k.s63
%t65 = call i64 @ax_str_alloc(i64 %t64)
%out.s66 = alloca i64
store i64 %t65, i64* %out.s66
%t67 = load i64, i64* %out.s66
%t68 = ashr i64 33, 1
%t69 = inttoptr i64 %t67 to i8*
%t70 = getelementptr i8, i8* %t69, i64 %t68
%t71 = bitcast i8* %t70 to i64*
%t72 = load i64, i64* %t71
%t73 = load i64, i64* %n.a
%t74 = load i64, i64* %k.s63
%t75 = sub i64 %t74, 3
%t76 = add i64 %t75, 1
%t77 = call i64 @ax_wdigits(i64 %t72, i64 %t73, i64 %t76)
%$stmt$6193.s78 = alloca i64
store i64 %t77, i64* %$stmt$6193.s78
%t79 = load i64, i64* %out.s66
store i64 %t79, i64* %res45
br label %end45
end45:
%t80 = load i64, i64* %res45
store i64 %t80, i64* %res6
br label %end6
end6:
%t81 = load i64, i64* %res6
ret i64 %t81
}
define i64 @ax_is_cpd(i64 %p0) {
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
%t.s14 = alloca i64
store i64 %t13, i64* %t.s14
%t15 = load i64, i64* %t.s14
%t16 = sub i64 %t15, 5
%t17 = add i64 %t16, 1
%t18 = icmp ne i64 %t17, 1
%res19 = alloca i64
br i1 %t18, label %then19, label %else19
then19:
%t20 = load i64, i64* %t.s14
%t21 = sub i64 %t20, 7
%t22 = add i64 %t21, 1
%t23 = icmp ne i64 %t22, 1
%res24 = alloca i64
br i1 %t23, label %then24, label %else24
then24:
%t25 = load i64, i64* %t.s14
%t26 = sub i64 %t25, 9
%t27 = add i64 %t26, 1
%t28 = icmp ne i64 %t27, 1
%res29 = alloca i64
br i1 %t28, label %then29, label %else29
then29:
%t30 = load i64, i64* %t.s14
%t31 = sub i64 %t30, 11
%t32 = add i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
%res34 = alloca i64
br i1 %t33, label %then34, label %else34
then34:
store i64 1, i64* %res34
br label %end34
else34:
store i64 3, i64* %res34
br label %end34
end34:
%t35 = load i64, i64* %res34
store i64 %t35, i64* %res29
br label %end29
else29:
store i64 3, i64* %res29
br label %end29
end29:
%t36 = load i64, i64* %res29
store i64 %t36, i64* %res24
br label %end24
else24:
store i64 3, i64* %res24
br label %end24
end24:
%t37 = load i64, i64* %res24
store i64 %t37, i64* %res19
br label %end19
else19:
store i64 3, i64* %res19
br label %end19
end19:
%t38 = load i64, i64* %res19
store i64 %t38, i64* %res5
br label %end5
end5:
%t39 = load i64, i64* %res5
ret i64 %t39
}
define i64 @ax_is_variant(i64 %p0, i64 %p1, i64 %p2) {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%name.a = alloca i64
store i64 %p1, i64* %name.a
%arity.a = alloca i64
store i64 %p2, i64* %arity.a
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
%t37 = load i64, i64* %name.a
%t38 = call i64 @ax_str_eq(i64 %t36, i64 %t37)
store i64 %t38, i64* %res30
br label %end30
end30:
%t39 = load i64, i64* %res30
store i64 %t39, i64* %res17
br label %end17
end17:
%t40 = load i64, i64* %res17
store i64 %t40, i64* %res5
br label %end5
end5:
%t41 = load i64, i64* %res5
ret i64 %t41
}
define i64 @ax_isflt(i64 %p0) {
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
%t14 = sub i64 %t13, 13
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
define i64 @ax_islist(i64 %p0) {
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
%t14 = sub i64 %t13, 5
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
define i64 @ax_isstr(i64 %p0) {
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
define i64 @ax_key_less(i64 %p0, i64 %p1) {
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
%t20 = icmp slt i64 %t18, %t19
%t21 = zext i1 %t20 to i64
%t22 = shl i64 %t21, 1
%t23 = or i64 %t22, 1
%t24 = icmp ne i64 %t23, 1
%res25 = alloca i64
br i1 %t24, label %then25, label %else25
then25:
%t26 = load i64, i64* %la.s8
store i64 %t26, i64* %res25
br label %end25
else25:
%t27 = load i64, i64* %lb.s17
store i64 %t27, i64* %res25
br label %end25
end25:
%t28 = load i64, i64* %res25
%m.s29 = alloca i64
store i64 %t28, i64* %m.s29
%t30 = load i64, i64* %a.a
%t31 = ashr i64 33, 1
%t32 = inttoptr i64 %t30 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
%t36 = load i64, i64* %b.a
%t37 = ashr i64 33, 1
%t38 = inttoptr i64 %t36 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
%t41 = load i64, i64* %t40
%t42 = load i64, i64* %m.s29
%t43 = call i64 @ax_kl_cmp(i64 %t35, i64 %t41, i64 1, i64 %t42)
%c.s44 = alloca i64
store i64 %t43, i64* %c.s44
%t45 = load i64, i64* %c.s44
%t46 = icmp ne i64 %t45, 1
%res47 = alloca i64
br i1 %t46, label %then47, label %else47
then47:
%t48 = load i64, i64* %c.s44
%t49 = icmp slt i64 %t48, 1
%t50 = zext i1 %t49 to i64
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = icmp ne i64 %t52, 1
%res54 = alloca i64
br i1 %t53, label %then54, label %else54
then54:
store i64 3, i64* %res54
br label %end54
else54:
store i64 1, i64* %res54
br label %end54
end54:
%t55 = load i64, i64* %res54
store i64 %t55, i64* %res47
br label %end47
else47:
%t56 = load i64, i64* %la.s8
%t57 = load i64, i64* %lb.s17
%t58 = icmp slt i64 %t56, %t57
%t59 = zext i1 %t58 to i64
%t60 = shl i64 %t59, 1
%t61 = or i64 %t60, 1
%t62 = icmp ne i64 %t61, 1
%res63 = alloca i64
br i1 %t62, label %then63, label %else63
then63:
store i64 3, i64* %res63
br label %end63
else63:
store i64 1, i64* %res63
br label %end63
end63:
%t64 = load i64, i64* %res63
store i64 %t64, i64* %res47
br label %end47
end47:
%t65 = load i64, i64* %res47
ret i64 %t65
}
define i64 @ax_keys(i64 %p0) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%t0 = load i64, i64* %m.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %n.s8
%t10 = icmp slt i64 %t9, 3
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
store i64 17, i64* %res15
br label %end15
else15:
%t16 = load i64, i64* %n.s8
%t17 = ashr i64 %t16, 1
%t18 = ashr i64 17, 1
%t19 = mul i64 %t17, %t18
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
store i64 %t21, i64* %res15
br label %end15
end15:
%t22 = load i64, i64* %res15
%t23 = ashr i64 %t22, 1
%t24 = call i8* @malloc(i64 %t23)
%t25 = ptrtoint i8* %t24 to i64
%tmp.s26 = alloca i64
store i64 %t25, i64* %tmp.s26
%t27 = load i64, i64* %m.a
%t28 = ashr i64 49, 1
%t29 = inttoptr i64 %t27 to i8*
%t30 = getelementptr i8, i8* %t29, i64 %t28
%t31 = bitcast i8* %t30 to i64*
%t32 = load i64, i64* %t31
%t33 = load i64, i64* %tmp.s26
%t34 = load i64, i64* %n.s8
%t35 = call i64 @ax_wcopy(i64 %t32, i64 %t33, i64 %t34)
%$stmt$8266.s36 = alloca i64
store i64 %t35, i64* %$stmt$8266.s36
%t37 = load i64, i64* %tmp.s26
%t38 = load i64, i64* %n.s8
%t39 = call i64 @ax_ksort(i64 %t37, i64 3, i64 %t38)
%$stmt$8279.s40 = alloca i64
store i64 %t39, i64* %$stmt$8279.s40
%t41 = load i64, i64* %tmp.s26
%t42 = load i64, i64* %n.s8
%t43 = call i64 @ax_list()
%t44 = call i64 @ax_build_list(i64 %t41, i64 1, i64 %t42, i64 %t43)
%r.s45 = alloca i64
store i64 %t44, i64* %r.s45
%t46 = load i64, i64* %tmp.s26
%t47 = inttoptr i64 %t46 to i8*
call void @free(i8* %t47)
%$stmt$8302.s48 = alloca i64
store i64 1, i64* %$stmt$8302.s48
%t49 = load i64, i64* %r.s45
ret i64 %t49
}
define i64 @ax_kl_cmp(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%pa.a = alloca i64
store i64 %p0, i64* %pa.a
%pb.a = alloca i64
store i64 %p1, i64* %pb.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%m.a = alloca i64
store i64 %p3, i64* %m.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %m.a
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
%ca.s17 = alloca i64
store i64 %t16, i64* %ca.s17
%t18 = load i64, i64* %pb.a
%t19 = load i64, i64* %i.a
%t20 = ashr i64 %t19, 1
%t21 = inttoptr i64 %t18 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = load i8, i8* %t22
%t24 = zext i8 %t23 to i64
%t25 = shl i64 %t24, 1
%t26 = or i64 %t25, 1
%cb.s27 = alloca i64
store i64 %t26, i64* %cb.s27
%t28 = load i64, i64* %ca.s17
%t29 = load i64, i64* %cb.s27
%t30 = sub i64 %t28, %t29
%t31 = add i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %ca.s17
%t35 = load i64, i64* %cb.s27
%t36 = icmp slt i64 %t34, %t35
%t37 = zext i1 %t36 to i64
%t38 = shl i64 %t37, 1
%t39 = or i64 %t38, 1
%t40 = icmp ne i64 %t39, 1
%res41 = alloca i64
br i1 %t40, label %then41, label %else41
then41:
%t42 = sub i64 1, 3
%t43 = add i64 %t42, 1
store i64 %t43, i64* %res41
br label %end41
else41:
store i64 3, i64* %res41
br label %end41
end41:
%t44 = load i64, i64* %res41
store i64 %t44, i64* %res33
br label %end33
else33:
%t45 = load i64, i64* %pa.a
%t46 = load i64, i64* %pb.a
%t47 = load i64, i64* %i.a
%t48 = add i64 %t47, 3
%t49 = add i64 %t48, -1
%t50 = load i64, i64* %m.a
%t51 = call i64 @ax_kl_cmp(i64 %t45, i64 %t46, i64 %t49, i64 %t50)
store i64 %t51, i64* %res33
br label %end33
end33:
%t52 = load i64, i64* %res33
store i64 %t52, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t53 = load i64, i64* %res7
ret i64 %t53
}
define i64 @ax_ksort(i64 %p0, i64 %p1, i64 %p2) {
entry:
%arr.a = alloca i64
store i64 %p0, i64* %arr.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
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
%t8 = load i64, i64* %arr.a
%t9 = load i64, i64* %i.a
%t10 = call i64 @ax_ksort_j(i64 %t8, i64 %t9)
%d.s11 = alloca i64
store i64 %t10, i64* %d.s11
%t12 = load i64, i64* %arr.a
%t13 = load i64, i64* %i.a
%t14 = add i64 %t13, 3
%t15 = add i64 %t14, -1
%t16 = load i64, i64* %n.a
%t17 = call i64 @ax_ksort(i64 %t12, i64 %t15, i64 %t16)
store i64 %t17, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t18 = load i64, i64* %res7
ret i64 %t18
}
define i64 @ax_ksort_j(i64 %p0, i64 %p1) {
entry:
%arr.a = alloca i64
store i64 %p0, i64* %arr.a
%j.a = alloca i64
store i64 %p1, i64* %j.a
%t0 = load i64, i64* %j.a
%t1 = icmp slt i64 %t0, 3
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
%t7 = load i64, i64* %arr.a
%t8 = load i64, i64* %j.a
%t9 = sub i64 %t8, 3
%t10 = add i64 %t9, 1
%t11 = ashr i64 %t10, 1
%t12 = ashr i64 17, 1
%t13 = mul i64 %t11, %t12
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = ashr i64 %t15, 1
%t17 = inttoptr i64 %t7 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
%t20 = load i64, i64* %t19
%a.s21 = alloca i64
store i64 %t20, i64* %a.s21
%t22 = load i64, i64* %arr.a
%t23 = load i64, i64* %j.a
%t24 = ashr i64 %t23, 1
%t25 = ashr i64 17, 1
%t26 = mul i64 %t24, %t25
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = ashr i64 %t28, 1
%t30 = inttoptr i64 %t22 to i8*
%t31 = getelementptr i8, i8* %t30, i64 %t29
%t32 = bitcast i8* %t31 to i64*
%t33 = load i64, i64* %t32
%b.s34 = alloca i64
store i64 %t33, i64* %b.s34
%t35 = load i64, i64* %b.s34
%t36 = load i64, i64* %a.s21
%t37 = call i64 @ax_key_less(i64 %t35, i64 %t36)
%t38 = icmp ne i64 %t37, 1
%res39 = alloca i64
br i1 %t38, label %then39, label %else39
then39:
%t40 = load i64, i64* %arr.a
%t41 = load i64, i64* %j.a
%t42 = sub i64 %t41, 3
%t43 = add i64 %t42, 1
%t44 = ashr i64 %t43, 1
%t45 = ashr i64 17, 1
%t46 = mul i64 %t44, %t45
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
%t49 = load i64, i64* %b.s34
%t50 = ashr i64 %t48, 1
%t51 = inttoptr i64 %t40 to i8*
%t52 = getelementptr i8, i8* %t51, i64 %t50
%t53 = bitcast i8* %t52 to i64*
store i64 %t49, i64* %t53
%$stmt$8078.s54 = alloca i64
store i64 %t40, i64* %$stmt$8078.s54
%t55 = load i64, i64* %arr.a
%t56 = load i64, i64* %j.a
%t57 = ashr i64 %t56, 1
%t58 = ashr i64 17, 1
%t59 = mul i64 %t57, %t58
%t60 = shl i64 %t59, 1
%t61 = or i64 %t60, 1
%t62 = load i64, i64* %a.s21
%t63 = ashr i64 %t61, 1
%t64 = inttoptr i64 %t55 to i8*
%t65 = getelementptr i8, i8* %t64, i64 %t63
%t66 = bitcast i8* %t65 to i64*
store i64 %t62, i64* %t66
%$stmt$8092.s67 = alloca i64
store i64 %t55, i64* %$stmt$8092.s67
%t68 = load i64, i64* %arr.a
%t69 = load i64, i64* %j.a
%t70 = sub i64 %t69, 3
%t71 = add i64 %t70, 1
%t72 = call i64 @ax_ksort_j(i64 %t68, i64 %t71)
store i64 %t72, i64* %res39
br label %end39
else39:
store i64 1, i64* %res39
br label %end39
end39:
%t73 = load i64, i64* %res39
store i64 %t73, i64* %res6
br label %end6
end6:
%t74 = load i64, i64* %res6
ret i64 %t74
}
define i64 @ax_lcat_walk(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%dst.a = alloca i64
store i64 %p0, i64* %dst.a
%src.a = alloca i64
store i64 %p1, i64* %src.a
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
%t8 = load i64, i64* %dst.a
%t9 = load i64, i64* %src.a
%t10 = ashr i64 49, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = load i64, i64* %i.a
%t16 = ashr i64 %t15, 1
%t17 = ashr i64 17, 1
%t18 = mul i64 %t16, %t17
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = ashr i64 %t20, 1
%t22 = inttoptr i64 %t14 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
%t25 = load i64, i64* %t24
%t26 = call i64 @ax_push(i64 %t8, i64 %t25)
%p.s27 = alloca i64
store i64 %t26, i64* %p.s27
%t28 = load i64, i64* %dst.a
%t29 = load i64, i64* %src.a
%t30 = load i64, i64* %i.a
%t31 = add i64 %t30, 3
%t32 = add i64 %t31, -1
%t33 = load i64, i64* %n.a
%t34 = call i64 @ax_lcat_walk(i64 %t28, i64 %t29, i64 %t32, i64 %t33)
store i64 %t34, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t35 = load i64, i64* %res7
ret i64 %t35
}
define i64 @ax_len(i64 %p0) {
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
define i64 @ax_list() {
entry:
%t0 = ashr i64 65, 1
%t1 = call i8* @malloc(i64 %t0)
%t2 = ptrtoint i8* %t1 to i64
%cell.s3 = alloca i64
store i64 %t2, i64* %cell.s3
%t4 = load i64, i64* %cell.s3
%t5 = ashr i64 5, 1
%t6 = ashr i64 1, 1
%t7 = inttoptr i64 %t4 to i8*
%t8 = getelementptr i8, i8* %t7, i64 %t6
%t9 = bitcast i8* %t8 to i64*
store i64 %t5, i64* %t9
%$stmt$6420.s10 = alloca i64
store i64 %t4, i64* %$stmt$6420.s10
%t11 = load i64, i64* %cell.s3
%t12 = ashr i64 1, 1
%t13 = ashr i64 17, 1
%t14 = inttoptr i64 %t11 to i8*
%t15 = getelementptr i8, i8* %t14, i64 %t13
%t16 = bitcast i8* %t15 to i64*
store i64 %t12, i64* %t16
%$stmt$6431.s17 = alloca i64
store i64 %t11, i64* %$stmt$6431.s17
%t18 = load i64, i64* %cell.s3
%t19 = ashr i64 1, 1
%t20 = ashr i64 33, 1
%t21 = inttoptr i64 %t18 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
store i64 %t19, i64* %t23
%$stmt$6442.s24 = alloca i64
store i64 %t18, i64* %$stmt$6442.s24
%t25 = load i64, i64* %cell.s3
%t26 = ashr i64 1, 1
%t27 = ashr i64 49, 1
%t28 = inttoptr i64 %t25 to i8*
%t29 = getelementptr i8, i8* %t28, i64 %t27
%t30 = bitcast i8* %t29 to i64*
store i64 %t26, i64* %t30
%$stmt$6453.s31 = alloca i64
store i64 %t25, i64* %$stmt$6453.s31
%t32 = load i64, i64* %cell.s3
ret i64 %t32
}
define i64 @ax_list_cat(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = call i64 @ax_list()
%out.s1 = alloca i64
store i64 %t0, i64* %out.s1
%t2 = load i64, i64* %out.s1
%t3 = load i64, i64* %a.a
%t4 = load i64, i64* %a.a
%t5 = ashr i64 17, 1
%t6 = inttoptr i64 %t4 to i8*
%t7 = getelementptr i8, i8* %t6, i64 %t5
%t8 = bitcast i8* %t7 to i64*
%t9 = load i64, i64* %t8
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = call i64 @ax_lcat_walk(i64 %t2, i64 %t3, i64 1, i64 %t11)
%wa.s13 = alloca i64
store i64 %t12, i64* %wa.s13
%t14 = load i64, i64* %out.s1
%t15 = load i64, i64* %b.a
%t16 = load i64, i64* %b.a
%t17 = ashr i64 17, 1
%t18 = inttoptr i64 %t16 to i8*
%t19 = getelementptr i8, i8* %t18, i64 %t17
%t20 = bitcast i8* %t19 to i64*
%t21 = load i64, i64* %t20
%t22 = shl i64 %t21, 1
%t23 = or i64 %t22, 1
%t24 = call i64 @ax_lcat_walk(i64 %t14, i64 %t15, i64 1, i64 %t23)
%wb.s25 = alloca i64
store i64 %t24, i64* %wb.s25
%t26 = load i64, i64* %out.s1
ret i64 %t26
}
define i64 @ax_list_get(i64 %p0, i64 %p1) {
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
define i64 @ax_make_closure(i64 %p0, i64 %p1, i64 %p2) {
entry:
%fp.a = alloca i64
store i64 %p0, i64* %fp.a
%ncap.a = alloca i64
store i64 %p1, i64* %ncap.a
%ar.a = alloca i64
store i64 %p2, i64* %ar.a
%t0 = ashr i64 81, 1
%t1 = call i8* @malloc(i64 %t0)
%t2 = ptrtoint i8* %t1 to i64
%cell.s3 = alloca i64
store i64 %t2, i64* %cell.s3
%t4 = load i64, i64* %cell.s3
%t5 = ashr i64 11, 1
%t6 = ashr i64 1, 1
%t7 = inttoptr i64 %t4 to i8*
%t8 = getelementptr i8, i8* %t7, i64 %t6
%t9 = bitcast i8* %t8 to i64*
store i64 %t5, i64* %t9
%$stmt$8719.s10 = alloca i64
store i64 %t4, i64* %$stmt$8719.s10
%t11 = load i64, i64* %cell.s3
%t12 = load i64, i64* %fp.a
%t13 = ashr i64 17, 1
%t14 = inttoptr i64 %t11 to i8*
%t15 = getelementptr i8, i8* %t14, i64 %t13
%t16 = bitcast i8* %t15 to i64*
store i64 %t12, i64* %t16
%$stmt$8730.s17 = alloca i64
store i64 %t11, i64* %$stmt$8730.s17
%t18 = load i64, i64* %cell.s3
%t19 = load i64, i64* %ncap.a
%t20 = ashr i64 %t19, 1
%t21 = ashr i64 33, 1
%t22 = inttoptr i64 %t18 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
store i64 %t20, i64* %t24
%$stmt$8738.s25 = alloca i64
store i64 %t18, i64* %$stmt$8738.s25
%t26 = load i64, i64* %ncap.a
%t27 = icmp slt i64 %t26, 3
%t28 = zext i1 %t27 to i64
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
%res32 = alloca i64
br i1 %t31, label %then32, label %else32
then32:
%t33 = ashr i64 1, 1
store i64 %t33, i64* %res32
br label %end32
else32:
%t34 = load i64, i64* %ncap.a
%t35 = ashr i64 %t34, 1
%t36 = ashr i64 17, 1
%t37 = mul i64 %t35, %t36
%t38 = shl i64 %t37, 1
%t39 = or i64 %t38, 1
%t40 = ashr i64 %t39, 1
%t41 = call i8* @malloc(i64 %t40)
%t42 = ptrtoint i8* %t41 to i64
store i64 %t42, i64* %res32
br label %end32
end32:
%t43 = load i64, i64* %res32
%caps.s44 = alloca i64
store i64 %t43, i64* %caps.s44
%t45 = load i64, i64* %cell.s3
%t46 = load i64, i64* %caps.s44
%t47 = ashr i64 49, 1
%t48 = inttoptr i64 %t45 to i8*
%t49 = getelementptr i8, i8* %t48, i64 %t47
%t50 = bitcast i8* %t49 to i64*
store i64 %t46, i64* %t50
%$stmt$8771.s51 = alloca i64
store i64 %t45, i64* %$stmt$8771.s51
%t52 = load i64, i64* %cell.s3
%t53 = load i64, i64* %ar.a
%t54 = ashr i64 65, 1
%t55 = inttoptr i64 %t52 to i8*
%t56 = getelementptr i8, i8* %t55, i64 %t54
%t57 = bitcast i8* %t56 to i64*
store i64 %t53, i64* %t57
%$stmt$8779.s58 = alloca i64
store i64 %t52, i64* %$stmt$8779.s58
%t59 = load i64, i64* %cell.s3
ret i64 %t59
}
define i64 @ax_map_find(i64 %p0, i64 %p1) {
entry:
%m.a = alloca i64
store i64 %p0, i64* %m.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %k.a
%t1 = call i64 @ax_isstr(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
store i64 1, i64* %res3
br label %end3
else3:
%t4 = call i64 @ax_dkey_die()
store i64 %t4, i64* %res3
br label %end3
end3:
%t5 = load i64, i64* %res3
%g.s6 = alloca i64
store i64 %t5, i64* %g.s6
%t7 = load i64, i64* %m.a
%t8 = ashr i64 81, 1
%t9 = inttoptr i64 %t7 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = bitcast i8* %t10 to i64*
%t12 = load i64, i64* %t11
%idx.s13 = alloca i64
store i64 %t12, i64* %idx.s13
%t14 = load i64, i64* %idx.s13
%t15 = call i64 @ax_nn(i64 %t14)
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %m.a
%t19 = ashr i64 97, 1
%t20 = inttoptr i64 %t18 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = bitcast i8* %t21 to i64*
%t23 = load i64, i64* %t22
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%c.s26 = alloca i64
store i64 %t25, i64* %c.s26
%t27 = load i64, i64* %m.a
%t28 = load i64, i64* %idx.s13
%t29 = load i64, i64* %c.s26
%t30 = load i64, i64* %k.a
%t31 = load i64, i64* %k.a
%t32 = call i64 @ax_hash_str(i64 %t31)
%t33 = load i64, i64* %c.s26
%t34 = call i64 @ax_hmod(i64 %t32, i64 %t33)
%t35 = call i64 @ax_idx_probe(i64 %t27, i64 %t28, i64 %t29, i64 %t30, i64 %t34)
store i64 %t35, i64* %res17
br label %end17
else17:
%t36 = load i64, i64* %m.a
%t37 = ashr i64 49, 1
%t38 = inttoptr i64 %t36 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
%t41 = load i64, i64* %t40
%t42 = load i64, i64* %k.a
%t43 = load i64, i64* %m.a
%t44 = ashr i64 17, 1
%t45 = inttoptr i64 %t43 to i8*
%t46 = getelementptr i8, i8* %t45, i64 %t44
%t47 = bitcast i8* %t46 to i64*
%t48 = load i64, i64* %t47
%t49 = shl i64 %t48, 1
%t50 = or i64 %t49, 1
%t51 = call i64 @ax_mf_loop(i64 %t41, i64 %t42, i64 1, i64 %t50)
store i64 %t51, i64* %res17
br label %end17
end17:
%t52 = load i64, i64* %res17
ret i64 %t52
}
define i64 @ax_map_get(i64 %p0, i64 %p1) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
%t0 = load i64, i64* %c.a
%t1 = load i64, i64* %k.a
%t2 = call i64 @ax_map_find(i64 %t0, i64 %t1)
%i.s3 = alloca i64
store i64 %t2, i64* %i.s3
%t4 = load i64, i64* %i.s3
%t5 = icmp slt i64 %t4, 1
%t6 = zext i1 %t5 to i64
%t7 = shl i64 %t6, 1
%t8 = or i64 %t7, 1
%t9 = icmp ne i64 %t8, 1
%res10 = alloca i64
br i1 %t9, label %then10, label %else10
then10:
store i64 1, i64* %res10
br label %end10
else10:
%t11 = load i64, i64* %c.a
%t12 = ashr i64 65, 1
%t13 = inttoptr i64 %t11 to i8*
%t14 = getelementptr i8, i8* %t13, i64 %t12
%t15 = bitcast i8* %t14 to i64*
%t16 = load i64, i64* %t15
%t17 = load i64, i64* %i.s3
%t18 = ashr i64 %t17, 1
%t19 = ashr i64 17, 1
%t20 = mul i64 %t18, %t19
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = ashr i64 %t22, 1
%t24 = inttoptr i64 %t16 to i8*
%t25 = getelementptr i8, i8* %t24, i64 %t23
%t26 = bitcast i8* %t25 to i64*
%t27 = load i64, i64* %t26
store i64 %t27, i64* %res10
br label %end10
end10:
%t28 = load i64, i64* %res10
ret i64 %t28
}
define i64 @ax_max(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %a.a
%t9 = load i64, i64* %b.a
%t10 = call i64 @ax_flt(i64 %t8, i64 %t9)
%t11 = icmp ne i64 %t10, 1
%res12 = alloca i64
br i1 %t11, label %then12, label %else12
then12:
%t13 = load i64, i64* %b.a
store i64 %t13, i64* %res12
br label %end12
else12:
%t14 = load i64, i64* %a.a
store i64 %t14, i64* %res12
br label %end12
end12:
%t15 = load i64, i64* %res12
store i64 %t15, i64* %res7
br label %end7
else7:
%t16 = load i64, i64* %b.a
%t17 = and i64 %t16, 1
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = icmp ne i64 %t19, 1
%res21 = alloca i64
br i1 %t20, label %then21, label %else21
then21:
%t22 = load i64, i64* %a.a
%t23 = load i64, i64* %b.a
%t24 = call i64 @ax_itof(i64 %t23)
%t25 = call i64 @ax_flt(i64 %t22, i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %b.a
%t29 = call i64 @ax_itof(i64 %t28)
store i64 %t29, i64* %res27
br label %end27
else27:
%t30 = load i64, i64* %a.a
store i64 %t30, i64* %res27
br label %end27
end27:
%t31 = load i64, i64* %res27
store i64 %t31, i64* %res21
br label %end21
else21:
%t32 = load i64, i64* %a.a
%t33 = load i64, i64* %b.a
%t34 = icmp slt i64 %t32, %t33
%t35 = zext i1 %t34 to i64
%t36 = shl i64 %t35, 1
%t37 = or i64 %t36, 1
%t38 = icmp ne i64 %t37, 1
%res39 = alloca i64
br i1 %t38, label %then39, label %else39
then39:
%t40 = load i64, i64* %b.a
store i64 %t40, i64* %res39
br label %end39
else39:
%t41 = load i64, i64* %a.a
store i64 %t41, i64* %res39
br label %end39
end39:
%t42 = load i64, i64* %res39
store i64 %t42, i64* %res21
br label %end21
end21:
%t43 = load i64, i64* %res21
store i64 %t43, i64* %res7
br label %end7
end7:
%t44 = load i64, i64* %res7
store i64 %t44, i64* %res3
br label %end3
else3:
%t45 = load i64, i64* %b.a
%t46 = call i64 @ax_isflt(i64 %t45)
%t47 = icmp ne i64 %t46, 1
%res48 = alloca i64
br i1 %t47, label %then48, label %else48
then48:
%t49 = load i64, i64* %a.a
%t50 = and i64 %t49, 1
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = icmp ne i64 %t52, 1
%res54 = alloca i64
br i1 %t53, label %then54, label %else54
then54:
%t55 = load i64, i64* %a.a
%t56 = call i64 @ax_itof(i64 %t55)
%t57 = load i64, i64* %b.a
%t58 = call i64 @ax_flt(i64 %t56, i64 %t57)
%t59 = icmp ne i64 %t58, 1
%res60 = alloca i64
br i1 %t59, label %then60, label %else60
then60:
%t61 = load i64, i64* %b.a
store i64 %t61, i64* %res60
br label %end60
else60:
%t62 = load i64, i64* %a.a
%t63 = call i64 @ax_itof(i64 %t62)
store i64 %t63, i64* %res60
br label %end60
end60:
%t64 = load i64, i64* %res60
store i64 %t64, i64* %res54
br label %end54
else54:
%t65 = load i64, i64* %a.a
%t66 = load i64, i64* %b.a
%t67 = icmp slt i64 %t65, %t66
%t68 = zext i1 %t67 to i64
%t69 = shl i64 %t68, 1
%t70 = or i64 %t69, 1
%t71 = icmp ne i64 %t70, 1
%res72 = alloca i64
br i1 %t71, label %then72, label %else72
then72:
%t73 = load i64, i64* %b.a
store i64 %t73, i64* %res72
br label %end72
else72:
%t74 = load i64, i64* %a.a
store i64 %t74, i64* %res72
br label %end72
end72:
%t75 = load i64, i64* %res72
store i64 %t75, i64* %res54
br label %end54
end54:
%t76 = load i64, i64* %res54
store i64 %t76, i64* %res48
br label %end48
else48:
%t77 = load i64, i64* %a.a
%t78 = load i64, i64* %b.a
%t79 = icmp slt i64 %t77, %t78
%t80 = zext i1 %t79 to i64
%t81 = shl i64 %t80, 1
%t82 = or i64 %t81, 1
%t83 = icmp ne i64 %t82, 1
%res84 = alloca i64
br i1 %t83, label %then84, label %else84
then84:
%t85 = load i64, i64* %b.a
store i64 %t85, i64* %res84
br label %end84
else84:
%t86 = load i64, i64* %a.a
store i64 %t86, i64* %res84
br label %end84
end84:
%t87 = load i64, i64* %res84
store i64 %t87, i64* %res48
br label %end48
end48:
%t88 = load i64, i64* %res48
store i64 %t88, i64* %res3
br label %end3
end3:
%t89 = load i64, i64* %res3
ret i64 %t89
}
define i64 @ax_mf_loop(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%kp.a = alloca i64
store i64 %p0, i64* %kp.a
%k.a = alloca i64
store i64 %p1, i64* %k.a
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
%t8 = load i64, i64* %kp.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 17, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = ashr i64 %t14, 1
%t16 = inttoptr i64 %t8 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
%t19 = load i64, i64* %t18
%t20 = load i64, i64* %k.a
%t21 = call i64 @ax_str_eq(i64 %t19, i64 %t20)
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %i.a
store i64 %t24, i64* %res23
br label %end23
else23:
%t25 = load i64, i64* %kp.a
%t26 = load i64, i64* %k.a
%t27 = load i64, i64* %i.a
%t28 = add i64 %t27, 3
%t29 = add i64 %t28, -1
%t30 = load i64, i64* %n.a
%t31 = call i64 @ax_mf_loop(i64 %t25, i64 %t26, i64 %t29, i64 %t30)
store i64 %t31, i64* %res23
br label %end23
end23:
%t32 = load i64, i64* %res23
store i64 %t32, i64* %res7
br label %end7
else7:
%t33 = sub i64 1, 3
%t34 = add i64 %t33, 1
store i64 %t34, i64* %res7
br label %end7
end7:
%t35 = load i64, i64* %res7
ret i64 %t35
}
define i64 @ax_min(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isflt(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isflt(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %b.a
%t9 = load i64, i64* %a.a
%t10 = call i64 @ax_flt(i64 %t8, i64 %t9)
%t11 = icmp ne i64 %t10, 1
%res12 = alloca i64
br i1 %t11, label %then12, label %else12
then12:
%t13 = load i64, i64* %b.a
store i64 %t13, i64* %res12
br label %end12
else12:
%t14 = load i64, i64* %a.a
store i64 %t14, i64* %res12
br label %end12
end12:
%t15 = load i64, i64* %res12
store i64 %t15, i64* %res7
br label %end7
else7:
%t16 = load i64, i64* %b.a
%t17 = and i64 %t16, 1
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = icmp ne i64 %t19, 1
%res21 = alloca i64
br i1 %t20, label %then21, label %else21
then21:
%t22 = load i64, i64* %b.a
%t23 = call i64 @ax_itof(i64 %t22)
%t24 = load i64, i64* %a.a
%t25 = call i64 @ax_flt(i64 %t23, i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %b.a
%t29 = call i64 @ax_itof(i64 %t28)
store i64 %t29, i64* %res27
br label %end27
else27:
%t30 = load i64, i64* %a.a
store i64 %t30, i64* %res27
br label %end27
end27:
%t31 = load i64, i64* %res27
store i64 %t31, i64* %res21
br label %end21
else21:
%t32 = load i64, i64* %a.a
%t33 = load i64, i64* %b.a
%t34 = icmp slt i64 %t32, %t33
%t35 = zext i1 %t34 to i64
%t36 = shl i64 %t35, 1
%t37 = or i64 %t36, 1
%t38 = icmp ne i64 %t37, 1
%res39 = alloca i64
br i1 %t38, label %then39, label %else39
then39:
%t40 = load i64, i64* %a.a
store i64 %t40, i64* %res39
br label %end39
else39:
%t41 = load i64, i64* %b.a
store i64 %t41, i64* %res39
br label %end39
end39:
%t42 = load i64, i64* %res39
store i64 %t42, i64* %res21
br label %end21
end21:
%t43 = load i64, i64* %res21
store i64 %t43, i64* %res7
br label %end7
end7:
%t44 = load i64, i64* %res7
store i64 %t44, i64* %res3
br label %end3
else3:
%t45 = load i64, i64* %b.a
%t46 = call i64 @ax_isflt(i64 %t45)
%t47 = icmp ne i64 %t46, 1
%res48 = alloca i64
br i1 %t47, label %then48, label %else48
then48:
%t49 = load i64, i64* %a.a
%t50 = and i64 %t49, 1
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = icmp ne i64 %t52, 1
%res54 = alloca i64
br i1 %t53, label %then54, label %else54
then54:
%t55 = load i64, i64* %b.a
%t56 = load i64, i64* %a.a
%t57 = call i64 @ax_itof(i64 %t56)
%t58 = call i64 @ax_flt(i64 %t55, i64 %t57)
%t59 = icmp ne i64 %t58, 1
%res60 = alloca i64
br i1 %t59, label %then60, label %else60
then60:
%t61 = load i64, i64* %b.a
store i64 %t61, i64* %res60
br label %end60
else60:
%t62 = load i64, i64* %a.a
%t63 = call i64 @ax_itof(i64 %t62)
store i64 %t63, i64* %res60
br label %end60
end60:
%t64 = load i64, i64* %res60
store i64 %t64, i64* %res54
br label %end54
else54:
%t65 = load i64, i64* %a.a
%t66 = load i64, i64* %b.a
%t67 = icmp slt i64 %t65, %t66
%t68 = zext i1 %t67 to i64
%t69 = shl i64 %t68, 1
%t70 = or i64 %t69, 1
%t71 = icmp ne i64 %t70, 1
%res72 = alloca i64
br i1 %t71, label %then72, label %else72
then72:
%t73 = load i64, i64* %a.a
store i64 %t73, i64* %res72
br label %end72
else72:
%t74 = load i64, i64* %b.a
store i64 %t74, i64* %res72
br label %end72
end72:
%t75 = load i64, i64* %res72
store i64 %t75, i64* %res54
br label %end54
end54:
%t76 = load i64, i64* %res54
store i64 %t76, i64* %res48
br label %end48
else48:
%t77 = load i64, i64* %a.a
%t78 = load i64, i64* %b.a
%t79 = icmp slt i64 %t77, %t78
%t80 = zext i1 %t79 to i64
%t81 = shl i64 %t80, 1
%t82 = or i64 %t81, 1
%t83 = icmp ne i64 %t82, 1
%res84 = alloca i64
br i1 %t83, label %then84, label %else84
then84:
%t85 = load i64, i64* %a.a
store i64 %t85, i64* %res84
br label %end84
else84:
%t86 = load i64, i64* %b.a
store i64 %t86, i64* %res84
br label %end84
end84:
%t87 = load i64, i64* %res84
store i64 %t87, i64* %res48
br label %end48
end48:
%t88 = load i64, i64* %res48
store i64 %t88, i64* %res3
br label %end3
end3:
%t89 = load i64, i64* %res3
ret i64 %t89
}
define i64 @ax_ms_copy(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%dst.a = alloca i64
store i64 %p1, i64* %dst.a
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
%t8 = load i64, i64* %dst.a
%t9 = load i64, i64* %src.a
%t10 = load i64, i64* %i.a
%t11 = call i64 @ax_get(i64 %t9, i64 %t10)
%t12 = call i64 @ax_push(i64 %t8, i64 %t11)
%p.s13 = alloca i64
store i64 %t12, i64* %p.s13
%t14 = load i64, i64* %src.a
%t15 = load i64, i64* %p.s13
%t16 = load i64, i64* %i.a
%t17 = add i64 %t16, 3
%t18 = add i64 %t17, -1
%t19 = load i64, i64* %n.a
%t20 = call i64 @ax_ms_copy(i64 %t14, i64 %t15, i64 %t18, i64 %t19)
store i64 %t20, i64* %res7
br label %end7
else7:
%t21 = load i64, i64* %dst.a
store i64 %t21, i64* %res7
br label %end7
end7:
%t22 = load i64, i64* %res7
ret i64 %t22
}
define i64 @ax_ms_extend(i64 %p0, i64 %p1) {
entry:
%trace.a = alloca i64
store i64 %p0, i64* %trace.a
%w.a = alloca i64
store i64 %p1, i64* %w.a
%t0 = load i64, i64* %w.a
%t1 = call i64 @ax_ms_rgchk(i64 %t0)
%rc.s2 = alloca i64
store i64 %t1, i64* %rc.s2
%t3 = load i64, i64* %trace.a
%t4 = call i64 @ax_list()
%t5 = load i64, i64* %trace.a
%t6 = ashr i64 17, 1
%t7 = inttoptr i64 %t5 to i8*
%t8 = getelementptr i8, i8* %t7, i64 %t6
%t9 = bitcast i8* %t8 to i64*
%t10 = load i64, i64* %t9
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = call i64 @ax_ms_copy(i64 %t3, i64 %t4, i64 1, i64 %t12)
%base.s14 = alloca i64
store i64 %t13, i64* %base.s14
%t15 = load i64, i64* %base.s14
%t16 = load i64, i64* %w.a
%t17 = call i64 @ax_push(i64 %t15, i64 %t16)
ret i64 %t17
}
define i64 @ax_ms_frame(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%bodyp.a = alloca i64
store i64 %p0, i64* %bodyp.a
%clausep.a = alloca i64
store i64 %p1, i64* %clausep.a
%capsp.a = alloca i64
store i64 %p2, i64* %capsp.a
%nc.a = alloca i64
store i64 %p3, i64* %nc.a
%t0 = ashr i64 209, 1
%t1 = call i8* @malloc(i64 %t0)
%t2 = ptrtoint i8* %t1 to i64
%f.s3 = alloca i64
store i64 %t2, i64* %f.s3
%t4 = load i64, i64* %f.s3
%t5 = load i64, i64* %bodyp.a
%t6 = ashr i64 1, 1
%t7 = inttoptr i64 %t4 to i8*
%t8 = getelementptr i8, i8* %t7, i64 %t6
%t9 = bitcast i8* %t8 to i64*
store i64 %t5, i64* %t9
%a.s10 = alloca i64
store i64 %t4, i64* %a.s10
%t11 = load i64, i64* %f.s3
%t12 = load i64, i64* %clausep.a
%t13 = ashr i64 17, 1
%t14 = inttoptr i64 %t11 to i8*
%t15 = getelementptr i8, i8* %t14, i64 %t13
%t16 = bitcast i8* %t15 to i64*
store i64 %t12, i64* %t16
%$stmt$16113.s17 = alloca i64
store i64 %t11, i64* %$stmt$16113.s17
%t18 = load i64, i64* %f.s3
%t19 = call i64 @ax_list()
%t20 = ashr i64 33, 1
%t21 = inttoptr i64 %t18 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
store i64 %t19, i64* %t23
%$stmt$16121.s24 = alloca i64
store i64 %t18, i64* %$stmt$16121.s24
%t25 = load i64, i64* %f.s3
%t26 = ashr i64 1, 1
%t27 = ashr i64 49, 1
%t28 = inttoptr i64 %t25 to i8*
%t29 = getelementptr i8, i8* %t28, i64 %t27
%t30 = bitcast i8* %t29 to i64*
store i64 %t26, i64* %t30
%$stmt$16131.s31 = alloca i64
store i64 %t25, i64* %$stmt$16131.s31
%t32 = load i64, i64* %f.s3
%t33 = ashr i64 1, 1
%t34 = ashr i64 65, 1
%t35 = inttoptr i64 %t32 to i8*
%t36 = getelementptr i8, i8* %t35, i64 %t34
%t37 = bitcast i8* %t36 to i64*
store i64 %t33, i64* %t37
%$stmt$16142.s38 = alloca i64
store i64 %t32, i64* %$stmt$16142.s38
%t39 = load i64, i64* %f.s3
%t40 = load i64, i64* %capsp.a
%t41 = ashr i64 81, 1
%t42 = inttoptr i64 %t39 to i8*
%t43 = getelementptr i8, i8* %t42, i64 %t41
%t44 = bitcast i8* %t43 to i64*
store i64 %t40, i64* %t44
%$stmt$16153.s45 = alloca i64
store i64 %t39, i64* %$stmt$16153.s45
%t46 = load i64, i64* %f.s3
%t47 = load i64, i64* %nc.a
%t48 = ashr i64 97, 1
%t49 = inttoptr i64 %t46 to i8*
%t50 = getelementptr i8, i8* %t49, i64 %t48
%t51 = bitcast i8* %t50 to i64*
store i64 %t47, i64* %t51
%$stmt$16161.s52 = alloca i64
store i64 %t46, i64* %$stmt$16161.s52
%t53 = load i64, i64* %f.s3
%t54 = ashr i64 1, 1
%t55 = ashr i64 161, 1
%t56 = inttoptr i64 %t53 to i8*
%t57 = getelementptr i8, i8* %t56, i64 %t55
%t58 = bitcast i8* %t57 to i64*
store i64 %t54, i64* %t58
%$stmt$16169.s59 = alloca i64
store i64 %t53, i64* %$stmt$16169.s59
%t60 = load i64, i64* %f.s3
%t61 = ashr i64 1, 1
%t62 = ashr i64 177, 1
%t63 = inttoptr i64 %t60 to i8*
%t64 = getelementptr i8, i8* %t63, i64 %t62
%t65 = bitcast i8* %t64 to i64*
store i64 %t61, i64* %t65
%$stmt$16180.s66 = alloca i64
store i64 %t60, i64* %$stmt$16180.s66
%t67 = load i64, i64* %f.s3
%t68 = ashr i64 1, 1
%t69 = ashr i64 193, 1
%t70 = inttoptr i64 %t67 to i8*
%t71 = getelementptr i8, i8* %t70, i64 %t69
%t72 = bitcast i8* %t71 to i64*
store i64 %t68, i64* %t72
%$stmt$16191.s73 = alloca i64
store i64 %t67, i64* %$stmt$16191.s73
%t74 = load i64, i64* %f.s3
ret i64 %t74
}
define i64 @ax_ms_frontier(i64 %p0) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%t0 = load i64, i64* %frame.a
%t1 = ashr i64 65, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
ret i64 %t5
}
define i64 @ax_ms_frop(i64 %p0) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%t0 = load i64, i64* %frame.a
%t1 = ashr i64 145, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
ret i64 %t7
}
define i64 @ax_ms_perform(i64 %p0) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%t0 = load i64, i64* %frame.a
%t1 = ashr i64 1, 1
%t2 = ashr i64 1, 1
%t3 = ashr i64 1, 1
%t4 = call i64 @ax_ms_perform_op(i64 %t0, i64 1, i64 %t1, i64 %t2, i64 %t3)
ret i64 %t4
}
define i64 @ax_ms_perform_op(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%opid.a = alloca i64
store i64 %p1, i64* %opid.a
%a0.a = alloca i64
store i64 %p2, i64* %a0.a
%a1.a = alloca i64
store i64 %p3, i64* %a1.a
%a2.a = alloca i64
store i64 %p4, i64* %a2.a
%t0 = load i64, i64* %frame.a
%t1 = ashr i64 49, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%cur.s8 = alloca i64
store i64 %t7, i64* %cur.s8
%t9 = load i64, i64* %frame.a
%t10 = ashr i64 33, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%trace.s15 = alloca i64
store i64 %t14, i64* %trace.s15
%t16 = load i64, i64* %cur.s8
%t17 = load i64, i64* %trace.s15
%t18 = ashr i64 17, 1
%t19 = inttoptr i64 %t17 to i8*
%t20 = getelementptr i8, i8* %t19, i64 %t18
%t21 = bitcast i8* %t20 to i64*
%t22 = load i64, i64* %t21
%t23 = shl i64 %t22, 1
%t24 = or i64 %t23, 1
%t25 = icmp slt i64 %t16, %t24
%t26 = zext i1 %t25 to i64
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = icmp ne i64 %t28, 1
%res30 = alloca i64
br i1 %t29, label %then30, label %else30
then30:
%t31 = load i64, i64* %trace.s15
%t32 = load i64, i64* %cur.s8
%t33 = call i64 @ax_get(i64 %t31, i64 %t32)
%v.s34 = alloca i64
store i64 %t33, i64* %v.s34
%t35 = load i64, i64* %frame.a
%t36 = load i64, i64* %cur.s8
%t37 = add i64 %t36, 3
%t38 = add i64 %t37, -1
%t39 = ashr i64 %t38, 1
%t40 = ashr i64 49, 1
%t41 = inttoptr i64 %t35 to i8*
%t42 = getelementptr i8, i8* %t41, i64 %t40
%t43 = bitcast i8* %t42 to i64*
store i64 %t39, i64* %t43
%$stmt$16839.s44 = alloca i64
store i64 %t35, i64* %$stmt$16839.s44
%t45 = load i64, i64* %v.s34
store i64 %t45, i64* %res30
br label %end30
else30:
%t46 = load i64, i64* %frame.a
%t47 = ashr i64 65, 1
%t48 = inttoptr i64 %t46 to i8*
%t49 = getelementptr i8, i8* %t48, i64 %t47
%t50 = bitcast i8* %t49 to i64*
%t51 = load i64, i64* %t50
%t52 = shl i64 %t51, 1
%t53 = or i64 %t52, 1
%t54 = icmp ne i64 %t53, 1
%res55 = alloca i64
br i1 %t54, label %then55, label %else55
then55:
store i64 3, i64* %res55
br label %end55
else55:
%t56 = load i64, i64* %a0.a
%t57 = call i64 @ax_ms_rgchk(i64 %t56)
%c0.s58 = alloca i64
store i64 %t57, i64* %c0.s58
%t59 = load i64, i64* %a1.a
%t60 = call i64 @ax_ms_rgchk(i64 %t59)
%c1.s61 = alloca i64
store i64 %t60, i64* %c1.s61
%t62 = load i64, i64* %a2.a
%t63 = call i64 @ax_ms_rgchk(i64 %t62)
%c2.s64 = alloca i64
store i64 %t63, i64* %c2.s64
%t65 = load i64, i64* %frame.a
%t66 = ashr i64 3, 1
%t67 = ashr i64 65, 1
%t68 = inttoptr i64 %t65 to i8*
%t69 = getelementptr i8, i8* %t68, i64 %t67
%t70 = bitcast i8* %t69 to i64*
store i64 %t66, i64* %t70
%$stmt$16892.s71 = alloca i64
store i64 %t65, i64* %$stmt$16892.s71
%t72 = load i64, i64* %frame.a
%t73 = load i64, i64* %opid.a
%t74 = ashr i64 %t73, 1
%t75 = ashr i64 145, 1
%t76 = inttoptr i64 %t72 to i8*
%t77 = getelementptr i8, i8* %t76, i64 %t75
%t78 = bitcast i8* %t77 to i64*
store i64 %t74, i64* %t78
%$stmt$16903.s79 = alloca i64
store i64 %t72, i64* %$stmt$16903.s79
%t80 = load i64, i64* %frame.a
%t81 = load i64, i64* %a0.a
%t82 = ashr i64 161, 1
%t83 = inttoptr i64 %t80 to i8*
%t84 = getelementptr i8, i8* %t83, i64 %t82
%t85 = bitcast i8* %t84 to i64*
store i64 %t81, i64* %t85
%$stmt$16914.s86 = alloca i64
store i64 %t80, i64* %$stmt$16914.s86
%t87 = load i64, i64* %frame.a
%t88 = load i64, i64* %a1.a
%t89 = ashr i64 177, 1
%t90 = inttoptr i64 %t87 to i8*
%t91 = getelementptr i8, i8* %t90, i64 %t89
%t92 = bitcast i8* %t91 to i64*
store i64 %t88, i64* %t92
%$stmt$16922.s93 = alloca i64
store i64 %t87, i64* %$stmt$16922.s93
%t94 = load i64, i64* %frame.a
%t95 = load i64, i64* %a2.a
%t96 = ashr i64 193, 1
%t97 = inttoptr i64 %t94 to i8*
%t98 = getelementptr i8, i8* %t97, i64 %t96
%t99 = bitcast i8* %t98 to i64*
store i64 %t95, i64* %t99
%$stmt$16930.s100 = alloca i64
store i64 %t94, i64* %$stmt$16930.s100
store i64 3, i64* %res55
br label %end55
end55:
%t101 = load i64, i64* %res55
store i64 %t101, i64* %res30
br label %end30
end30:
%t102 = load i64, i64* %res30
ret i64 %t102
}
define i64 @ax_ms_resume(i64 %p0, i64 %p1) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%w.a = alloca i64
store i64 %p1, i64* %w.a
%t0 = load i64, i64* %frame.a
%t1 = load i64, i64* %frame.a
%t2 = ashr i64 33, 1
%t3 = inttoptr i64 %t1 to i8*
%t4 = getelementptr i8, i8* %t3, i64 %t2
%t5 = bitcast i8* %t4 to i64*
%t6 = load i64, i64* %t5
%t7 = load i64, i64* %w.a
%t8 = call i64 @ax_ms_extend(i64 %t6, i64 %t7)
%t9 = call i64 @ax_ms_run(i64 %t0, i64 %t8)
ret i64 %t9
}
define i64 @ax_ms_rgchk(i64 %p0) {
entry:
%w.a = alloca i64
store i64 %p0, i64* %w.a
%t0 = load i64, i64* %w.a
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
%t6 = load i64, i64* %w.a
%t7 = call i64 @ax_nn(i64 %t6)
%t8 = icmp ne i64 %t7, 1
%res9 = alloca i64
br i1 %t8, label %then9, label %else9
then9:
%t10 = load i64, i64* %w.a
%t11 = call i64 @ax_region_owner(i64 %t10)
%t12 = call i64 @ax_nn(i64 %t11)
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
%t15 = call i64 @ax_rgn_cross_die()
store i64 %t15, i64* %res14
br label %end14
else14:
store i64 1, i64* %res14
br label %end14
end14:
%t16 = load i64, i64* %res14
store i64 %t16, i64* %res9
br label %end9
else9:
store i64 1, i64* %res9
br label %end9
end9:
%t17 = load i64, i64* %res9
store i64 %t17, i64* %res5
br label %end5
end5:
%t18 = load i64, i64* %res5
ret i64 %t18
}
define i64 @ax_ms_run(i64 %p0, i64 %p1) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%trace.a = alloca i64
store i64 %p1, i64* %trace.a
%t0 = load i64, i64* %frame.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%st.s6 = alloca i64
store i64 %t5, i64* %st.s6
%t7 = load i64, i64* %frame.a
%t8 = ashr i64 49, 1
%t9 = inttoptr i64 %t7 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = bitcast i8* %t10 to i64*
%t12 = load i64, i64* %t11
%sc.s13 = alloca i64
store i64 %t12, i64* %sc.s13
%t14 = load i64, i64* %frame.a
%t15 = load i64, i64* %trace.a
%t16 = ashr i64 33, 1
%t17 = inttoptr i64 %t14 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
store i64 %t15, i64* %t19
%$stmt$16669.s20 = alloca i64
store i64 %t14, i64* %$stmt$16669.s20
%t21 = load i64, i64* %frame.a
%t22 = ashr i64 1, 1
%t23 = ashr i64 49, 1
%t24 = inttoptr i64 %t21 to i8*
%t25 = getelementptr i8, i8* %t24, i64 %t23
%t26 = bitcast i8* %t25 to i64*
store i64 %t22, i64* %t26
%$stmt$16677.s27 = alloca i64
store i64 %t21, i64* %$stmt$16677.s27
%t28 = load i64, i64* %frame.a
%t29 = ashr i64 1, 1
%t30 = ashr i64 65, 1
%t31 = inttoptr i64 %t28 to i8*
%t32 = getelementptr i8, i8* %t31, i64 %t30
%t33 = bitcast i8* %t32 to i64*
store i64 %t29, i64* %t33
%$stmt$16688.s34 = alloca i64
store i64 %t28, i64* %$stmt$16688.s34
%t35 = load i64, i64* %frame.a
%t36 = ashr i64 1, 1
%t37 = inttoptr i64 %t35 to i8*
%t38 = getelementptr i8, i8* %t37, i64 %t36
%t39 = bitcast i8* %t38 to i64*
%t40 = load i64, i64* %t39
%t41 = load i64, i64* %frame.a
%t42 = inttoptr i64 %t40 to i64 (i64, i64, i64)*
%t43 = call i64 %t42(i64 %t41, i64 1, i64 1)
%v.s44 = alloca i64
store i64 %t43, i64* %v.s44
%t45 = load i64, i64* %frame.a
%t46 = ashr i64 65, 1
%t47 = inttoptr i64 %t45 to i8*
%t48 = getelementptr i8, i8* %t47, i64 %t46
%t49 = bitcast i8* %t48 to i64*
%t50 = load i64, i64* %t49
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = icmp ne i64 %t52, 1
%res54 = alloca i64
br i1 %t53, label %then54, label %else54
then54:
%t55 = load i64, i64* %frame.a
%t56 = ashr i64 17, 1
%t57 = inttoptr i64 %t55 to i8*
%t58 = getelementptr i8, i8* %t57, i64 %t56
%t59 = bitcast i8* %t58 to i64*
%t60 = load i64, i64* %t59
%t61 = load i64, i64* %frame.a
%t62 = inttoptr i64 %t60 to i64 (i64, i64, i64)*
%t63 = call i64 %t62(i64 %t61, i64 1, i64 1)
store i64 %t63, i64* %res54
br label %end54
else54:
%t64 = load i64, i64* %v.s44
store i64 %t64, i64* %res54
br label %end54
end54:
%t65 = load i64, i64* %res54
%r.s66 = alloca i64
store i64 %t65, i64* %r.s66
%t67 = load i64, i64* %frame.a
%t68 = load i64, i64* %st.s6
%t69 = ashr i64 33, 1
%t70 = inttoptr i64 %t67 to i8*
%t71 = getelementptr i8, i8* %t70, i64 %t69
%t72 = bitcast i8* %t71 to i64*
store i64 %t68, i64* %t72
%$stmt$16751.s73 = alloca i64
store i64 %t67, i64* %$stmt$16751.s73
%t74 = load i64, i64* %frame.a
%t75 = load i64, i64* %sc.s13
%t76 = ashr i64 49, 1
%t77 = inttoptr i64 %t74 to i8*
%t78 = getelementptr i8, i8* %t77, i64 %t76
%t79 = bitcast i8* %t78 to i64*
store i64 %t75, i64* %t79
%$stmt$16759.s80 = alloca i64
store i64 %t74, i64* %$stmt$16759.s80
%t81 = load i64, i64* %r.s66
ret i64 %t81
}
define i64 @ax_ms_start(i64 %p0) {
entry:
%frame.a = alloca i64
store i64 %p0, i64* %frame.a
%t0 = load i64, i64* %frame.a
%t1 = load i64, i64* %frame.a
%t2 = ashr i64 33, 1
%t3 = inttoptr i64 %t1 to i8*
%t4 = getelementptr i8, i8* %t3, i64 %t2
%t5 = bitcast i8* %t4 to i64*
%t6 = load i64, i64* %t5
%t7 = call i64 @ax_ms_run(i64 %t0, i64 %t6)
ret i64 %t7
}
define i64 @ax_name_is_tuple(i64 %p0) {
entry:
%name.a = alloca i64
store i64 %p0, i64* %name.a
%t0 = load i64, i64* %name.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = icmp slt i64 %t7, 13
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
%t14 = load i64, i64* %name.a
%t15 = ashr i64 33, 1
%t16 = inttoptr i64 %t14 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
%t19 = load i64, i64* %t18
%p.s20 = alloca i64
store i64 %t19, i64* %p.s20
%t21 = load i64, i64* %p.s20
%t22 = ashr i64 1, 1
%t23 = inttoptr i64 %t21 to i8*
%t24 = getelementptr i8, i8* %t23, i64 %t22
%t25 = load i8, i8* %t24
%t26 = zext i8 %t25 to i64
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = sub i64 %t28, 73
%t30 = add i64 %t29, 1
%t31 = icmp ne i64 %t30, 1
%res32 = alloca i64
br i1 %t31, label %then32, label %else32
then32:
store i64 1, i64* %res32
br label %end32
else32:
%t33 = load i64, i64* %p.s20
%t34 = ashr i64 3, 1
%t35 = inttoptr i64 %t33 to i8*
%t36 = getelementptr i8, i8* %t35, i64 %t34
%t37 = load i8, i8* %t36
%t38 = zext i8 %t37 to i64
%t39 = shl i64 %t38, 1
%t40 = or i64 %t39, 1
%t41 = sub i64 %t40, 233
%t42 = add i64 %t41, 1
%t43 = icmp ne i64 %t42, 1
%res44 = alloca i64
br i1 %t43, label %then44, label %else44
then44:
store i64 1, i64* %res44
br label %end44
else44:
%t45 = load i64, i64* %p.s20
%t46 = ashr i64 5, 1
%t47 = inttoptr i64 %t45 to i8*
%t48 = getelementptr i8, i8* %t47, i64 %t46
%t49 = load i8, i8* %t48
%t50 = zext i8 %t49 to i64
%t51 = shl i64 %t50, 1
%t52 = or i64 %t51, 1
%t53 = sub i64 %t52, 235
%t54 = add i64 %t53, 1
%t55 = icmp ne i64 %t54, 1
%res56 = alloca i64
br i1 %t55, label %then56, label %else56
then56:
store i64 1, i64* %res56
br label %end56
else56:
%t57 = load i64, i64* %p.s20
%t58 = ashr i64 7, 1
%t59 = inttoptr i64 %t57 to i8*
%t60 = getelementptr i8, i8* %t59, i64 %t58
%t61 = load i8, i8* %t60
%t62 = zext i8 %t61 to i64
%t63 = shl i64 %t62, 1
%t64 = or i64 %t63, 1
%t65 = sub i64 %t64, 225
%t66 = add i64 %t65, 1
%t67 = icmp ne i64 %t66, 1
%res68 = alloca i64
br i1 %t67, label %then68, label %else68
then68:
store i64 1, i64* %res68
br label %end68
else68:
%t69 = load i64, i64* %p.s20
%t70 = ashr i64 9, 1
%t71 = inttoptr i64 %t69 to i8*
%t72 = getelementptr i8, i8* %t71, i64 %t70
%t73 = load i8, i8* %t72
%t74 = zext i8 %t73 to i64
%t75 = shl i64 %t74, 1
%t76 = or i64 %t75, 1
%t77 = sub i64 %t76, 217
%t78 = add i64 %t77, 1
%t79 = icmp ne i64 %t78, 1
%res80 = alloca i64
br i1 %t79, label %then80, label %else80
then80:
store i64 1, i64* %res80
br label %end80
else80:
%t81 = load i64, i64* %p.s20
%t82 = ashr i64 11, 1
%t83 = inttoptr i64 %t81 to i8*
%t84 = getelementptr i8, i8* %t83, i64 %t82
%t85 = load i8, i8* %t84
%t86 = zext i8 %t85 to i64
%t87 = shl i64 %t86, 1
%t88 = or i64 %t87, 1
%t89 = sub i64 %t88, 203
%t90 = add i64 %t89, 1
%t91 = icmp ne i64 %t90, 1
%res92 = alloca i64
br i1 %t91, label %then92, label %else92
then92:
store i64 1, i64* %res92
br label %end92
else92:
store i64 3, i64* %res92
br label %end92
end92:
%t93 = load i64, i64* %res92
store i64 %t93, i64* %res80
br label %end80
end80:
%t94 = load i64, i64* %res80
store i64 %t94, i64* %res68
br label %end68
end68:
%t95 = load i64, i64* %res68
store i64 %t95, i64* %res56
br label %end56
end56:
%t96 = load i64, i64* %res56
store i64 %t96, i64* %res44
br label %end44
end44:
%t97 = load i64, i64* %res44
store i64 %t97, i64* %res32
br label %end32
end32:
%t98 = load i64, i64* %res32
store i64 %t98, i64* %res13
br label %end13
end13:
%t99 = load i64, i64* %res13
ret i64 %t99
}
define i64 @ax_ndigits(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = icmp slt i64 %t0, 21
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
store i64 3, i64* %res6
br label %end6
else6:
%t7 = load i64, i64* %v.a
%t8 = ashr i64 %t7, 1
%t9 = ashr i64 21, 1
%t10 = sdiv i64 %t8, %t9
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = call i64 @ax_ndigits(i64 %t12)
%t14 = add i64 3, %t13
%t15 = add i64 %t14, -1
store i64 %t15, i64* %res6
br label %end6
end6:
%t16 = load i64, i64* %res6
ret i64 %t16
}
define i64 @ax_ne(i64 %p0, i64 %p1) {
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
define i64 @ax_nn(i64 %p0) {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%t0 = ashr i64 1, 1
%t1 = load i64, i64* %p.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
store i64 3, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t8 = load i64, i64* %res7
ret i64 %t8
}
define i64 @ax_ord(i64 %p0) {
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
define i64 @ax_ord_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 34472714777426113, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 54147376348159681, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 18257245636688509, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 62734675474792643, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 61012914924477675, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 61995854990461675, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 59334916424394975, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 62558201207900893, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 58226643542132965, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 57492098305675841, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 64810484811622635, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 18257248088680139, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 27690490141377105, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 340943467, i64 9)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%m.s29 = alloca i64
store i64 %t28, i64* %m.s29
%t30 = load i64, i64* %m.s29
%t31 = call i64 @ax_print(i64 %t30)
%p.s32 = alloca i64
store i64 %t31, i64* %p.s32
%t33 = ashr i64 3, 1
%t34 = trunc i64 %t33 to i32
call void @exit(i32 %t34)
unreachable
sxd35:
ret i64 1
}
define i64 @ax_ord_ge(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %b.a
%t1 = load i64, i64* %a.a
%t2 = call i64 @ax_ord_le(i64 %t0, i64 %t1)
ret i64 %t2
}
define i64 @ax_ord_gt(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %b.a
%t1 = load i64, i64* %a.a
%t2 = call i64 @ax_ord_lt(i64 %t0, i64 %t1)
ret i64 %t2
}
define i64 @ax_ord_le(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = call i64 @ax_fix2(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %a.a
%t6 = load i64, i64* %b.a
%t7 = icmp sle i64 %t5, %t6
%t8 = zext i1 %t7 to i64
%t9 = shl i64 %t8, 1
%t10 = or i64 %t9, 1
store i64 %t10, i64* %res4
br label %end4
else4:
%t11 = load i64, i64* %a.a
%t12 = load i64, i64* %b.a
%t13 = call i64 @ax_cpd2(i64 %t11, i64 %t12)
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
%t16 = call i64 @ax_ord_die()
store i64 %t16, i64* %res15
br label %end15
else15:
%t17 = load i64, i64* %a.a
%t18 = call i64 @ax_isflt(i64 %t17)
%t19 = icmp ne i64 %t18, 1
%res20 = alloca i64
br i1 %t19, label %then20, label %else20
then20:
%t21 = load i64, i64* %b.a
%t22 = call i64 @ax_isflt(i64 %t21)
%t23 = icmp ne i64 %t22, 1
%res24 = alloca i64
br i1 %t23, label %then24, label %else24
then24:
%t25 = load i64, i64* %a.a
%t26 = load i64, i64* %b.a
%t27 = call i64 @ax_fle(i64 %t25, i64 %t26)
store i64 %t27, i64* %res24
br label %end24
else24:
%t28 = load i64, i64* %b.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = load i64, i64* %b.a
%t36 = call i64 @ax_itof(i64 %t35)
%t37 = call i64 @ax_fle(i64 %t34, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = load i64, i64* %a.a
%t39 = load i64, i64* %b.a
%t40 = icmp sle i64 %t38, %t39
%t41 = zext i1 %t40 to i64
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
store i64 %t43, i64* %res33
br label %end33
end33:
%t44 = load i64, i64* %res33
store i64 %t44, i64* %res24
br label %end24
end24:
%t45 = load i64, i64* %res24
store i64 %t45, i64* %res20
br label %end20
else20:
%t46 = load i64, i64* %b.a
%t47 = call i64 @ax_isflt(i64 %t46)
%t48 = icmp ne i64 %t47, 1
%res49 = alloca i64
br i1 %t48, label %then49, label %else49
then49:
%t50 = load i64, i64* %a.a
%t51 = and i64 %t50, 1
%t52 = shl i64 %t51, 1
%t53 = or i64 %t52, 1
%t54 = icmp ne i64 %t53, 1
%res55 = alloca i64
br i1 %t54, label %then55, label %else55
then55:
%t56 = load i64, i64* %a.a
%t57 = call i64 @ax_itof(i64 %t56)
%t58 = load i64, i64* %b.a
%t59 = call i64 @ax_fle(i64 %t57, i64 %t58)
store i64 %t59, i64* %res55
br label %end55
else55:
%t60 = load i64, i64* %a.a
%t61 = load i64, i64* %b.a
%t62 = icmp sle i64 %t60, %t61
%t63 = zext i1 %t62 to i64
%t64 = shl i64 %t63, 1
%t65 = or i64 %t64, 1
store i64 %t65, i64* %res55
br label %end55
end55:
%t66 = load i64, i64* %res55
store i64 %t66, i64* %res49
br label %end49
else49:
%t67 = load i64, i64* %a.a
%t68 = load i64, i64* %b.a
%t69 = call i64 @ax_str2(i64 %t67, i64 %t68)
%t70 = icmp ne i64 %t69, 1
%res71 = alloca i64
br i1 %t70, label %then71, label %else71
then71:
%t72 = load i64, i64* %b.a
%t73 = load i64, i64* %a.a
%t74 = call i64 @ax_key_less(i64 %t72, i64 %t73)
%t75 = icmp ne i64 %t74, 1
%res76 = alloca i64
br i1 %t75, label %then76, label %else76
then76:
store i64 1, i64* %res76
br label %end76
else76:
store i64 3, i64* %res76
br label %end76
end76:
%t77 = load i64, i64* %res76
store i64 %t77, i64* %res71
br label %end71
else71:
%t78 = load i64, i64* %a.a
%t79 = load i64, i64* %b.a
%t80 = icmp sle i64 %t78, %t79
%t81 = zext i1 %t80 to i64
%t82 = shl i64 %t81, 1
%t83 = or i64 %t82, 1
store i64 %t83, i64* %res71
br label %end71
end71:
%t84 = load i64, i64* %res71
store i64 %t84, i64* %res49
br label %end49
end49:
%t85 = load i64, i64* %res49
store i64 %t85, i64* %res20
br label %end20
end20:
%t86 = load i64, i64* %res20
store i64 %t86, i64* %res15
br label %end15
end15:
%t87 = load i64, i64* %res15
store i64 %t87, i64* %res4
br label %end4
end4:
%t88 = load i64, i64* %res4
ret i64 %t88
}
define i64 @ax_ord_lt(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = load i64, i64* %b.a
%t2 = call i64 @ax_fix2(i64 %t0, i64 %t1)
%t3 = icmp ne i64 %t2, 1
%res4 = alloca i64
br i1 %t3, label %then4, label %else4
then4:
%t5 = load i64, i64* %a.a
%t6 = load i64, i64* %b.a
%t7 = icmp slt i64 %t5, %t6
%t8 = zext i1 %t7 to i64
%t9 = shl i64 %t8, 1
%t10 = or i64 %t9, 1
store i64 %t10, i64* %res4
br label %end4
else4:
%t11 = load i64, i64* %a.a
%t12 = load i64, i64* %b.a
%t13 = call i64 @ax_cpd2(i64 %t11, i64 %t12)
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
%t16 = call i64 @ax_ord_die()
store i64 %t16, i64* %res15
br label %end15
else15:
%t17 = load i64, i64* %a.a
%t18 = call i64 @ax_isflt(i64 %t17)
%t19 = icmp ne i64 %t18, 1
%res20 = alloca i64
br i1 %t19, label %then20, label %else20
then20:
%t21 = load i64, i64* %b.a
%t22 = call i64 @ax_isflt(i64 %t21)
%t23 = icmp ne i64 %t22, 1
%res24 = alloca i64
br i1 %t23, label %then24, label %else24
then24:
%t25 = load i64, i64* %a.a
%t26 = load i64, i64* %b.a
%t27 = call i64 @ax_flt(i64 %t25, i64 %t26)
store i64 %t27, i64* %res24
br label %end24
else24:
%t28 = load i64, i64* %b.a
%t29 = and i64 %t28, 1
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %a.a
%t35 = load i64, i64* %b.a
%t36 = call i64 @ax_itof(i64 %t35)
%t37 = call i64 @ax_flt(i64 %t34, i64 %t36)
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = load i64, i64* %a.a
%t39 = load i64, i64* %b.a
%t40 = icmp slt i64 %t38, %t39
%t41 = zext i1 %t40 to i64
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
store i64 %t43, i64* %res33
br label %end33
end33:
%t44 = load i64, i64* %res33
store i64 %t44, i64* %res24
br label %end24
end24:
%t45 = load i64, i64* %res24
store i64 %t45, i64* %res20
br label %end20
else20:
%t46 = load i64, i64* %b.a
%t47 = call i64 @ax_isflt(i64 %t46)
%t48 = icmp ne i64 %t47, 1
%res49 = alloca i64
br i1 %t48, label %then49, label %else49
then49:
%t50 = load i64, i64* %a.a
%t51 = and i64 %t50, 1
%t52 = shl i64 %t51, 1
%t53 = or i64 %t52, 1
%t54 = icmp ne i64 %t53, 1
%res55 = alloca i64
br i1 %t54, label %then55, label %else55
then55:
%t56 = load i64, i64* %a.a
%t57 = call i64 @ax_itof(i64 %t56)
%t58 = load i64, i64* %b.a
%t59 = call i64 @ax_flt(i64 %t57, i64 %t58)
store i64 %t59, i64* %res55
br label %end55
else55:
%t60 = load i64, i64* %a.a
%t61 = load i64, i64* %b.a
%t62 = icmp slt i64 %t60, %t61
%t63 = zext i1 %t62 to i64
%t64 = shl i64 %t63, 1
%t65 = or i64 %t64, 1
store i64 %t65, i64* %res55
br label %end55
end55:
%t66 = load i64, i64* %res55
store i64 %t66, i64* %res49
br label %end49
else49:
%t67 = load i64, i64* %a.a
%t68 = load i64, i64* %b.a
%t69 = call i64 @ax_str2(i64 %t67, i64 %t68)
%t70 = icmp ne i64 %t69, 1
%res71 = alloca i64
br i1 %t70, label %then71, label %else71
then71:
%t72 = load i64, i64* %a.a
%t73 = load i64, i64* %b.a
%t74 = call i64 @ax_key_less(i64 %t72, i64 %t73)
store i64 %t74, i64* %res71
br label %end71
else71:
%t75 = load i64, i64* %a.a
%t76 = load i64, i64* %b.a
%t77 = icmp slt i64 %t75, %t76
%t78 = zext i1 %t77 to i64
%t79 = shl i64 %t78, 1
%t80 = or i64 %t79, 1
store i64 %t80, i64* %res71
br label %end71
end71:
%t81 = load i64, i64* %res71
store i64 %t81, i64* %res49
br label %end49
end49:
%t82 = load i64, i64* %res49
store i64 %t82, i64* %res20
br label %end20
end20:
%t83 = load i64, i64* %res20
store i64 %t83, i64* %res15
br label %end15
end15:
%t84 = load i64, i64* %res15
store i64 %t84, i64* %res4
br label %end4
end4:
%t85 = load i64, i64* %res4
ret i64 %t85
}
define i64 @ax_print(i64 %p0) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%t0 = load i64, i64* %s.a
%t1 = ashr i64 33, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = load i64, i64* %s.a
%t7 = ashr i64 17, 1
%t8 = inttoptr i64 %t6 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = inttoptr i64 %t5 to i8*
%t15 = ashr i64 %t13, 1
%t16 = call i64 @write(i32 1, i8* %t14, i64 %t15)
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%$stmt$11188.s19 = alloca i64
store i64 %t18, i64* %$stmt$11188.s19
%t20 = load i64, i64* %s.a
ret i64 %t20
}
define i64 @ax_ptreq(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = shl i64 %t0, 1
%t2 = or i64 %t1, 1
%t3 = load i64, i64* %b.a
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = sub i64 %t2, %t5
%t7 = add i64 %t6, 1
%t8 = icmp ne i64 %t7, 1
%res9 = alloca i64
br i1 %t8, label %then9, label %else9
then9:
store i64 1, i64* %res9
br label %end9
else9:
store i64 3, i64* %res9
br label %end9
end9:
%t10 = load i64, i64* %res9
ret i64 %t10
}
define i64 @ax_push(i64 %p0, i64 %p1) {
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
%$stmt$6594.s45 = alloca i64
store i64 %t33, i64* %$stmt$6594.s45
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
%$stmt$6609.s55 = alloca i64
store i64 %t46, i64* %$stmt$6609.s55
%t56 = load i64, i64* %l.a
ret i64 %t56
}
define i64 @ax_rd_enum(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%name.s6 = alloca i64
store i64 %t5, i64* %name.s6
%t7 = load i64, i64* %v.a
%t8 = ashr i64 33, 1
%t9 = inttoptr i64 %t7 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = bitcast i8* %t10 to i64*
%t12 = load i64, i64* %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%ar.s15 = alloca i64
store i64 %t14, i64* %ar.s15
%t16 = load i64, i64* %ar.s15
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %v.a
%t20 = load i64, i64* %ar.s15
%t21 = call i64 @ax_spack(i64 1, i64 1)
%t22 = call i64 @ax_rd_items(i64 %t19, i64 49, i64 1, i64 %t20, i64 %t21)
%inner.s23 = alloca i64
store i64 %t22, i64* %inner.s23
%t24 = load i64, i64* %name.s6
%t25 = call i64 @ax_name_is_tuple(i64 %t24)
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = call i64 @ax_spack(i64 81, i64 3)
%t29 = load i64, i64* %inner.s23
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%t31 = call i64 @ax_spack(i64 83, i64 3)
%t32 = call i64 @ax_concat(i64 %t30, i64 %t31)
store i64 %t32, i64* %res27
br label %end27
else27:
%t33 = load i64, i64* %name.s6
%t34 = call i64 @ax_spack(i64 81, i64 3)
%t35 = call i64 @ax_concat(i64 %t33, i64 %t34)
%t36 = load i64, i64* %inner.s23
%t37 = call i64 @ax_concat(i64 %t35, i64 %t36)
%t38 = call i64 @ax_spack(i64 83, i64 3)
%t39 = call i64 @ax_concat(i64 %t37, i64 %t38)
store i64 %t39, i64* %res27
br label %end27
end27:
%t40 = load i64, i64* %res27
store i64 %t40, i64* %res18
br label %end18
else18:
%t41 = load i64, i64* %name.s6
store i64 %t41, i64* %res18
br label %end18
end18:
%t42 = load i64, i64* %res18
ret i64 %t42
}
define i64 @ax_rd_items(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%off.a = alloca i64
store i64 %p1, i64* %off.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%acc.a = alloca i64
store i64 %p4, i64* %acc.a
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
%t8 = load i64, i64* %acc.a
%t9 = load i64, i64* %p.a
%t10 = load i64, i64* %off.a
%t11 = load i64, i64* %i.a
%t12 = ashr i64 %t11, 1
%t13 = ashr i64 17, 1
%t14 = mul i64 %t12, %t13
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = add i64 %t10, %t16
%t18 = add i64 %t17, -1
%t19 = ashr i64 %t18, 1
%t20 = inttoptr i64 %t9 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = bitcast i8* %t21 to i64*
%t23 = load i64, i64* %t22
%t24 = call i64 @ax_render(i64 %t23)
%t25 = call i64 @ax_concat(i64 %t8, i64 %t24)
%a2.s26 = alloca i64
store i64 %t25, i64* %a2.s26
%t27 = load i64, i64* %i.a
%t28 = add i64 %t27, 3
%t29 = add i64 %t28, -1
%t30 = load i64, i64* %n.a
%t31 = icmp slt i64 %t29, %t30
%t32 = zext i1 %t31 to i64
%t33 = shl i64 %t32, 1
%t34 = or i64 %t33, 1
%t35 = icmp ne i64 %t34, 1
%res36 = alloca i64
br i1 %t35, label %then36, label %else36
then36:
%t37 = load i64, i64* %p.a
%t38 = load i64, i64* %off.a
%t39 = load i64, i64* %i.a
%t40 = add i64 %t39, 3
%t41 = add i64 %t40, -1
%t42 = load i64, i64* %n.a
%t43 = load i64, i64* %a2.s26
%t44 = ashr i64 513, 1
%t45 = ashr i64 65, 1
%t46 = mul i64 %t44, %t45
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
%t49 = add i64 89, %t48
%t50 = add i64 %t49, -1
%t51 = call i64 @ax_spack(i64 %t50, i64 5)
%t52 = call i64 @ax_concat(i64 %t43, i64 %t51)
%t53 = call i64 @ax_rd_items(i64 %t37, i64 %t38, i64 %t41, i64 %t42, i64 %t52)
store i64 %t53, i64* %res36
br label %end36
else36:
%t54 = load i64, i64* %a2.s26
store i64 %t54, i64* %res36
br label %end36
end36:
%t55 = load i64, i64* %res36
store i64 %t55, i64* %res7
br label %end7
else7:
%t56 = load i64, i64* %acc.a
store i64 %t56, i64* %res7
br label %end7
end7:
%t57 = load i64, i64* %res7
ret i64 %t57
}
define i64 @ax_read_file(i64 %p0) {
entry:
%path.a = alloca i64
store i64 %p0, i64* %path.a
%t0 = load i64, i64* %path.a
%t1 = call i64 @ax_cstr(i64 %t0)
%pcs.s2 = alloca i64
store i64 %t1, i64* %pcs.s2
%t3 = load i64, i64* %pcs.s2
%t4 = inttoptr i64 %t3 to i8*
%t5 = call i32 (i8*, i32, ...) @open(i8* %t4, i32 0)
%t6 = sext i32 %t5 to i64
%fd.s7 = alloca i64
store i64 %t6, i64* %fd.s7
%t8 = load i64, i64* %pcs.s2
%t9 = inttoptr i64 %t8 to i8*
call void @free(i8* %t9)
%$stmt$11379.s10 = alloca i64
store i64 1, i64* %$stmt$11379.s10
%t11 = load i64, i64* %fd.s7
%t12 = icmp slt i64 %t11, 1
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = call i64 @ax_str_alloc(i64 1)
store i64 %t18, i64* %res17
br label %end17
else17:
%t19 = load i64, i64* %fd.s7
%t20 = trunc i64 %t19 to i32
%t21 = call i64 @lseek(i32 %t20, i64 0, i32 2)
%t22 = call i64 @lseek(i32 %t20, i64 0, i32 0)
%t23 = shl i64 %t21, 1
%t24 = or i64 %t23, 1
%sz.s25 = alloca i64
store i64 %t24, i64* %sz.s25
%t26 = load i64, i64* %sz.s25
%t27 = call i64 @ax_str_alloc(i64 %t26)
%cell.s28 = alloca i64
store i64 %t27, i64* %cell.s28
%t29 = load i64, i64* %fd.s7
%t30 = load i64, i64* %cell.s28
%t31 = ashr i64 33, 1
%t32 = inttoptr i64 %t30 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
%t36 = load i64, i64* %sz.s25
%t37 = trunc i64 %t29 to i32
%t38 = inttoptr i64 %t35 to i8*
%t39 = ashr i64 %t36, 1
%t40 = call i64 @read(i32 %t37, i8* %t38, i64 %t39)
%t41 = shl i64 %t40, 1
%t42 = or i64 %t41, 1
%got.s43 = alloca i64
store i64 %t42, i64* %got.s43
%t44 = load i64, i64* %cell.s28
%t45 = load i64, i64* %got.s43
%t46 = ashr i64 %t45, 1
%t47 = ashr i64 17, 1
%t48 = inttoptr i64 %t44 to i8*
%t49 = getelementptr i8, i8* %t48, i64 %t47
%t50 = bitcast i8* %t49 to i64*
store i64 %t46, i64* %t50
%$stmt$11425.s51 = alloca i64
store i64 %t44, i64* %$stmt$11425.s51
%t52 = load i64, i64* %fd.s7
%t53 = trunc i64 %t52 to i32
%t54 = call i32 @close(i32 %t53)
%$stmt$11436.s55 = alloca i64
store i64 1, i64* %$stmt$11436.s55
%t56 = load i64, i64* %cell.s28
store i64 %t56, i64* %res17
br label %end17
end17:
%t57 = load i64, i64* %res17
ret i64 %t57
}
define i64 @ax_read_line() {
entry:
%t0 = call i64 @ax_str_alloc(i64 3)
%scratch.s1 = alloca i64
store i64 %t0, i64* %scratch.s1
%t2 = load i64, i64* %scratch.s1
%t3 = ashr i64 33, 1
%t4 = inttoptr i64 %t2 to i8*
%t5 = getelementptr i8, i8* %t4, i64 %t3
%t6 = bitcast i8* %t5 to i64*
%t7 = load i64, i64* %t6
%t8 = call i64 @ax_str_alloc(i64 1)
%t9 = call i64 @ax_read_line_go(i64 %t7, i64 %t8)
ret i64 %t9
}
define i64 @ax_read_line_go(i64 %p0, i64 %p1) {
entry:
%buf.a = alloca i64
store i64 %p0, i64* %buf.a
%acc.a = alloca i64
store i64 %p1, i64* %acc.a
%t0 = ashr i64 1, 1
%t1 = load i64, i64* %buf.a
%t2 = trunc i64 %t0 to i32
%t3 = inttoptr i64 %t1 to i8*
%t4 = ashr i64 3, 1
%t5 = call i64 @read(i32 %t2, i8* %t3, i64 %t4)
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%got.s8 = alloca i64
store i64 %t7, i64* %got.s8
%t9 = load i64, i64* %got.s8
%t10 = icmp ne i64 %t9, 1
%res11 = alloca i64
br i1 %t10, label %then11, label %else11
then11:
%t12 = load i64, i64* %buf.a
%t13 = ashr i64 1, 1
%t14 = inttoptr i64 %t12 to i8*
%t15 = getelementptr i8, i8* %t14, i64 %t13
%t16 = load i8, i8* %t15
%t17 = zext i8 %t16 to i64
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%c.s20 = alloca i64
store i64 %t19, i64* %c.s20
%t21 = load i64, i64* %c.s20
%t22 = sub i64 %t21, 21
%t23 = add i64 %t22, 1
%t24 = icmp ne i64 %t23, 1
%res25 = alloca i64
br i1 %t24, label %then25, label %else25
then25:
%t26 = load i64, i64* %buf.a
%t27 = load i64, i64* %acc.a
%t28 = load i64, i64* %c.s20
%t29 = call i64 @ax_chr(i64 %t28)
%t30 = call i64 @ax_concat(i64 %t27, i64 %t29)
%t31 = call i64 @ax_read_line_go(i64 %t26, i64 %t30)
store i64 %t31, i64* %res25
br label %end25
else25:
%t32 = load i64, i64* %acc.a
store i64 %t32, i64* %res25
br label %end25
end25:
%t33 = load i64, i64* %res25
store i64 %t33, i64* %res11
br label %end11
else11:
%t34 = load i64, i64* %acc.a
%t35 = ashr i64 17, 1
%t36 = inttoptr i64 %t34 to i8*
%t37 = getelementptr i8, i8* %t36, i64 %t35
%t38 = bitcast i8* %t37 to i64*
%t39 = load i64, i64* %t38
%t40 = shl i64 %t39, 1
%t41 = or i64 %t40, 1
%t42 = icmp ne i64 %t41, 1
%res43 = alloca i64
br i1 %t42, label %then43, label %else43
then43:
%t44 = load i64, i64* %acc.a
store i64 %t44, i64* %res43
br label %end43
else43:
%t45 = call i64 @ax_chr(i64 1)
store i64 %t45, i64* %res43
br label %end43
end43:
%t46 = load i64, i64* %res43
store i64 %t46, i64* %res11
br label %end11
end11:
%t47 = load i64, i64* %res11
ret i64 %t47
}
define i64 @ax_read_n(i64 %p0, i64 %p1) {
entry:
%fd.a = alloca i64
store i64 %p0, i64* %fd.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = icmp slt i64 %t0, 3
%t2 = zext i1 %t1 to i64
%t3 = shl i64 %t2, 1
%t4 = or i64 %t3, 1
%t5 = icmp ne i64 %t4, 1
%res6 = alloca i64
br i1 %t5, label %then6, label %else6
then6:
%t7 = call i64 @ax_str_alloc(i64 1)
store i64 %t7, i64* %res6
br label %end6
else6:
%t8 = load i64, i64* %fd.a
%t9 = load i64, i64* %n.a
%t10 = call i64 @ax_str_alloc(i64 %t9)
%t11 = load i64, i64* %n.a
%t12 = call i64 @ax_read_n_go(i64 %t8, i64 %t10, i64 1, i64 %t11)
store i64 %t12, i64* %res6
br label %end6
end6:
%t13 = load i64, i64* %res6
ret i64 %t13
}
define i64 @ax_read_n_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%fd.a = alloca i64
store i64 %p0, i64* %fd.a
%cell.a = alloca i64
store i64 %p1, i64* %cell.a
%got.a = alloca i64
store i64 %p2, i64* %got.a
%want.a = alloca i64
store i64 %p3, i64* %want.a
%t0 = load i64, i64* %got.a
%t1 = load i64, i64* %want.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %fd.a
%t9 = load i64, i64* %cell.a
%t10 = ashr i64 33, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = load i64, i64* %got.a
%t18 = add i64 %t16, %t17
%t19 = add i64 %t18, -1
%t20 = ashr i64 %t19, 1
%t21 = load i64, i64* %want.a
%t22 = load i64, i64* %got.a
%t23 = sub i64 %t21, %t22
%t24 = add i64 %t23, 1
%t25 = trunc i64 %t8 to i32
%t26 = inttoptr i64 %t20 to i8*
%t27 = ashr i64 %t24, 1
%t28 = call i64 @read(i32 %t25, i8* %t26, i64 %t27)
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%r.s31 = alloca i64
store i64 %t30, i64* %r.s31
%t32 = load i64, i64* %r.s31
%t33 = icmp slt i64 1, %t32
%t34 = zext i1 %t33 to i64
%t35 = shl i64 %t34, 1
%t36 = or i64 %t35, 1
%t37 = icmp ne i64 %t36, 1
%res38 = alloca i64
br i1 %t37, label %then38, label %else38
then38:
%t39 = load i64, i64* %fd.a
%t40 = load i64, i64* %cell.a
%t41 = load i64, i64* %got.a
%t42 = load i64, i64* %r.s31
%t43 = add i64 %t41, %t42
%t44 = add i64 %t43, -1
%t45 = load i64, i64* %want.a
%t46 = call i64 @ax_read_n_go(i64 %t39, i64 %t40, i64 %t44, i64 %t45)
store i64 %t46, i64* %res38
br label %end38
else38:
%t47 = load i64, i64* %cell.a
%t48 = load i64, i64* %got.a
%t49 = ashr i64 %t48, 1
%t50 = ashr i64 17, 1
%t51 = inttoptr i64 %t47 to i8*
%t52 = getelementptr i8, i8* %t51, i64 %t50
%t53 = bitcast i8* %t52 to i64*
store i64 %t49, i64* %t53
%s.s54 = alloca i64
store i64 %t47, i64* %s.s54
%t55 = load i64, i64* %cell.a
store i64 %t55, i64* %res38
br label %end38
end38:
%t56 = load i64, i64* %res38
store i64 %t56, i64* %res7
br label %end7
else7:
%t57 = load i64, i64* %cell.a
%t58 = load i64, i64* %got.a
%t59 = ashr i64 %t58, 1
%t60 = ashr i64 17, 1
%t61 = inttoptr i64 %t57 to i8*
%t62 = getelementptr i8, i8* %t61, i64 %t60
%t63 = bitcast i8* %t62 to i64*
store i64 %t59, i64* %t63
%s.s64 = alloca i64
store i64 %t57, i64* %s.s64
%t65 = load i64, i64* %cell.a
store i64 %t65, i64* %res7
br label %end7
end7:
%t66 = load i64, i64* %res7
ret i64 %t66
}
define i64 @ax_region_bump(i64 %p0) {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcf(i64 %t6, i64 225)
%cur.s8 = alloca i64
store i64 %t7, i64* %cur.s8
%t9 = load i64, i64* %st.s1
%t10 = call i64 @ax_gcf(i64 %t9, i64 209)
%len.s11 = alloca i64
store i64 %t10, i64* %len.s11
%t12 = load i64, i64* %cur.s8
%t13 = icmp slt i64 %t12, 3
%t14 = zext i1 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = ashr i64 1, 1
store i64 %t19, i64* %res18
br label %end18
else18:
%t20 = load i64, i64* %len.s11
%t21 = load i64, i64* %cur.s8
%t22 = icmp slt i64 %t20, %t21
%t23 = zext i1 %t22 to i64
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = ashr i64 1, 1
store i64 %t28, i64* %res27
br label %end27
else27:
%t29 = load i64, i64* %st.s1
%t30 = call i64 @ax_gcp(i64 %t29, i64 241)
%t31 = load i64, i64* %cur.s8
%t32 = sub i64 %t31, 3
%t33 = add i64 %t32, 1
%t34 = ashr i64 %t33, 1
%t35 = ashr i64 17, 1
%t36 = mul i64 %t34, %t35
%t37 = shl i64 %t36, 1
%t38 = or i64 %t37, 1
%t39 = ashr i64 %t38, 1
%t40 = inttoptr i64 %t30 to i8*
%t41 = getelementptr i8, i8* %t40, i64 %t39
%t42 = bitcast i8* %t41 to i64*
%t43 = load i64, i64* %t42
%t44 = load i64, i64* %n.a
%t45 = call i64 @ax_region_bump_in(i64 %t43, i64 %t44)
store i64 %t45, i64* %res27
br label %end27
end27:
%t46 = load i64, i64* %res27
store i64 %t46, i64* %res18
br label %end18
end18:
%t47 = load i64, i64* %res18
store i64 %t47, i64* %res5
br label %end5
else5:
%t48 = ashr i64 1, 1
store i64 %t48, i64* %res5
br label %end5
end5:
%t49 = load i64, i64* %res5
ret i64 %t49
}
define i64 @ax_region_bump_in(i64 %p0, i64 %p1) {
entry:
%ar.a = alloca i64
store i64 %p0, i64* %ar.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = shl i64 %t0, 1
%t2 = or i64 %t1, 1
%t3 = add i64 %t2, 31
%t4 = add i64 %t3, -1
%t5 = ashr i64 %t4, 1
%t6 = ashr i64 33, 1
%t7 = sdiv i64 %t5, %t6
%t8 = shl i64 %t7, 1
%t9 = or i64 %t8, 1
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 33, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = add i64 33, %t14
%t16 = add i64 %t15, -1
%need.s17 = alloca i64
store i64 %t16, i64* %need.s17
%t18 = load i64, i64* %ar.a
%t19 = ashr i64 1, 1
%t20 = inttoptr i64 %t18 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = bitcast i8* %t21 to i64*
%t23 = load i64, i64* %t22
%c.s24 = alloca i64
store i64 %t23, i64* %c.s24
%t25 = load i64, i64* %c.s24
%t26 = call i64 @ax_nn(i64 %t25)
%t27 = icmp ne i64 %t26, 1
%res28 = alloca i64
br i1 %t27, label %then28, label %else28
then28:
%t29 = load i64, i64* %need.s17
%t30 = load i64, i64* %c.s24
%t31 = ashr i64 17, 1
%t32 = inttoptr i64 %t30 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
%t36 = shl i64 %t35, 1
%t37 = or i64 %t36, 1
%t38 = load i64, i64* %c.s24
%t39 = ashr i64 33, 1
%t40 = inttoptr i64 %t38 to i8*
%t41 = getelementptr i8, i8* %t40, i64 %t39
%t42 = bitcast i8* %t41 to i64*
%t43 = load i64, i64* %t42
%t44 = shl i64 %t43, 1
%t45 = or i64 %t44, 1
%t46 = sub i64 %t37, %t45
%t47 = add i64 %t46, 1
%t48 = icmp sle i64 %t29, %t47
%t49 = zext i1 %t48 to i64
%t50 = shl i64 %t49, 1
%t51 = or i64 %t50, 1
%t52 = icmp ne i64 %t51, 1
%res53 = alloca i64
br i1 %t52, label %then53, label %else53
then53:
store i64 3, i64* %res53
br label %end53
else53:
store i64 1, i64* %res53
br label %end53
end53:
%t54 = load i64, i64* %res53
store i64 %t54, i64* %res28
br label %end28
else28:
store i64 1, i64* %res28
br label %end28
end28:
%t55 = load i64, i64* %res28
%fit.s56 = alloca i64
store i64 %t55, i64* %fit.s56
%t57 = load i64, i64* %fit.s56
%t58 = icmp ne i64 %t57, 1
%res59 = alloca i64
br i1 %t58, label %then59, label %else59
then59:
%t60 = load i64, i64* %c.s24
%t61 = ashr i64 33, 1
%t62 = inttoptr i64 %t60 to i8*
%t63 = getelementptr i8, i8* %t62, i64 %t61
%t64 = bitcast i8* %t63 to i64*
%t65 = load i64, i64* %t64
%t66 = shl i64 %t65, 1
%t67 = or i64 %t66, 1
%used.s68 = alloca i64
store i64 %t67, i64* %used.s68
%t69 = load i64, i64* %c.s24
%t70 = shl i64 %t69, 1
%t71 = or i64 %t70, 1
%t72 = add i64 %t71, 65
%t73 = add i64 %t72, -1
%t74 = load i64, i64* %used.s68
%t75 = add i64 %t73, %t74
%t76 = add i64 %t75, -1
%t77 = ashr i64 %t76, 1
%base.s78 = alloca i64
store i64 %t77, i64* %base.s78
%t79 = load i64, i64* %base.s78
%t80 = load i64, i64* %n.a
%t81 = ashr i64 1, 1
%t82 = inttoptr i64 %t79 to i8*
%t83 = getelementptr i8, i8* %t82, i64 %t81
%t84 = bitcast i8* %t83 to i64*
store i64 %t80, i64* %t84
%$stmt$12980.s85 = alloca i64
store i64 %t79, i64* %$stmt$12980.s85
%t86 = load i64, i64* %c.s24
%t87 = load i64, i64* %used.s68
%t88 = load i64, i64* %need.s17
%t89 = add i64 %t87, %t88
%t90 = add i64 %t89, -1
%t91 = ashr i64 %t90, 1
%t92 = ashr i64 33, 1
%t93 = inttoptr i64 %t86 to i8*
%t94 = getelementptr i8, i8* %t93, i64 %t92
%t95 = bitcast i8* %t94 to i64*
store i64 %t91, i64* %t95
%$stmt$12988.s96 = alloca i64
store i64 %t86, i64* %$stmt$12988.s96
%t97 = load i64, i64* %base.s78
%t98 = shl i64 %t97, 1
%t99 = or i64 %t98, 1
%t100 = add i64 %t99, 33
%t101 = add i64 %t100, -1
%t102 = ashr i64 %t101, 1
store i64 %t102, i64* %res59
br label %end59
else59:
%t103 = load i64, i64* %need.s17
%t104 = icmp slt i64 %t103, 131073
%t105 = zext i1 %t104 to i64
%t106 = shl i64 %t105, 1
%t107 = or i64 %t106, 1
%t108 = icmp ne i64 %t107, 1
%res109 = alloca i64
br i1 %t108, label %then109, label %else109
then109:
store i64 131073, i64* %res109
br label %end109
else109:
%t110 = load i64, i64* %need.s17
store i64 %t110, i64* %res109
br label %end109
end109:
%t111 = load i64, i64* %res109
%cap.s112 = alloca i64
store i64 %t111, i64* %cap.s112
%t113 = load i64, i64* %cap.s112
%t114 = add i64 65, %t113
%t115 = add i64 %t114, -1
%t116 = call i64 @ax_raw_alloc(i64 %t115)
%nc.s117 = alloca i64
store i64 %t116, i64* %nc.s117
%t118 = load i64, i64* %nc.s117
%t119 = call i64 @ax_nn(i64 %t118)
%t120 = icmp ne i64 %t119, 1
%res121 = alloca i64
br i1 %t120, label %then121, label %else121
then121:
%t122 = load i64, i64* %nc.s117
%t123 = load i64, i64* %ar.a
%t124 = ashr i64 1, 1
%t125 = inttoptr i64 %t123 to i8*
%t126 = getelementptr i8, i8* %t125, i64 %t124
%t127 = bitcast i8* %t126 to i64*
%t128 = load i64, i64* %t127
%t129 = ashr i64 1, 1
%t130 = inttoptr i64 %t122 to i8*
%t131 = getelementptr i8, i8* %t130, i64 %t129
%t132 = bitcast i8* %t131 to i64*
store i64 %t128, i64* %t132
%$stmt$13042.s133 = alloca i64
store i64 %t122, i64* %$stmt$13042.s133
%t134 = load i64, i64* %nc.s117
%t135 = load i64, i64* %cap.s112
%t136 = ashr i64 %t135, 1
%t137 = ashr i64 17, 1
%t138 = inttoptr i64 %t134 to i8*
%t139 = getelementptr i8, i8* %t138, i64 %t137
%t140 = bitcast i8* %t139 to i64*
store i64 %t136, i64* %t140
%$stmt$13055.s141 = alloca i64
store i64 %t134, i64* %$stmt$13055.s141
%t142 = load i64, i64* %nc.s117
%t143 = ashr i64 1, 1
%t144 = ashr i64 33, 1
%t145 = inttoptr i64 %t142 to i8*
%t146 = getelementptr i8, i8* %t145, i64 %t144
%t147 = bitcast i8* %t146 to i64*
store i64 %t143, i64* %t147
%$stmt$13066.s148 = alloca i64
store i64 %t142, i64* %$stmt$13066.s148
%t149 = load i64, i64* %ar.a
%t150 = load i64, i64* %nc.s117
%t151 = ashr i64 1, 1
%t152 = inttoptr i64 %t149 to i8*
%t153 = getelementptr i8, i8* %t152, i64 %t151
%t154 = bitcast i8* %t153 to i64*
store i64 %t150, i64* %t154
%$stmt$13077.s155 = alloca i64
store i64 %t149, i64* %$stmt$13077.s155
%t156 = load i64, i64* %ar.a
%t157 = load i64, i64* %n.a
%t158 = call i64 @ax_region_bump_in(i64 %t156, i64 %t157)
store i64 %t158, i64* %res121
br label %end121
else121:
%t159 = ashr i64 1, 1
store i64 %t159, i64* %res121
br label %end121
end121:
%t160 = load i64, i64* %res121
store i64 %t160, i64* %res59
br label %end59
end59:
%t161 = load i64, i64* %res59
ret i64 %t161
}
define i64 @ax_region_chunk_has(i64 %p0, i64 %p1) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%pt.a = alloca i64
store i64 %p1, i64* %pt.a
%t0 = load i64, i64* %c.a
%t1 = call i64 @ax_nn(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %c.a
%t5 = shl i64 %t4, 1
%t6 = or i64 %t5, 1
%t7 = add i64 %t6, 65
%t8 = add i64 %t7, -1
%d.s9 = alloca i64
store i64 %t8, i64* %d.s9
%t10 = load i64, i64* %d.s9
%t11 = load i64, i64* %pt.a
%t12 = icmp sle i64 %t10, %t11
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %pt.a
%t19 = load i64, i64* %d.s9
%t20 = load i64, i64* %c.a
%t21 = ashr i64 33, 1
%t22 = inttoptr i64 %t20 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
%t25 = load i64, i64* %t24
%t26 = shl i64 %t25, 1
%t27 = or i64 %t26, 1
%t28 = add i64 %t19, %t27
%t29 = add i64 %t28, -1
%t30 = icmp slt i64 %t18, %t29
%t31 = zext i1 %t30 to i64
%t32 = shl i64 %t31, 1
%t33 = or i64 %t32, 1
%t34 = icmp ne i64 %t33, 1
%res35 = alloca i64
br i1 %t34, label %then35, label %else35
then35:
store i64 3, i64* %res35
br label %end35
else35:
%t36 = load i64, i64* %c.a
%t37 = ashr i64 1, 1
%t38 = inttoptr i64 %t36 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
%t41 = load i64, i64* %t40
%t42 = load i64, i64* %pt.a
%t43 = call i64 @ax_region_chunk_has(i64 %t41, i64 %t42)
store i64 %t43, i64* %res35
br label %end35
end35:
%t44 = load i64, i64* %res35
store i64 %t44, i64* %res17
br label %end17
else17:
%t45 = load i64, i64* %c.a
%t46 = ashr i64 1, 1
%t47 = inttoptr i64 %t45 to i8*
%t48 = getelementptr i8, i8* %t47, i64 %t46
%t49 = bitcast i8* %t48 to i64*
%t50 = load i64, i64* %t49
%t51 = load i64, i64* %pt.a
%t52 = call i64 @ax_region_chunk_has(i64 %t50, i64 %t51)
store i64 %t52, i64* %res17
br label %end17
end17:
%t53 = load i64, i64* %res17
store i64 %t53, i64* %res3
br label %end3
else3:
store i64 1, i64* %res3
br label %end3
end3:
%t54 = load i64, i64* %res3
ret i64 %t54
}
define i64 @ax_region_cur() {
entry:
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcp(i64 %t6, i64 225)
store i64 %t7, i64* %res5
br label %end5
else5:
%t8 = ashr i64 1, 1
store i64 %t8, i64* %res5
br label %end5
end5:
%t9 = load i64, i64* %res5
ret i64 %t9
}
define i64 @ax_region_enter() {
entry:
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcf(i64 %t6, i64 209)
%len.s8 = alloca i64
store i64 %t7, i64* %len.s8
%t9 = load i64, i64* %st.s1
%t10 = call i64 @ax_gcf(i64 %t9, i64 257)
%cap.s11 = alloca i64
store i64 %t10, i64* %cap.s11
%t12 = load i64, i64* %len.s8
%t13 = load i64, i64* %cap.s11
%t14 = sub i64 %t12, %t13
%t15 = add i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
%t18 = load i64, i64* %st.s1
store i64 %t18, i64* %res17
br label %end17
else17:
%t19 = load i64, i64* %st.s1
%t20 = load i64, i64* %cap.s11
%t21 = call i64 @ax_region_grow(i64 %t19, i64 %t20)
store i64 %t21, i64* %res17
br label %end17
end17:
%t22 = load i64, i64* %res17
%g.s23 = alloca i64
store i64 %t22, i64* %g.s23
%t24 = call i64 @ax_raw_alloc(i64 65)
%ar.s25 = alloca i64
store i64 %t24, i64* %ar.s25
%t26 = load i64, i64* %ar.s25
%t27 = ashr i64 1, 1
%t28 = ashr i64 1, 1
%t29 = inttoptr i64 %t26 to i8*
%t30 = getelementptr i8, i8* %t29, i64 %t28
%t31 = bitcast i8* %t30 to i64*
store i64 %t27, i64* %t31
%$stmt$12554.s32 = alloca i64
store i64 %t26, i64* %$stmt$12554.s32
%t33 = load i64, i64* %ar.s25
%t34 = load i64, i64* %st.s1
%t35 = call i64 @ax_gcp(i64 %t34, i64 225)
%t36 = ashr i64 17, 1
%t37 = inttoptr i64 %t33 to i8*
%t38 = getelementptr i8, i8* %t37, i64 %t36
%t39 = bitcast i8* %t38 to i64*
store i64 %t35, i64* %t39
%$stmt$12565.s40 = alloca i64
store i64 %t33, i64* %$stmt$12565.s40
%t41 = load i64, i64* %st.s1
%t42 = call i64 @ax_gcp(i64 %t41, i64 241)
%t43 = load i64, i64* %len.s8
%t44 = ashr i64 %t43, 1
%t45 = ashr i64 17, 1
%t46 = mul i64 %t44, %t45
%t47 = shl i64 %t46, 1
%t48 = or i64 %t47, 1
%t49 = load i64, i64* %ar.s25
%t50 = ashr i64 %t48, 1
%t51 = inttoptr i64 %t42 to i8*
%t52 = getelementptr i8, i8* %t51, i64 %t50
%t53 = bitcast i8* %t52 to i64*
store i64 %t49, i64* %t53
%$stmt$12578.s54 = alloca i64
store i64 %t42, i64* %$stmt$12578.s54
%t55 = load i64, i64* %st.s1
%t56 = load i64, i64* %len.s8
%t57 = add i64 %t56, 3
%t58 = add i64 %t57, -1
%t59 = call i64 @ax_gcw(i64 %t55, i64 209, i64 %t58)
%$stmt$12593.s60 = alloca i64
store i64 %t59, i64* %$stmt$12593.s60
%t61 = load i64, i64* %st.s1
%t62 = load i64, i64* %len.s8
%t63 = add i64 %t62, 3
%t64 = add i64 %t63, -1
%t65 = call i64 @ax_gcw(i64 %t61, i64 225, i64 %t64)
%$stmt$12603.s66 = alloca i64
store i64 %t65, i64* %$stmt$12603.s66
store i64 1, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t67 = load i64, i64* %res5
ret i64 %t67
}
define i64 @ax_region_exit() {
entry:
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcf(i64 %t6, i64 209)
%len.s8 = alloca i64
store i64 %t7, i64* %len.s8
%t9 = load i64, i64* %len.s8
%t10 = icmp slt i64 1, %t9
%t11 = zext i1 %t10 to i64
%t12 = shl i64 %t11, 1
%t13 = or i64 %t12, 1
%t14 = icmp ne i64 %t13, 1
%res15 = alloca i64
br i1 %t14, label %then15, label %else15
then15:
%t16 = load i64, i64* %st.s1
%t17 = call i64 @ax_gcp(i64 %t16, i64 241)
%stk.s18 = alloca i64
store i64 %t17, i64* %stk.s18
%t19 = load i64, i64* %stk.s18
%t20 = load i64, i64* %len.s8
%t21 = sub i64 %t20, 3
%t22 = add i64 %t21, 1
%t23 = ashr i64 %t22, 1
%t24 = ashr i64 17, 1
%t25 = mul i64 %t23, %t24
%t26 = shl i64 %t25, 1
%t27 = or i64 %t26, 1
%t28 = ashr i64 %t27, 1
%t29 = inttoptr i64 %t19 to i8*
%t30 = getelementptr i8, i8* %t29, i64 %t28
%t31 = bitcast i8* %t30 to i64*
%t32 = load i64, i64* %t31
%ar.s33 = alloca i64
store i64 %t32, i64* %ar.s33
%t34 = load i64, i64* %ar.s33
%t35 = ashr i64 1, 1
%t36 = inttoptr i64 %t34 to i8*
%t37 = getelementptr i8, i8* %t36, i64 %t35
%t38 = bitcast i8* %t37 to i64*
%t39 = load i64, i64* %t38
%t40 = call i64 @ax_region_free_chunks(i64 %t39)
%$stmt$12721.s41 = alloca i64
store i64 %t40, i64* %$stmt$12721.s41
%t42 = load i64, i64* %ar.s33
%t43 = ashr i64 17, 1
%t44 = inttoptr i64 %t42 to i8*
%t45 = getelementptr i8, i8* %t44, i64 %t43
%t46 = bitcast i8* %t45 to i64*
%t47 = load i64, i64* %t46
%prev.s48 = alloca i64
store i64 %t47, i64* %prev.s48
%t49 = load i64, i64* %ar.s33
%t50 = call i64 @ax_raw_free(i64 %t49)
%f.s51 = alloca i64
store i64 %t50, i64* %f.s51
%t52 = load i64, i64* %st.s1
%t53 = load i64, i64* %len.s8
%t54 = sub i64 %t53, 3
%t55 = add i64 %t54, 1
%t56 = call i64 @ax_gcw(i64 %t52, i64 209, i64 %t55)
%$stmt$12746.s57 = alloca i64
store i64 %t56, i64* %$stmt$12746.s57
%t58 = load i64, i64* %st.s1
%t59 = load i64, i64* %prev.s48
%t60 = call i64 @ax_gcwp(i64 %t58, i64 225, i64 %t59)
%$stmt$12756.s61 = alloca i64
store i64 %t60, i64* %$stmt$12756.s61
store i64 1, i64* %res15
br label %end15
else15:
store i64 1, i64* %res15
br label %end15
end15:
%t62 = load i64, i64* %res15
store i64 %t62, i64* %res5
br label %end5
else5:
store i64 1, i64* %res5
br label %end5
end5:
%t63 = load i64, i64* %res5
ret i64 %t63
}
define i64 @ax_region_free_chunks(i64 %p0) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%t0 = load i64, i64* %c.a
%t1 = call i64 @ax_nn(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %c.a
%t5 = ashr i64 1, 1
%t6 = inttoptr i64 %t4 to i8*
%t7 = getelementptr i8, i8* %t6, i64 %t5
%t8 = bitcast i8* %t7 to i64*
%t9 = load i64, i64* %t8
%nx.s10 = alloca i64
store i64 %t9, i64* %nx.s10
%t11 = load i64, i64* %c.a
%t12 = call i64 @ax_raw_free(i64 %t11)
%f.s13 = alloca i64
store i64 %t12, i64* %f.s13
%t14 = load i64, i64* %nx.s10
%t15 = call i64 @ax_region_free_chunks(i64 %t14)
store i64 %t15, i64* %res3
br label %end3
else3:
store i64 1, i64* %res3
br label %end3
end3:
%t16 = load i64, i64* %res3
ret i64 %t16
}
define i64 @ax_region_grow(i64 %p0, i64 %p1) {
entry:
%st.a = alloca i64
store i64 %p0, i64* %st.a
%cap.a = alloca i64
store i64 %p1, i64* %cap.a
%t0 = load i64, i64* %cap.a
%t1 = icmp ne i64 %t0, 1
%res2 = alloca i64
br i1 %t1, label %then2, label %else2
then2:
%t3 = load i64, i64* %cap.a
%t4 = ashr i64 %t3, 1
%t5 = ashr i64 5, 1
%t6 = mul i64 %t4, %t5
%t7 = shl i64 %t6, 1
%t8 = or i64 %t7, 1
store i64 %t8, i64* %res2
br label %end2
else2:
store i64 33, i64* %res2
br label %end2
end2:
%t9 = load i64, i64* %res2
%newcap.s10 = alloca i64
store i64 %t9, i64* %newcap.s10
%t11 = load i64, i64* %st.a
%t12 = call i64 @ax_gcp(i64 %t11, i64 241)
%t13 = load i64, i64* %newcap.s10
%t14 = ashr i64 %t13, 1
%t15 = ashr i64 17, 1
%t16 = mul i64 %t14, %t15
%t17 = shl i64 %t16, 1
%t18 = or i64 %t17, 1
%t19 = call i64 @ax_raw_realloc(i64 %t12, i64 %t18)
%nstk.s20 = alloca i64
store i64 %t19, i64* %nstk.s20
%t21 = load i64, i64* %st.a
%t22 = load i64, i64* %nstk.s20
%t23 = call i64 @ax_gcwp(i64 %t21, i64 241, i64 %t22)
%$stmt$12473.s24 = alloca i64
store i64 %t23, i64* %$stmt$12473.s24
%t25 = load i64, i64* %st.a
%t26 = load i64, i64* %newcap.s10
%t27 = call i64 @ax_gcw(i64 %t25, i64 257, i64 %t26)
ret i64 %t27
}
define i64 @ax_region_owner(i64 %p0) {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcp(i64 %t6, i64 241)
%t8 = load i64, i64* %st.s1
%t9 = call i64 @ax_gcf(i64 %t8, i64 209)
%t10 = load i64, i64* %p.a
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = call i64 @ax_region_owner_go(i64 %t7, i64 1, i64 %t9, i64 %t12)
store i64 %t13, i64* %res5
br label %end5
else5:
%t14 = ashr i64 1, 1
store i64 %t14, i64* %res5
br label %end5
end5:
%t15 = load i64, i64* %res5
ret i64 %t15
}
define i64 @ax_region_owner_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%stk.a = alloca i64
store i64 %p0, i64* %stk.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%len.a = alloca i64
store i64 %p2, i64* %len.a
%pt.a = alloca i64
store i64 %p3, i64* %pt.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %len.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %stk.a
%t9 = load i64, i64* %i.a
%t10 = ashr i64 %t9, 1
%t11 = ashr i64 17, 1
%t12 = mul i64 %t10, %t11
%t13 = shl i64 %t12, 1
%t14 = or i64 %t13, 1
%t15 = ashr i64 %t14, 1
%t16 = inttoptr i64 %t8 to i8*
%t17 = getelementptr i8, i8* %t16, i64 %t15
%t18 = bitcast i8* %t17 to i64*
%t19 = load i64, i64* %t18
%ar.s20 = alloca i64
store i64 %t19, i64* %ar.s20
%t21 = load i64, i64* %ar.s20
%t22 = ashr i64 1, 1
%t23 = inttoptr i64 %t21 to i8*
%t24 = getelementptr i8, i8* %t23, i64 %t22
%t25 = bitcast i8* %t24 to i64*
%t26 = load i64, i64* %t25
%t27 = load i64, i64* %pt.a
%t28 = call i64 @ax_region_chunk_has(i64 %t26, i64 %t27)
%t29 = icmp ne i64 %t28, 1
%res30 = alloca i64
br i1 %t29, label %then30, label %else30
then30:
%t31 = load i64, i64* %ar.s20
store i64 %t31, i64* %res30
br label %end30
else30:
%t32 = load i64, i64* %stk.a
%t33 = load i64, i64* %i.a
%t34 = add i64 %t33, 3
%t35 = add i64 %t34, -1
%t36 = load i64, i64* %len.a
%t37 = load i64, i64* %pt.a
%t38 = call i64 @ax_region_owner_go(i64 %t32, i64 %t35, i64 %t36, i64 %t37)
store i64 %t38, i64* %res30
br label %end30
end30:
%t39 = load i64, i64* %res30
store i64 %t39, i64* %res7
br label %end7
else7:
%t40 = ashr i64 1, 1
store i64 %t40, i64* %res7
br label %end7
end7:
%t41 = load i64, i64* %res7
ret i64 %t41
}
define i64 @ax_region_promote(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcf(i64 %t6, i64 225)
%cur.s8 = alloca i64
store i64 %t7, i64* %cur.s8
%t9 = load i64, i64* %st.s1
%t10 = call i64 @ax_gcf(i64 %t9, i64 209)
%len.s11 = alloca i64
store i64 %t10, i64* %len.s11
%t12 = load i64, i64* %cur.s8
%t13 = icmp slt i64 %t12, 3
%t14 = zext i1 %t13 to i64
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = load i64, i64* %v.a
store i64 %t19, i64* %res18
br label %end18
else18:
%t20 = load i64, i64* %len.s11
%t21 = load i64, i64* %cur.s8
%t22 = icmp slt i64 %t20, %t21
%t23 = zext i1 %t22 to i64
%t24 = shl i64 %t23, 1
%t25 = or i64 %t24, 1
%t26 = icmp ne i64 %t25, 1
%res27 = alloca i64
br i1 %t26, label %then27, label %else27
then27:
%t28 = load i64, i64* %v.a
store i64 %t28, i64* %res27
br label %end27
else27:
%t29 = load i64, i64* %st.s1
%t30 = call i64 @ax_gcp(i64 %t29, i64 241)
%t31 = load i64, i64* %cur.s8
%t32 = sub i64 %t31, 3
%t33 = add i64 %t32, 1
%t34 = ashr i64 %t33, 1
%t35 = ashr i64 17, 1
%t36 = mul i64 %t34, %t35
%t37 = shl i64 %t36, 1
%t38 = or i64 %t37, 1
%t39 = ashr i64 %t38, 1
%t40 = inttoptr i64 %t30 to i8*
%t41 = getelementptr i8, i8* %t40, i64 %t39
%t42 = bitcast i8* %t41 to i64*
%t43 = load i64, i64* %t42
%ar.s44 = alloca i64
store i64 %t43, i64* %ar.s44
%t45 = load i64, i64* %ar.s44
%t46 = ashr i64 17, 1
%t47 = inttoptr i64 %t45 to i8*
%t48 = getelementptr i8, i8* %t47, i64 %t46
%t49 = bitcast i8* %t48 to i64*
%t50 = load i64, i64* %t49
%prev.s51 = alloca i64
store i64 %t50, i64* %prev.s51
%t52 = load i64, i64* %st.s1
%t53 = call i64 @ax_gcp(i64 %t52, i64 225)
%old.s54 = alloca i64
store i64 %t53, i64* %old.s54
%t55 = load i64, i64* %st.s1
%t56 = load i64, i64* %prev.s51
%t57 = call i64 @ax_gcwp(i64 %t55, i64 225, i64 %t56)
%s1.s58 = alloca i64
store i64 %t57, i64* %s1.s58
%t59 = load i64, i64* %v.a
%t60 = call i64 @ax_rres_copy(i64 %t59, i64 1)
%c.s61 = alloca i64
store i64 %t60, i64* %c.s61
%t62 = load i64, i64* %st.s1
%t63 = load i64, i64* %old.s54
%t64 = call i64 @ax_gcwp(i64 %t62, i64 225, i64 %t63)
%s2.s65 = alloca i64
store i64 %t64, i64* %s2.s65
%t66 = load i64, i64* %c.s61
store i64 %t66, i64* %res27
br label %end27
end27:
%t67 = load i64, i64* %res27
store i64 %t67, i64* %res18
br label %end18
end18:
%t68 = load i64, i64* %res18
store i64 %t68, i64* %res5
br label %end5
else5:
%t69 = load i64, i64* %v.a
store i64 %t69, i64* %res5
br label %end5
end5:
%t70 = load i64, i64* %res5
ret i64 %t70
}
define i64 @ax_region_realloc_in(i64 %p0, i64 %p1, i64 %p2) {
entry:
%ar.a = alloca i64
store i64 %p0, i64* %ar.a
%p.a = alloca i64
store i64 %p1, i64* %p.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%t0 = load i64, i64* %ar.a
%t1 = load i64, i64* %n.a
%t2 = call i64 @ax_region_bump_in(i64 %t0, i64 %t1)
%q.s3 = alloca i64
store i64 %t2, i64* %q.s3
%t4 = load i64, i64* %q.s3
%t5 = call i64 @ax_nn(i64 %t4)
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %p.a
%t9 = sub i64 1, 33
%t10 = add i64 %t9, 1
%t11 = ashr i64 %t10, 1
%t12 = inttoptr i64 %t8 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = bitcast i8* %t13 to i64*
%t15 = load i64, i64* %t14
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%old.s18 = alloca i64
store i64 %t17, i64* %old.s18
%t19 = load i64, i64* %n.a
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = load i64, i64* %old.s18
%t23 = icmp slt i64 %t21, %t22
%t24 = zext i1 %t23 to i64
%t25 = shl i64 %t24, 1
%t26 = or i64 %t25, 1
%t27 = icmp ne i64 %t26, 1
%res28 = alloca i64
br i1 %t27, label %then28, label %else28
then28:
%t29 = load i64, i64* %n.a
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
store i64 %t31, i64* %res28
br label %end28
else28:
%t32 = load i64, i64* %old.s18
store i64 %t32, i64* %res28
br label %end28
end28:
%t33 = load i64, i64* %res28
%cn.s34 = alloca i64
store i64 %t33, i64* %cn.s34
%t35 = load i64, i64* %q.s3
%t36 = load i64, i64* %p.a
%t37 = load i64, i64* %cn.s34
%t38 = ashr i64 1, 1
%t39 = inttoptr i64 %t35 to i8*
%t40 = getelementptr i8, i8* %t39, i64 %t38
%t41 = ashr i64 1, 1
%t42 = inttoptr i64 %t36 to i8*
%t43 = getelementptr i8, i8* %t42, i64 %t41
%t44 = ashr i64 %t37, 1
%t45 = call i8* @memcpy(i8* %t40, i8* %t43, i64 %t44)
%mc.s46 = alloca i64
store i64 %t35, i64* %mc.s46
%t47 = load i64, i64* %q.s3
store i64 %t47, i64* %res7
br label %end7
else7:
%t48 = ashr i64 1, 1
store i64 %t48, i64* %res7
br label %end7
end7:
%t49 = load i64, i64* %res7
ret i64 %t49
}
define i64 @ax_region_set(i64 %p0) {
entry:
%d.a = alloca i64
store i64 %p0, i64* %d.a
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = call i64 @ax_gcp(i64 %t6, i64 225)
%old.s8 = alloca i64
store i64 %t7, i64* %old.s8
%t9 = load i64, i64* %st.s1
%t10 = load i64, i64* %d.a
%t11 = call i64 @ax_gcwp(i64 %t9, i64 225, i64 %t10)
%s.s12 = alloca i64
store i64 %t11, i64* %s.s12
%t13 = load i64, i64* %old.s8
store i64 %t13, i64* %res5
br label %end5
else5:
%t14 = ashr i64 1, 1
store i64 %t14, i64* %res5
br label %end5
end5:
%t15 = load i64, i64* %res5
ret i64 %t15
}
define i64 @ax_region_voided() {
entry:
%t0 = call i64 @ax_gcs()
%st.s1 = alloca i64
store i64 %t0, i64* %st.s1
%t2 = load i64, i64* %st.s1
%t3 = call i64 @ax_nn(i64 %t2)
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %st.s1
%t7 = ashr i64 273, 1
%t8 = inttoptr i64 %t6 to i8*
%t9 = getelementptr i8, i8* %t8, i64 %t7
%t10 = bitcast i8* %t9 to i64*
%t11 = load i64, i64* %t10
store i64 %t11, i64* %res5
br label %end5
else5:
%t12 = ashr i64 1, 1
store i64 %t12, i64* %res5
br label %end5
end5:
%t13 = load i64, i64* %res5
ret i64 %t13
}
define i64 @ax_render(i64 %p0) {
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
%t6 = load i64, i64* %v.a
%t7 = call i64 @ax_int_to_str(i64 %t6)
store i64 %t7, i64* %res5
br label %end5
else5:
%t8 = load i64, i64* %v.a
%t9 = ashr i64 1, 1
%t10 = inttoptr i64 %t8 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t.s16 = alloca i64
store i64 %t15, i64* %t.s16
%t17 = load i64, i64* %t.s16
%t18 = sub i64 %t17, 3
%t19 = add i64 %t18, 1
%t20 = icmp ne i64 %t19, 1
%res21 = alloca i64
br i1 %t20, label %then21, label %else21
then21:
%t22 = load i64, i64* %t.s16
%t23 = sub i64 %t22, 5
%t24 = add i64 %t23, 1
%t25 = icmp ne i64 %t24, 1
%res26 = alloca i64
br i1 %t25, label %then26, label %else26
then26:
%t27 = load i64, i64* %t.s16
%t28 = sub i64 %t27, 7
%t29 = add i64 %t28, 1
%t30 = icmp ne i64 %t29, 1
%res31 = alloca i64
br i1 %t30, label %then31, label %else31
then31:
%t32 = load i64, i64* %t.s16
%t33 = sub i64 %t32, 9
%t34 = add i64 %t33, 1
%t35 = icmp ne i64 %t34, 1
%res36 = alloca i64
br i1 %t35, label %then36, label %else36
then36:
%t37 = load i64, i64* %t.s16
%t38 = sub i64 %t37, 11
%t39 = add i64 %t38, 1
%t40 = icmp ne i64 %t39, 1
%res41 = alloca i64
br i1 %t40, label %then41, label %else41
then41:
%t42 = load i64, i64* %t.s16
%t43 = sub i64 %t42, 13
%t44 = add i64 %t43, 1
%t45 = icmp ne i64 %t44, 1
%res46 = alloca i64
br i1 %t45, label %then46, label %else46
then46:
%t47 = ashr i64 513, 1
%t48 = ashr i64 125, 1
%t49 = mul i64 %t47, %t48
%t50 = shl i64 %t49, 1
%t51 = or i64 %t50, 1
%t52 = add i64 203, %t51
%t53 = add i64 %t52, -1
%t54 = ashr i64 513, 1
%t55 = ashr i64 %t53, 1
%t56 = mul i64 %t54, %t55
%t57 = shl i64 %t56, 1
%t58 = or i64 %t57, 1
%t59 = add i64 235, %t58
%t60 = add i64 %t59, -1
%t61 = ashr i64 513, 1
%t62 = ashr i64 %t60, 1
%t63 = mul i64 %t61, %t62
%t64 = shl i64 %t63, 1
%t65 = or i64 %t64, 1
%t66 = add i64 217, %t65
%t67 = add i64 %t66, -1
%t68 = ashr i64 513, 1
%t69 = ashr i64 %t67, 1
%t70 = mul i64 %t68, %t69
%t71 = shl i64 %t70, 1
%t72 = or i64 %t71, 1
%t73 = add i64 195, %t72
%t74 = add i64 %t73, -1
%t75 = ashr i64 513, 1
%t76 = ashr i64 %t74, 1
%t77 = mul i64 %t75, %t76
%t78 = shl i64 %t77, 1
%t79 = or i64 %t78, 1
%t80 = add i64 237, %t79
%t81 = add i64 %t80, -1
%t82 = ashr i64 513, 1
%t83 = ashr i64 %t81, 1
%t84 = mul i64 %t82, %t83
%t85 = shl i64 %t84, 1
%t86 = or i64 %t85, 1
%t87 = add i64 121, %t86
%t88 = add i64 %t87, -1
%t89 = call i64 @ax_spack(i64 %t88, i64 15)
store i64 %t89, i64* %res46
br label %end46
else46:
%t90 = load i64, i64* %v.a
%t91 = call i64 @ax_fstr(i64 %t90)
store i64 %t91, i64* %res46
br label %end46
end46:
%t92 = load i64, i64* %res46
store i64 %t92, i64* %res41
br label %end41
else41:
%t93 = ashr i64 513, 1
%t94 = ashr i64 235, 1
%t95 = mul i64 %t93, %t94
%t96 = shl i64 %t95, 1
%t97 = or i64 %t96, 1
%t98 = add i64 231, %t97
%t99 = add i64 %t98, -1
%t100 = ashr i64 513, 1
%t101 = ashr i64 %t99, 1
%t102 = mul i64 %t100, %t101
%t103 = shl i64 %t102, 1
%t104 = or i64 %t103, 1
%t105 = add i64 223, %t104
%t106 = add i64 %t105, -1
%t107 = ashr i64 513, 1
%t108 = ashr i64 %t106, 1
%t109 = mul i64 %t107, %t108
%t110 = shl i64 %t109, 1
%t111 = or i64 %t110, 1
%t112 = add i64 217, %t111
%t113 = add i64 %t112, -1
%t114 = ashr i64 513, 1
%t115 = ashr i64 %t113, 1
%t116 = mul i64 %t114, %t115
%t117 = shl i64 %t116, 1
%t118 = or i64 %t117, 1
%t119 = add i64 199, %t118
%t120 = add i64 %t119, -1
%t121 = ashr i64 513, 1
%t122 = ashr i64 %t120, 1
%t123 = mul i64 %t121, %t122
%t124 = shl i64 %t123, 1
%t125 = or i64 %t124, 1
%t126 = add i64 121, %t125
%t127 = add i64 %t126, -1
%t128 = call i64 @ax_spack(i64 %t127, i64 13)
%t129 = ashr i64 513, 1
%t130 = ashr i64 125, 1
%t131 = mul i64 %t129, %t130
%t132 = shl i64 %t131, 1
%t133 = or i64 %t132, 1
%t134 = add i64 203, %t133
%t135 = add i64 %t134, -1
%t136 = ashr i64 513, 1
%t137 = ashr i64 %t135, 1
%t138 = mul i64 %t136, %t137
%t139 = shl i64 %t138, 1
%t140 = or i64 %t139, 1
%t141 = add i64 229, %t140
%t142 = add i64 %t141, -1
%t143 = call i64 @ax_spack(i64 %t142, i64 7)
%t144 = call i64 @ax_concat(i64 %t128, i64 %t143)
store i64 %t144, i64* %res41
br label %end41
end41:
%t145 = load i64, i64* %res41
store i64 %t145, i64* %res36
br label %end36
else36:
%t146 = load i64, i64* %v.a
%t147 = call i64 @ax_rd_enum(i64 %t146)
store i64 %t147, i64* %res36
br label %end36
end36:
%t148 = load i64, i64* %res36
store i64 %t148, i64* %res31
br label %end31
else31:
%t149 = ashr i64 513, 1
%t150 = ashr i64 251, 1
%t151 = mul i64 %t149, %t150
%t152 = shl i64 %t151, 1
%t153 = or i64 %t152, 1
%t154 = add i64 231, %t153
%t155 = add i64 %t154, -1
%t156 = ashr i64 513, 1
%t157 = ashr i64 %t155, 1
%t158 = mul i64 %t156, %t157
%t159 = shl i64 %t158, 1
%t160 = or i64 %t159, 1
%t161 = add i64 243, %t160
%t162 = add i64 %t161, -1
%t163 = ashr i64 513, 1
%t164 = ashr i64 %t162, 1
%t165 = mul i64 %t163, %t164
%t166 = shl i64 %t165, 1
%t167 = or i64 %t166, 1
%t168 = add i64 203, %t167
%t169 = add i64 %t168, -1
%t170 = ashr i64 513, 1
%t171 = ashr i64 %t169, 1
%t172 = mul i64 %t170, %t171
%t173 = shl i64 %t172, 1
%t174 = or i64 %t173, 1
%t175 = add i64 215, %t174
%t176 = add i64 %t175, -1
%t177 = ashr i64 513, 1
%t178 = ashr i64 %t176, 1
%t179 = mul i64 %t177, %t178
%t180 = shl i64 %t179, 1
%t181 = or i64 %t180, 1
%t182 = add i64 65, %t181
%t183 = add i64 %t182, -1
%t184 = call i64 @ax_spack(i64 %t183, i64 13)
%ks.s185 = alloca i64
store i64 %t184, i64* %ks.s185
%t186 = call i64 @ax_spack(i64 247, i64 3)
%t187 = load i64, i64* %v.a
%t188 = ashr i64 17, 1
%t189 = inttoptr i64 %t187 to i8*
%t190 = getelementptr i8, i8* %t189, i64 %t188
%t191 = bitcast i8* %t190 to i64*
%t192 = load i64, i64* %t191
%t193 = shl i64 %t192, 1
%t194 = or i64 %t193, 1
%t195 = call i64 @ax_int_to_str(i64 %t194)
%t196 = call i64 @ax_concat(i64 %t186, i64 %t195)
%t197 = load i64, i64* %ks.s185
%t198 = call i64 @ax_concat(i64 %t196, i64 %t197)
store i64 %t198, i64* %res31
br label %end31
end31:
%t199 = load i64, i64* %res31
store i64 %t199, i64* %res26
br label %end26
else26:
%t200 = load i64, i64* %v.a
%t201 = ashr i64 49, 1
%t202 = inttoptr i64 %t200 to i8*
%t203 = getelementptr i8, i8* %t202, i64 %t201
%t204 = bitcast i8* %t203 to i64*
%t205 = load i64, i64* %t204
%t206 = load i64, i64* %v.a
%t207 = ashr i64 17, 1
%t208 = inttoptr i64 %t206 to i8*
%t209 = getelementptr i8, i8* %t208, i64 %t207
%t210 = bitcast i8* %t209 to i64*
%t211 = load i64, i64* %t210
%t212 = shl i64 %t211, 1
%t213 = or i64 %t212, 1
%t214 = call i64 @ax_spack(i64 1, i64 1)
%t215 = call i64 @ax_rd_items(i64 %t205, i64 1, i64 1, i64 %t213, i64 %t214)
%inner.s216 = alloca i64
store i64 %t215, i64* %inner.s216
%t217 = call i64 @ax_spack(i64 183, i64 3)
%t218 = load i64, i64* %inner.s216
%t219 = call i64 @ax_concat(i64 %t217, i64 %t218)
%t220 = call i64 @ax_spack(i64 187, i64 3)
%t221 = call i64 @ax_concat(i64 %t219, i64 %t220)
store i64 %t221, i64* %res26
br label %end26
end26:
%t222 = load i64, i64* %res26
store i64 %t222, i64* %res21
br label %end21
else21:
%t223 = load i64, i64* %v.a
store i64 %t223, i64* %res21
br label %end21
end21:
%t224 = load i64, i64* %res21
store i64 %t224, i64* %res5
br label %end5
end5:
%t225 = load i64, i64* %res5
ret i64 %t225
}
define i64 @ax_rgn_cross_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 62719230438817987, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 18257274057546461, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 55803285656355565, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 18235172292320997, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 64399359198548201, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 64431788787031757, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 66110079033201347, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 25404159868192989, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 57118335610962497, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 18228652062065243, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 64399396176060129, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 56546640811189313, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 65373511962642635, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 59328319354620625, i64 15)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%t29 = call i64 @ax_spack(i64 64431659971171047, i64 15)
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%t31 = call i64 @ax_spack(i64 63273476472492739, i64 15)
%t32 = call i64 @ax_concat(i64 %t30, i64 %t31)
%t33 = call i64 @ax_spack(i64 65555361023836889, i64 15)
%t34 = call i64 @ax_concat(i64 %t32, i64 %t33)
%t35 = call i64 @ax_spack(i64 65544990185150659, i64 15)
%t36 = call i64 @ax_concat(i64 %t34, i64 %t35)
%t37 = call i64 @ax_spack(i64 61995734708797663, i64 15)
%t38 = call i64 @ax_concat(i64 %t36, i64 %t37)
%t39 = call i64 @ax_spack(i64 62182760938795211, i64 15)
%t40 = call i64 @ax_concat(i64 %t38, i64 %t39)
%t41 = call i64 @ax_spack(i64 27121260475600961, i64 15)
%t42 = call i64 @ax_concat(i64 %t40, i64 %t41)
%t43 = call i64 @ax_spack(i64 64389876306831971, i64 15)
%t44 = call i64 @ax_concat(i64 %t42, i64 %t43)
%t45 = call i64 @ax_spack(i64 55438288331262697, i64 15)
%t46 = call i64 @ax_concat(i64 %t44, i64 %t45)
%t47 = call i64 @ax_spack(i64 87281917155, i64 11)
%t48 = call i64 @ax_concat(i64 %t46, i64 %t47)
%m.s49 = alloca i64
store i64 %t48, i64* %m.s49
%t50 = load i64, i64* %m.s49
%t51 = call i64 @ax_print(i64 %t50)
%p.s52 = alloca i64
store i64 %t51, i64* %p.s52
%t53 = ashr i64 3, 1
%t54 = trunc i64 %t53 to i32
call void @exit(i32 %t54)
unreachable
sxd55:
ret i64 1
}
define i64 @ax_rres_copy(i64 %p0, i64 %p1) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%d.a = alloca i64
store i64 %p1, i64* %d.a
%t0 = load i64, i64* %v.a
%t1 = and i64 %t0, 1
%t2 = shl i64 %t1, 1
%t3 = or i64 %t2, 1
%t4 = icmp ne i64 %t3, 1
%res5 = alloca i64
br i1 %t4, label %then5, label %else5
then5:
%t6 = load i64, i64* %v.a
store i64 %t6, i64* %res5
br label %end5
else5:
%t7 = load i64, i64* %d.a
%t8 = icmp sgt i64 %t7, 20001
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%res13 = alloca i64
br i1 %t12, label %then13, label %else13
then13:
%t14 = call i64 @ax_rres_cycle_die()
store i64 %t14, i64* %res13
br label %end13
else13:
%t15 = load i64, i64* %v.a
%t16 = ashr i64 1, 1
%t17 = inttoptr i64 %t15 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
%t20 = load i64, i64* %t19
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t.s23 = alloca i64
store i64 %t22, i64* %t.s23
%t24 = load i64, i64* %t.s23
%t25 = sub i64 %t24, 3
%t26 = add i64 %t25, 1
%t27 = icmp ne i64 %t26, 1
%res28 = alloca i64
br i1 %t27, label %then28, label %else28
then28:
%t29 = load i64, i64* %t.s23
%t30 = sub i64 %t29, 5
%t31 = add i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %t.s23
%t35 = sub i64 %t34, 7
%t36 = add i64 %t35, 1
%t37 = icmp ne i64 %t36, 1
%res38 = alloca i64
br i1 %t37, label %then38, label %else38
then38:
%t39 = load i64, i64* %t.s23
%t40 = sub i64 %t39, 9
%t41 = add i64 %t40, 1
%t42 = icmp ne i64 %t41, 1
%res43 = alloca i64
br i1 %t42, label %then43, label %else43
then43:
%t44 = load i64, i64* %t.s23
%t45 = sub i64 %t44, 11
%t46 = add i64 %t45, 1
%t47 = icmp ne i64 %t46, 1
%res48 = alloca i64
br i1 %t47, label %then48, label %else48
then48:
%t49 = load i64, i64* %t.s23
%t50 = sub i64 %t49, 13
%t51 = add i64 %t50, 1
%t52 = icmp ne i64 %t51, 1
%res53 = alloca i64
br i1 %t52, label %then53, label %else53
then53:
%t54 = load i64, i64* %v.a
store i64 %t54, i64* %res53
br label %end53
else53:
%t55 = ashr i64 33, 1
%t56 = call i8* @malloc(i64 %t55)
%t57 = ptrtoint i8* %t56 to i64
%c.s58 = alloca i64
store i64 %t57, i64* %c.s58
%t59 = load i64, i64* %c.s58
%t60 = ashr i64 13, 1
%t61 = ashr i64 1, 1
%t62 = inttoptr i64 %t59 to i8*
%t63 = getelementptr i8, i8* %t62, i64 %t61
%t64 = bitcast i8* %t63 to i64*
store i64 %t60, i64* %t64
%$stmt$14380.s65 = alloca i64
store i64 %t59, i64* %$stmt$14380.s65
%t66 = load i64, i64* %c.s58
%t67 = load i64, i64* %v.a
%t68 = ashr i64 17, 1
%t69 = inttoptr i64 %t67 to i8*
%t70 = getelementptr i8, i8* %t69, i64 %t68
%t71 = bitcast i8* %t70 to i64*
%t72 = load i64, i64* %t71
%t73 = ashr i64 17, 1
%t74 = inttoptr i64 %t66 to i8*
%t75 = getelementptr i8, i8* %t74, i64 %t73
%t76 = bitcast i8* %t75 to i64*
store i64 %t72, i64* %t76
%$stmt$14391.s77 = alloca i64
store i64 %t66, i64* %$stmt$14391.s77
%t78 = load i64, i64* %c.s58
store i64 %t78, i64* %res53
br label %end53
end53:
%t79 = load i64, i64* %res53
store i64 %t79, i64* %res48
br label %end48
else48:
%t80 = call i64 @ax_rres_undef_die()
store i64 %t80, i64* %res48
br label %end48
end48:
%t81 = load i64, i64* %res48
store i64 %t81, i64* %res43
br label %end43
else43:
%t82 = load i64, i64* %v.a
%t83 = ashr i64 17, 1
%t84 = inttoptr i64 %t82 to i8*
%t85 = getelementptr i8, i8* %t84, i64 %t83
%t86 = bitcast i8* %t85 to i64*
%t87 = load i64, i64* %t86
%t88 = call i64 @ax_spack(i64 3437937737, i64 9)
%t89 = call i64 @ax_str_eq(i64 %t87, i64 %t88)
%t90 = icmp ne i64 %t89, 1
%res91 = alloca i64
br i1 %t90, label %then91, label %else91
then91:
%t92 = call i64 @ax_rres_undef_die()
store i64 %t92, i64* %res91
br label %end91
else91:
%t93 = load i64, i64* %v.a
%t94 = ashr i64 33, 1
%t95 = inttoptr i64 %t93 to i8*
%t96 = getelementptr i8, i8* %t95, i64 %t94
%t97 = bitcast i8* %t96 to i64*
%t98 = load i64, i64* %t97
%t99 = shl i64 %t98, 1
%t100 = or i64 %t99, 1
%n.s101 = alloca i64
store i64 %t100, i64* %n.s101
%t102 = load i64, i64* %v.a
%t103 = ashr i64 17, 1
%t104 = inttoptr i64 %t102 to i8*
%t105 = getelementptr i8, i8* %t104, i64 %t103
%t106 = bitcast i8* %t105 to i64*
%t107 = load i64, i64* %t106
%t108 = load i64, i64* %d.a
%t109 = add i64 %t108, 3
%t110 = add i64 %t109, -1
%t111 = call i64 @ax_rres_copy(i64 %t107, i64 %t110)
%t112 = load i64, i64* %n.s101
%t113 = call i64 @ax_ctor(i64 %t111, i64 %t112, i64 1, i64 1, i64 1)
%out.s114 = alloca i64
store i64 %t113, i64* %out.s114
%t115 = load i64, i64* %v.a
%t116 = load i64, i64* %out.s114
%t117 = load i64, i64* %n.s101
%t118 = load i64, i64* %d.a
%t119 = call i64 @ax_rres_ctor_go(i64 %t115, i64 %t116, i64 1, i64 %t117, i64 %t118)
%w.s120 = alloca i64
store i64 %t119, i64* %w.s120
%t121 = load i64, i64* %out.s114
store i64 %t121, i64* %res91
br label %end91
end91:
%t122 = load i64, i64* %res91
store i64 %t122, i64* %res43
br label %end43
end43:
%t123 = load i64, i64* %res43
store i64 %t123, i64* %res38
br label %end38
else38:
%t124 = call i64 @ax_dict()
%out.s125 = alloca i64
store i64 %t124, i64* %out.s125
%t126 = load i64, i64* %v.a
%t127 = load i64, i64* %out.s125
%t128 = load i64, i64* %v.a
%t129 = ashr i64 17, 1
%t130 = inttoptr i64 %t128 to i8*
%t131 = getelementptr i8, i8* %t130, i64 %t129
%t132 = bitcast i8* %t131 to i64*
%t133 = load i64, i64* %t132
%t134 = shl i64 %t133, 1
%t135 = or i64 %t134, 1
%t136 = load i64, i64* %d.a
%t137 = call i64 @ax_rres_dict_go(i64 %t126, i64 %t127, i64 1, i64 %t135, i64 %t136)
%w.s138 = alloca i64
store i64 %t137, i64* %w.s138
%t139 = load i64, i64* %out.s125
store i64 %t139, i64* %res38
br label %end38
end38:
%t140 = load i64, i64* %res38
store i64 %t140, i64* %res33
br label %end33
else33:
%t141 = call i64 @ax_list()
%out.s142 = alloca i64
store i64 %t141, i64* %out.s142
%t143 = load i64, i64* %v.a
%t144 = load i64, i64* %out.s142
%t145 = load i64, i64* %v.a
%t146 = ashr i64 17, 1
%t147 = inttoptr i64 %t145 to i8*
%t148 = getelementptr i8, i8* %t147, i64 %t146
%t149 = bitcast i8* %t148 to i64*
%t150 = load i64, i64* %t149
%t151 = shl i64 %t150, 1
%t152 = or i64 %t151, 1
%t153 = load i64, i64* %d.a
%t154 = call i64 @ax_rres_list_go(i64 %t143, i64 %t144, i64 1, i64 %t152, i64 %t153)
%w.s155 = alloca i64
store i64 %t154, i64* %w.s155
%t156 = load i64, i64* %out.s142
store i64 %t156, i64* %res33
br label %end33
end33:
%t157 = load i64, i64* %res33
store i64 %t157, i64* %res28
br label %end28
else28:
%t158 = load i64, i64* %v.a
%t159 = ashr i64 17, 1
%t160 = inttoptr i64 %t158 to i8*
%t161 = getelementptr i8, i8* %t160, i64 %t159
%t162 = bitcast i8* %t161 to i64*
%t163 = load i64, i64* %t162
%t164 = shl i64 %t163, 1
%t165 = or i64 %t164, 1
%n.s166 = alloca i64
store i64 %t165, i64* %n.s166
%t167 = load i64, i64* %n.s166
%t168 = call i64 @ax_str_alloc(i64 %t167)
%out.s169 = alloca i64
store i64 %t168, i64* %out.s169
%t170 = load i64, i64* %n.s166
%t171 = icmp sgt i64 %t170, 1
%t172 = zext i1 %t171 to i64
%t173 = shl i64 %t172, 1
%t174 = or i64 %t173, 1
%t175 = icmp ne i64 %t174, 1
%res176 = alloca i64
br i1 %t175, label %then176, label %else176
then176:
%t177 = load i64, i64* %v.a
%t178 = ashr i64 33, 1
%t179 = inttoptr i64 %t177 to i8*
%t180 = getelementptr i8, i8* %t179, i64 %t178
%t181 = bitcast i8* %t180 to i64*
%t182 = load i64, i64* %t181
%t183 = load i64, i64* %out.s169
%t184 = ashr i64 33, 1
%t185 = inttoptr i64 %t183 to i8*
%t186 = getelementptr i8, i8* %t185, i64 %t184
%t187 = bitcast i8* %t186 to i64*
%t188 = load i64, i64* %t187
%t189 = load i64, i64* %n.s166
%t190 = call i64 @ax_copy(i64 %t182, i64 1, i64 %t188, i64 1, i64 %t189)
store i64 %t190, i64* %res176
br label %end176
else176:
store i64 1, i64* %res176
br label %end176
end176:
%t191 = load i64, i64* %res176
%cp.s192 = alloca i64
store i64 %t191, i64* %cp.s192
%t193 = load i64, i64* %out.s169
store i64 %t193, i64* %res28
br label %end28
end28:
%t194 = load i64, i64* %res28
store i64 %t194, i64* %res13
br label %end13
end13:
%t195 = load i64, i64* %res13
store i64 %t195, i64* %res5
br label %end5
end5:
%t196 = load i64, i64* %res5
ret i64 %t196
}
define i64 @ax_rres_ctor_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%out.a = alloca i64
store i64 %p1, i64* %out.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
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
%t8 = load i64, i64* %out.a
%t9 = load i64, i64* %i.a
%t10 = load i64, i64* %src.a
%t11 = load i64, i64* %i.a
%t12 = ashr i64 %t11, 1
%t13 = ashr i64 17, 1
%t14 = mul i64 %t12, %t13
%t15 = shl i64 %t14, 1
%t16 = or i64 %t15, 1
%t17 = add i64 49, %t16
%t18 = add i64 %t17, -1
%t19 = ashr i64 %t18, 1
%t20 = inttoptr i64 %t10 to i8*
%t21 = getelementptr i8, i8* %t20, i64 %t19
%t22 = bitcast i8* %t21 to i64*
%t23 = load i64, i64* %t22
%t24 = load i64, i64* %d.a
%t25 = add i64 %t24, 3
%t26 = add i64 %t25, -1
%t27 = call i64 @ax_rres_copy(i64 %t23, i64 %t26)
%t28 = call i64 @ax_ctor_set(i64 %t8, i64 %t9, i64 %t27)
%u.s29 = alloca i64
store i64 %t28, i64* %u.s29
%t30 = load i64, i64* %src.a
%t31 = load i64, i64* %out.a
%t32 = load i64, i64* %i.a
%t33 = add i64 %t32, 3
%t34 = add i64 %t33, -1
%t35 = load i64, i64* %n.a
%t36 = load i64, i64* %d.a
%t37 = call i64 @ax_rres_ctor_go(i64 %t30, i64 %t31, i64 %t34, i64 %t35, i64 %t36)
store i64 %t37, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t38 = load i64, i64* %res7
ret i64 %t38
}
define i64 @ax_rres_cycle_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 53723095152642789, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 18270416861055717, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 57087641235542737, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 56366407241090625, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 54824127166996683, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 55803248436199649, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 62558667514889971, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 62717142950232293, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 61012754165587673, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 63273367075091161, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 18237508517293121, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 18270442395321031, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 61606619519175365, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 36679986149255391, i64 15)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%t29 = call i64 @ax_spack(i64 28827418380379273, i64 15)
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%t31 = call i64 @ax_spack(i64 67777096029716569, i64 15)
%t32 = call i64 @ax_concat(i64 %t30, i64 %t31)
%t33 = call i64 @ax_spack(i64 27686676754388059, i64 15)
%t34 = call i64 @ax_concat(i64 %t32, i64 %t33)
%t35 = call i64 @ax_spack(i64 1331809, i64 7)
%t36 = call i64 @ax_concat(i64 %t34, i64 %t35)
%m.s37 = alloca i64
store i64 %t36, i64* %m.s37
%t38 = load i64, i64* %m.s37
%t39 = call i64 @ax_print(i64 %t38)
%p.s40 = alloca i64
store i64 %t39, i64* %p.s40
%t41 = ashr i64 3, 1
%t42 = trunc i64 %t41 to i32
call void @exit(i32 %t42)
unreachable
sxd43:
ret i64 1
}
define i64 @ax_rres_dict_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%out.a = alloca i64
store i64 %p1, i64* %out.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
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
%t8 = load i64, i64* %src.a
%t9 = ashr i64 49, 1
%t10 = inttoptr i64 %t8 to i8*
%t11 = getelementptr i8, i8* %t10, i64 %t9
%t12 = bitcast i8* %t11 to i64*
%t13 = load i64, i64* %t12
%t14 = load i64, i64* %i.a
%t15 = ashr i64 %t14, 1
%t16 = ashr i64 17, 1
%t17 = mul i64 %t15, %t16
%t18 = shl i64 %t17, 1
%t19 = or i64 %t18, 1
%t20 = ashr i64 %t19, 1
%t21 = inttoptr i64 %t13 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
%t24 = load i64, i64* %t23
%t25 = load i64, i64* %d.a
%t26 = add i64 %t25, 3
%t27 = add i64 %t26, -1
%t28 = call i64 @ax_rres_copy(i64 %t24, i64 %t27)
%k.s29 = alloca i64
store i64 %t28, i64* %k.s29
%t30 = load i64, i64* %src.a
%t31 = ashr i64 65, 1
%t32 = inttoptr i64 %t30 to i8*
%t33 = getelementptr i8, i8* %t32, i64 %t31
%t34 = bitcast i8* %t33 to i64*
%t35 = load i64, i64* %t34
%t36 = load i64, i64* %i.a
%t37 = ashr i64 %t36, 1
%t38 = ashr i64 17, 1
%t39 = mul i64 %t37, %t38
%t40 = shl i64 %t39, 1
%t41 = or i64 %t40, 1
%t42 = ashr i64 %t41, 1
%t43 = inttoptr i64 %t35 to i8*
%t44 = getelementptr i8, i8* %t43, i64 %t42
%t45 = bitcast i8* %t44 to i64*
%t46 = load i64, i64* %t45
%t47 = load i64, i64* %d.a
%t48 = add i64 %t47, 3
%t49 = add i64 %t48, -1
%t50 = call i64 @ax_rres_copy(i64 %t46, i64 %t49)
%v.s51 = alloca i64
store i64 %t50, i64* %v.s51
%t52 = load i64, i64* %out.a
%t53 = load i64, i64* %k.s29
%t54 = load i64, i64* %v.s51
%t55 = call i64 @ax_insert(i64 %t52, i64 %t53, i64 %t54)
%u.s56 = alloca i64
store i64 %t55, i64* %u.s56
%t57 = load i64, i64* %src.a
%t58 = load i64, i64* %out.a
%t59 = load i64, i64* %i.a
%t60 = add i64 %t59, 3
%t61 = add i64 %t60, -1
%t62 = load i64, i64* %n.a
%t63 = load i64, i64* %d.a
%t64 = call i64 @ax_rres_dict_go(i64 %t57, i64 %t58, i64 %t61, i64 %t62, i64 %t63)
store i64 %t64, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t65 = load i64, i64* %res7
ret i64 %t65
}
define i64 @ax_rres_list_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3, i64 %p4) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%out.a = alloca i64
store i64 %p1, i64* %out.a
%i.a = alloca i64
store i64 %p2, i64* %i.a
%n.a = alloca i64
store i64 %p3, i64* %n.a
%d.a = alloca i64
store i64 %p4, i64* %d.a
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
%t8 = load i64, i64* %out.a
%t9 = load i64, i64* %src.a
%t10 = ashr i64 49, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%t15 = load i64, i64* %i.a
%t16 = ashr i64 %t15, 1
%t17 = ashr i64 17, 1
%t18 = mul i64 %t16, %t17
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = ashr i64 %t20, 1
%t22 = inttoptr i64 %t14 to i8*
%t23 = getelementptr i8, i8* %t22, i64 %t21
%t24 = bitcast i8* %t23 to i64*
%t25 = load i64, i64* %t24
%t26 = load i64, i64* %d.a
%t27 = add i64 %t26, 3
%t28 = add i64 %t27, -1
%t29 = call i64 @ax_rres_copy(i64 %t25, i64 %t28)
%t30 = call i64 @ax_push(i64 %t8, i64 %t29)
%p.s31 = alloca i64
store i64 %t30, i64* %p.s31
%t32 = load i64, i64* %src.a
%t33 = load i64, i64* %out.a
%t34 = load i64, i64* %i.a
%t35 = add i64 %t34, 3
%t36 = add i64 %t35, -1
%t37 = load i64, i64* %n.a
%t38 = load i64, i64* %d.a
%t39 = call i64 @ax_rres_list_go(i64 %t32, i64 %t33, i64 %t36, i64 %t37, i64 %t38)
store i64 %t39, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t40 = load i64, i64* %res7
ret i64 %t40
}
define i64 @ax_rres_undef_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 53723095152642789, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 18270416861055717, i64 15)
%t4 = call i64 @ax_concat(i64 %t2, i64 %t3)
%t5 = call i64 @ax_spack(i64 18270442395321031, i64 15)
%t6 = call i64 @ax_concat(i64 %t4, i64 %t5)
%t7 = call i64 @ax_spack(i64 57113989147976929, i64 15)
%t8 = call i64 @ax_concat(i64 %t6, i64 %t7)
%t9 = call i64 @ax_spack(i64 64984267263885889, i64 15)
%t10 = call i64 @ax_concat(i64 %t8, i64 %t9)
%t11 = call i64 @ax_spack(i64 18266041730393323, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_spack(i64 54835122216289353, i64 15)
%t14 = call i64 @ax_concat(i64 %t12, i64 %t13)
%t15 = call i64 @ax_spack(i64 18113632837093597, i64 15)
%t16 = call i64 @ax_concat(i64 %t14, i64 %t15)
%t17 = call i64 @ax_spack(i64 57109642876076743, i64 15)
%t18 = call i64 @ax_concat(i64 %t16, i64 %t17)
%t19 = call i64 @ax_spack(i64 55240489651429095, i64 15)
%t20 = call i64 @ax_concat(i64 %t18, i64 %t19)
%t21 = call i64 @ax_spack(i64 18268268838833387, i64 15)
%t22 = call i64 @ax_concat(i64 %t20, i64 %t21)
%t23 = call i64 @ax_spack(i64 18237342761534171, i64 15)
%t24 = call i64 @ax_concat(i64 %t22, i64 %t23)
%t25 = call i64 @ax_spack(i64 25575597481577189, i64 15)
%t26 = call i64 @ax_concat(i64 %t24, i64 %t25)
%t27 = call i64 @ax_spack(i64 61026042527669451, i64 15)
%t28 = call i64 @ax_concat(i64 %t26, i64 %t27)
%t29 = call i64 @ax_spack(i64 55392177118169291, i64 15)
%t30 = call i64 @ax_concat(i64 %t28, i64 %t29)
%t31 = call i64 @ax_spack(i64 58802160101020395, i64 15)
%t32 = call i64 @ax_concat(i64 %t30, i64 %t31)
%t33 = call i64 @ax_spack(i64 57116161999651019, i64 15)
%t34 = call i64 @ax_concat(i64 %t32, i64 %t33)
%t35 = call i64 @ax_spack(i64 56526884534148673, i64 15)
%t36 = call i64 @ax_concat(i64 %t34, i64 %t35)
%t37 = call i64 @ax_spack(i64 64247534522482891, i64 15)
%t38 = call i64 @ax_concat(i64 %t36, i64 %t37)
%t39 = call i64 @ax_spack(i64 22589315512192715, i64 15)
%t40 = call i64 @ax_concat(i64 %t38, i64 %t39)
%t41 = call i64 @ax_spack(i64 29944513508444291, i64 15)
%t42 = call i64 @ax_concat(i64 %t40, i64 %t41)
%t43 = call i64 @ax_spack(i64 57114014504736871, i64 15)
%t44 = call i64 @ax_concat(i64 %t42, i64 %t43)
%t45 = call i64 @ax_spack(i64 26145033406405361, i64 15)
%t46 = call i64 @ax_concat(i64 %t44, i64 %t45)
%t47 = call i64 @ax_spack(i64 340942947, i64 9)
%t48 = call i64 @ax_concat(i64 %t46, i64 %t47)
%m.s49 = alloca i64
store i64 %t48, i64* %m.s49
%t50 = load i64, i64* %m.s49
%t51 = call i64 @ax_print(i64 %t50)
%p.s52 = alloca i64
store i64 %t51, i64* %p.s52
%t53 = ashr i64 3, 1
%t54 = trunc i64 %t53 to i32
call void @exit(i32 %t54)
unreachable
sxd55:
ret i64 1
}
define i64 @ax_sb_go(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%buf.a = alloca i64
store i64 %p0, i64* %buf.a
%p.a = alloca i64
store i64 %p1, i64* %p.a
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
%t8 = load i64, i64* %buf.a
%t9 = load i64, i64* %i.a
%t10 = load i64, i64* %p.a
%t11 = ashr i64 %t10, 1
%t12 = ashr i64 513, 1
%t13 = srem i64 %t11, %t12
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = ashr i64 %t15, 1
%t17 = trunc i64 %t16 to i8
%t18 = ashr i64 %t9, 1
%t19 = inttoptr i64 %t8 to i8*
%t20 = getelementptr i8, i8* %t19, i64 %t18
store i8 %t17, i8* %t20
%s.s21 = alloca i64
store i64 %t8, i64* %s.s21
%t22 = load i64, i64* %buf.a
%t23 = load i64, i64* %p.a
%t24 = ashr i64 %t23, 1
%t25 = ashr i64 513, 1
%t26 = sdiv i64 %t24, %t25
%t27 = shl i64 %t26, 1
%t28 = or i64 %t27, 1
%t29 = load i64, i64* %i.a
%t30 = add i64 %t29, 3
%t31 = add i64 %t30, -1
%t32 = load i64, i64* %n.a
%t33 = call i64 @ax_sb_go(i64 %t22, i64 %t28, i64 %t31, i64 %t32)
store i64 %t33, i64* %res7
br label %end7
else7:
store i64 1, i64* %res7
br label %end7
end7:
%t34 = load i64, i64* %res7
ret i64 %t34
}
define i64 @ax_set(i64 %p0, i64 %p1, i64 %p2) {
entry:
%l.a = alloca i64
store i64 %p0, i64* %l.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%x.a = alloca i64
store i64 %p2, i64* %x.a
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
%t17 = load i64, i64* %len.s8
%t18 = icmp slt i64 %t16, %t17
%t19 = zext i1 %t18 to i64
%t20 = shl i64 %t19, 1
%t21 = or i64 %t20, 1
%t22 = icmp ne i64 %t21, 1
%res23 = alloca i64
br i1 %t22, label %then23, label %else23
then23:
%t24 = load i64, i64* %l.a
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
%t36 = load i64, i64* %x.a
%t37 = ashr i64 %t35, 1
%t38 = inttoptr i64 %t29 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
store i64 %t36, i64* %t40
store i64 %t29, i64* %res23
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
%g.s43 = alloca i64
store i64 %t42, i64* %g.s43
%t44 = load i64, i64* %l.a
ret i64 %t44
}
define i64 @ax_slc(i64 %p0, i64 %p1) {
entry:
%x.a = alloca i64
store i64 %p0, i64* %x.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %x.a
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
%t7 = load i64, i64* %n.a
%t8 = load i64, i64* %x.a
%t9 = icmp slt i64 %t7, %t8
%t10 = zext i1 %t9 to i64
%t11 = shl i64 %t10, 1
%t12 = or i64 %t11, 1
%t13 = icmp ne i64 %t12, 1
%res14 = alloca i64
br i1 %t13, label %then14, label %else14
then14:
%t15 = load i64, i64* %n.a
store i64 %t15, i64* %res14
br label %end14
else14:
%t16 = load i64, i64* %x.a
store i64 %t16, i64* %res14
br label %end14
end14:
%t17 = load i64, i64* %res14
store i64 %t17, i64* %res6
br label %end6
end6:
%t18 = load i64, i64* %res6
ret i64 %t18
}
define i64 @ax_slc_die() {
entry:
%t0 = call i64 @ax_spack(i64 18142924850390219, i64 15)
%t1 = call i64 @ax_spack(i64 62558684493043943, i64 15)
%t2 = call i64 @ax_concat(i64 %t0, i64 %t1)
%t3 = call i64 @ax_spack(i64 62169532436988125, i64 15)
%t4 = call i64 @ax_spack(i64 62729744955254363, i64 15)
%t5 = call i64 @ax_concat(i64 %t3, i64 %t4)
%t6 = call i64 @ax_concat(i64 %t2, i64 %t5)
%t7 = call i64 @ax_spack(i64 18270476586998493, i64 15)
%t8 = call i64 @ax_spack(i64 18142813381772013, i64 15)
%t9 = call i64 @ax_concat(i64 %t7, i64 %t8)
%t10 = call i64 @ax_spack(i64 55963874406489821, i64 15)
%t11 = call i64 @ax_spack(i64 62138739839090891, i64 15)
%t12 = call i64 @ax_concat(i64 %t10, i64 %t11)
%t13 = call i64 @ax_concat(i64 %t9, i64 %t12)
%t14 = call i64 @ax_concat(i64 %t6, i64 %t13)
%t15 = call i64 @ax_spack(i64 36679986652304105, i64 15)
%t16 = call i64 @ax_spack(i64 31635571077719177, i64 15)
%t17 = call i64 @ax_concat(i64 %t15, i64 %t16)
%t18 = call i64 @ax_spack(i64 5203, i64 5)
%t19 = call i64 @ax_concat(i64 %t17, i64 %t18)
%t20 = call i64 @ax_concat(i64 %t14, i64 %t19)
ret i64 %t20
}
define i64 @ax_slice_from(i64 %p0, i64 %p1) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%a.a = alloca i64
store i64 %p1, i64* %a.a
%t0 = load i64, i64* %c.a
%t1 = ashr i64 1, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%tg.s8 = alloca i64
store i64 %t7, i64* %tg.s8
%t9 = load i64, i64* %tg.s8
%t10 = sub i64 %t9, 3
%t11 = add i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%res13 = alloca i64
br i1 %t12, label %then13, label %else13
then13:
%t14 = load i64, i64* %tg.s8
%t15 = sub i64 %t14, 5
%t16 = add i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = call i64 @ax_slc_die()
%t20 = call i64 @ax_print(i64 %t19)
%p.s21 = alloca i64
store i64 %t20, i64* %p.s21
store i64 1, i64* %res18
br label %end18
else18:
%t22 = load i64, i64* %c.a
%t23 = load i64, i64* %a.a
%t24 = load i64, i64* %c.a
%t25 = ashr i64 17, 1
%t26 = inttoptr i64 %t24 to i8*
%t27 = getelementptr i8, i8* %t26, i64 %t25
%t28 = bitcast i8* %t27 to i64*
%t29 = load i64, i64* %t28
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = call i64 @ax_slice_of(i64 %t22, i64 %t23, i64 %t31)
store i64 %t32, i64* %res18
br label %end18
end18:
%t33 = load i64, i64* %res18
store i64 %t33, i64* %res13
br label %end13
else13:
%t34 = load i64, i64* %c.a
%t35 = load i64, i64* %a.a
%t36 = load i64, i64* %c.a
%t37 = ashr i64 17, 1
%t38 = inttoptr i64 %t36 to i8*
%t39 = getelementptr i8, i8* %t38, i64 %t37
%t40 = bitcast i8* %t39 to i64*
%t41 = load i64, i64* %t40
%t42 = shl i64 %t41, 1
%t43 = or i64 %t42, 1
%t44 = call i64 @ax_slice_of(i64 %t34, i64 %t35, i64 %t43)
store i64 %t44, i64* %res13
br label %end13
end13:
%t45 = load i64, i64* %res13
ret i64 %t45
}
define i64 @ax_slice_lgo(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%i.a = alloca i64
store i64 %p1, i64* %i.a
%hi.a = alloca i64
store i64 %p2, i64* %hi.a
%acc.a = alloca i64
store i64 %p3, i64* %acc.a
%t0 = load i64, i64* %i.a
%t1 = load i64, i64* %hi.a
%t2 = icmp slt i64 %t0, %t1
%t3 = zext i1 %t2 to i64
%t4 = shl i64 %t3, 1
%t5 = or i64 %t4, 1
%t6 = icmp ne i64 %t5, 1
%res7 = alloca i64
br i1 %t6, label %then7, label %else7
then7:
%t8 = load i64, i64* %c.a
%t9 = load i64, i64* %i.a
%t10 = add i64 %t9, 3
%t11 = add i64 %t10, -1
%t12 = load i64, i64* %hi.a
%t13 = load i64, i64* %acc.a
%t14 = load i64, i64* %c.a
%t15 = load i64, i64* %i.a
%t16 = call i64 @ax_list_get(i64 %t14, i64 %t15)
%t17 = call i64 @ax_push(i64 %t13, i64 %t16)
%t18 = call i64 @ax_slice_lgo(i64 %t8, i64 %t11, i64 %t12, i64 %t17)
store i64 %t18, i64* %res7
br label %end7
else7:
%t19 = load i64, i64* %acc.a
store i64 %t19, i64* %res7
br label %end7
end7:
%t20 = load i64, i64* %res7
ret i64 %t20
}
define i64 @ax_slice_of(i64 %p0, i64 %p1, i64 %p2) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%a.a = alloca i64
store i64 %p1, i64* %a.a
%b.a = alloca i64
store i64 %p2, i64* %b.a
%t0 = load i64, i64* %c.a
%t1 = ashr i64 1, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%tg.s8 = alloca i64
store i64 %t7, i64* %tg.s8
%t9 = load i64, i64* %tg.s8
%t10 = sub i64 %t9, 3
%t11 = add i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%res13 = alloca i64
br i1 %t12, label %then13, label %else13
then13:
%t14 = load i64, i64* %tg.s8
%t15 = sub i64 %t14, 5
%t16 = add i64 %t15, 1
%t17 = icmp ne i64 %t16, 1
%res18 = alloca i64
br i1 %t17, label %then18, label %else18
then18:
%t19 = call i64 @ax_slc_die()
%t20 = call i64 @ax_print(i64 %t19)
%p.s21 = alloca i64
store i64 %t20, i64* %p.s21
store i64 1, i64* %res18
br label %end18
else18:
%t22 = load i64, i64* %c.a
%t23 = ashr i64 17, 1
%t24 = inttoptr i64 %t22 to i8*
%t25 = getelementptr i8, i8* %t24, i64 %t23
%t26 = bitcast i8* %t25 to i64*
%t27 = load i64, i64* %t26
%t28 = shl i64 %t27, 1
%t29 = or i64 %t28, 1
%n.s30 = alloca i64
store i64 %t29, i64* %n.s30
%t31 = load i64, i64* %c.a
%t32 = load i64, i64* %a.a
%t33 = load i64, i64* %n.s30
%t34 = call i64 @ax_slc(i64 %t32, i64 %t33)
%t35 = load i64, i64* %b.a
%t36 = load i64, i64* %n.s30
%t37 = call i64 @ax_slc(i64 %t35, i64 %t36)
%t38 = call i64 @ax_list()
%t39 = call i64 @ax_slice_lgo(i64 %t31, i64 %t34, i64 %t37, i64 %t38)
store i64 %t39, i64* %res18
br label %end18
end18:
%t40 = load i64, i64* %res18
store i64 %t40, i64* %res13
br label %end13
else13:
%t41 = load i64, i64* %c.a
%t42 = load i64, i64* %a.a
%t43 = load i64, i64* %b.a
%t44 = call i64 @ax_slice_str(i64 %t41, i64 %t42, i64 %t43)
store i64 %t44, i64* %res13
br label %end13
end13:
%t45 = load i64, i64* %res13
ret i64 %t45
}
define i64 @ax_slice_str(i64 %p0, i64 %p1, i64 %p2) {
entry:
%c.a = alloca i64
store i64 %p0, i64* %c.a
%a.a = alloca i64
store i64 %p1, i64* %a.a
%b.a = alloca i64
store i64 %p2, i64* %b.a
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
%t9 = load i64, i64* %a.a
%t10 = load i64, i64* %n.s8
%t11 = call i64 @ax_slc(i64 %t9, i64 %t10)
%lo.s12 = alloca i64
store i64 %t11, i64* %lo.s12
%t13 = load i64, i64* %b.a
%t14 = load i64, i64* %n.s8
%t15 = call i64 @ax_slc(i64 %t13, i64 %t14)
%hi.s16 = alloca i64
store i64 %t15, i64* %hi.s16
%t17 = load i64, i64* %hi.s16
%t18 = load i64, i64* %lo.s12
%t19 = icmp sgt i64 %t17, %t18
%t20 = zext i1 %t19 to i64
%t21 = shl i64 %t20, 1
%t22 = or i64 %t21, 1
%t23 = icmp ne i64 %t22, 1
%res24 = alloca i64
br i1 %t23, label %then24, label %else24
then24:
%t25 = load i64, i64* %c.a
%t26 = load i64, i64* %lo.s12
%t27 = load i64, i64* %hi.s16
%t28 = load i64, i64* %lo.s12
%t29 = sub i64 %t27, %t28
%t30 = add i64 %t29, 1
%t31 = call i64 @ax_substr(i64 %t25, i64 %t26, i64 %t30)
store i64 %t31, i64* %res24
br label %end24
else24:
%t32 = call i64 @ax_str_alloc(i64 1)
store i64 %t32, i64* %res24
br label %end24
end24:
%t33 = load i64, i64* %res24
ret i64 %t33
}
define i64 @ax_spack(i64 %p0, i64 %p1) {
entry:
%p.a = alloca i64
store i64 %p0, i64* %p.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = call i64 @ax_str_alloc(i64 %t0)
%out.s2 = alloca i64
store i64 %t1, i64* %out.s2
%t3 = load i64, i64* %out.s2
%t4 = ashr i64 33, 1
%t5 = inttoptr i64 %t3 to i8*
%t6 = getelementptr i8, i8* %t5, i64 %t4
%t7 = bitcast i8* %t6 to i64*
%t8 = load i64, i64* %t7
%t9 = load i64, i64* %p.a
%t10 = load i64, i64* %n.a
%t11 = call i64 @ax_sb_go(i64 %t8, i64 %t9, i64 1, i64 %t10)
%$stmt$9197.s12 = alloca i64
store i64 %t11, i64* %$stmt$9197.s12
%t13 = load i64, i64* %out.s2
ret i64 %t13
}
define i64 @ax_str2(i64 %p0, i64 %p1) {
entry:
%a.a = alloca i64
store i64 %p0, i64* %a.a
%b.a = alloca i64
store i64 %p1, i64* %b.a
%t0 = load i64, i64* %a.a
%t1 = call i64 @ax_isstr(i64 %t0)
%t2 = icmp ne i64 %t1, 1
%res3 = alloca i64
br i1 %t2, label %then3, label %else3
then3:
%t4 = load i64, i64* %b.a
%t5 = call i64 @ax_isstr(i64 %t4)
store i64 %t5, i64* %res3
br label %end3
else3:
store i64 1, i64* %res3
br label %end3
end3:
%t6 = load i64, i64* %res3
ret i64 %t6
}
define i64 @ax_str_alloc(i64 %p0) {
entry:
%n.a = alloca i64
store i64 %p0, i64* %n.a
%t0 = ashr i64 49, 1
%t1 = call i8* @malloc(i64 %t0)
%t2 = ptrtoint i8* %t1 to i64
%cell.s3 = alloca i64
store i64 %t2, i64* %cell.s3
%t4 = load i64, i64* %cell.s3
%t5 = ashr i64 3, 1
%t6 = ashr i64 1, 1
%t7 = inttoptr i64 %t4 to i8*
%t8 = getelementptr i8, i8* %t7, i64 %t6
%t9 = bitcast i8* %t8 to i64*
store i64 %t5, i64* %t9
%$stmt$4868.s10 = alloca i64
store i64 %t4, i64* %$stmt$4868.s10
%t11 = load i64, i64* %cell.s3
%t12 = load i64, i64* %n.a
%t13 = ashr i64 %t12, 1
%t14 = ashr i64 17, 1
%t15 = inttoptr i64 %t11 to i8*
%t16 = getelementptr i8, i8* %t15, i64 %t14
%t17 = bitcast i8* %t16 to i64*
store i64 %t13, i64* %t17
%$stmt$4879.s18 = alloca i64
store i64 %t11, i64* %$stmt$4879.s18
%t19 = load i64, i64* %n.a
%t20 = icmp slt i64 %t19, 3
%t21 = zext i1 %t20 to i64
%t22 = shl i64 %t21, 1
%t23 = or i64 %t22, 1
%t24 = icmp ne i64 %t23, 1
%res25 = alloca i64
br i1 %t24, label %then25, label %else25
then25:
store i64 3, i64* %res25
br label %end25
else25:
%t26 = load i64, i64* %n.a
store i64 %t26, i64* %res25
br label %end25
end25:
%t27 = load i64, i64* %res25
%cap.s28 = alloca i64
store i64 %t27, i64* %cap.s28
%t29 = load i64, i64* %cap.s28
%t30 = ashr i64 %t29, 1
%t31 = call i8* @malloc(i64 %t30)
%t32 = ptrtoint i8* %t31 to i64
%buf.s33 = alloca i64
store i64 %t32, i64* %buf.s33
%t34 = load i64, i64* %cell.s3
%t35 = load i64, i64* %buf.s33
%t36 = ashr i64 33, 1
%t37 = inttoptr i64 %t34 to i8*
%t38 = getelementptr i8, i8* %t37, i64 %t36
%t39 = bitcast i8* %t38 to i64*
store i64 %t35, i64* %t39
%$stmt$4911.s40 = alloca i64
store i64 %t34, i64* %$stmt$4911.s40
%t41 = load i64, i64* %cell.s3
ret i64 %t41
}
define i64 @ax_str_eq(i64 %p0, i64 %p1) {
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
define i64 @ax_str_new(i64 %p0, i64 %p1) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%n.a = alloca i64
store i64 %p1, i64* %n.a
%t0 = load i64, i64* %n.a
%t1 = shl i64 %t0, 1
%t2 = or i64 %t1, 1
%nt.s3 = alloca i64
store i64 %t2, i64* %nt.s3
%t4 = load i64, i64* %nt.s3
%t5 = call i64 @ax_str_alloc(i64 %t4)
%cell.s6 = alloca i64
store i64 %t5, i64* %cell.s6
%t7 = load i64, i64* %nt.s3
%t8 = icmp sgt i64 %t7, 1
%t9 = zext i1 %t8 to i64
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
%t12 = icmp ne i64 %t11, 1
%res13 = alloca i64
br i1 %t12, label %then13, label %else13
then13:
%t14 = load i64, i64* %src.a
%t15 = load i64, i64* %cell.s6
%t16 = ashr i64 33, 1
%t17 = inttoptr i64 %t15 to i8*
%t18 = getelementptr i8, i8* %t17, i64 %t16
%t19 = bitcast i8* %t18 to i64*
%t20 = load i64, i64* %t19
%t21 = load i64, i64* %nt.s3
%t22 = call i64 @ax_copy(i64 %t14, i64 1, i64 %t20, i64 1, i64 %t21)
store i64 %t22, i64* %res13
br label %end13
else13:
store i64 1, i64* %res13
br label %end13
end13:
%t23 = load i64, i64* %res13
%cp.s24 = alloca i64
store i64 %t23, i64* %cp.s24
%t25 = load i64, i64* %cell.s6
ret i64 %t25
}
define i64 @ax_str_to_f64_bits(i64 %p0) {
entry:
%s.a = alloca i64
store i64 %p0, i64* %s.a
%t0 = load i64, i64* %s.a
%t1 = call i64 @ax_cstr(i64 %t0)
%cs.s2 = alloca i64
store i64 %t1, i64* %cs.s2
%t3 = load i64, i64* %cs.s2
%t4 = call i64 @ax_strtod_bits(i64 %t3)
%bits.s5 = alloca i64
store i64 %t4, i64* %bits.s5
%t6 = load i64, i64* %cs.s2
%t7 = inttoptr i64 %t6 to i8*
call void @free(i8* %t7)
%$stmt$10476.s8 = alloca i64
store i64 1, i64* %$stmt$10476.s8
%t9 = load i64, i64* %bits.s5
%t10 = shl i64 %t9, 1
%t11 = or i64 %t10, 1
ret i64 %t11
}
define i64 @ax_str_to_int(i64 %p0) {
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
%n.s8 = alloca i64
store i64 %t7, i64* %n.s8
%t9 = load i64, i64* %h.a
%t10 = ashr i64 33, 1
%t11 = inttoptr i64 %t9 to i8*
%t12 = getelementptr i8, i8* %t11, i64 %t10
%t13 = bitcast i8* %t12 to i64*
%t14 = load i64, i64* %t13
%bp.s15 = alloca i64
store i64 %t14, i64* %bp.s15
%t16 = load i64, i64* %n.s8
%t17 = icmp slt i64 %t16, 3
%t18 = zext i1 %t17 to i64
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = icmp ne i64 %t20, 1
%res22 = alloca i64
br i1 %t21, label %then22, label %else22
then22:
store i64 1, i64* %res22
br label %end22
else22:
%t23 = load i64, i64* %bp.s15
%t24 = ashr i64 1, 1
%t25 = inttoptr i64 %t23 to i8*
%t26 = getelementptr i8, i8* %t25, i64 %t24
%t27 = load i8, i8* %t26
%t28 = zext i8 %t27 to i64
%t29 = shl i64 %t28, 1
%t30 = or i64 %t29, 1
%t31 = sub i64 %t30, 91
%t32 = add i64 %t31, 1
%t33 = icmp ne i64 %t32, 1
%res34 = alloca i64
br i1 %t33, label %then34, label %else34
then34:
%t35 = load i64, i64* %bp.s15
%t36 = load i64, i64* %n.s8
%t37 = call i64 @ax_digits(i64 %t35, i64 1, i64 %t36, i64 1)
store i64 %t37, i64* %res34
br label %end34
else34:
%t38 = load i64, i64* %bp.s15
%t39 = load i64, i64* %n.s8
%t40 = call i64 @ax_digits(i64 %t38, i64 3, i64 %t39, i64 1)
%t41 = sub i64 1, %t40
%t42 = add i64 %t41, 1
store i64 %t42, i64* %res34
br label %end34
end34:
%t43 = load i64, i64* %res34
store i64 %t43, i64* %res22
br label %end22
end22:
%t44 = load i64, i64* %res22
ret i64 %t44
}
define i64 @ax_streq_bytes(i64 %p0, i64 %p1, i64 %p2, i64 %p3) {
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
define i64 @ax_substr(i64 %p0, i64 %p1, i64 %p2) {
entry:
%h.a = alloca i64
store i64 %p0, i64* %h.a
%s.a = alloca i64
store i64 %p1, i64* %s.a
%l.a = alloca i64
store i64 %p2, i64* %l.a
%t0 = load i64, i64* %h.a
%t1 = ashr i64 17, 1
%t2 = inttoptr i64 %t0 to i8*
%t3 = getelementptr i8, i8* %t2, i64 %t1
%t4 = bitcast i8* %t3 to i64*
%t5 = load i64, i64* %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%len.s8 = alloca i64
store i64 %t7, i64* %len.s8
%t9 = load i64, i64* %s.a
%t10 = load i64, i64* %len.s8
%t11 = call i64 @ax_clampstart(i64 %t9, i64 %t10)
%st.s12 = alloca i64
store i64 %t11, i64* %st.s12
%t13 = load i64, i64* %l.a
%t14 = icmp slt i64 %t13, 1
%t15 = zext i1 %t14 to i64
%t16 = shl i64 %t15, 1
%t17 = or i64 %t16, 1
%t18 = icmp ne i64 %t17, 1
%res19 = alloca i64
br i1 %t18, label %then19, label %else19
then19:
store i64 1, i64* %res19
br label %end19
else19:
%t20 = load i64, i64* %l.a
store i64 %t20, i64* %res19
br label %end19
end19:
%t21 = load i64, i64* %res19
%ln0.s22 = alloca i64
store i64 %t21, i64* %ln0.s22
%t23 = load i64, i64* %len.s8
%t24 = load i64, i64* %st.s12
%t25 = load i64, i64* %ln0.s22
%t26 = add i64 %t24, %t25
%t27 = add i64 %t26, -1
%t28 = icmp slt i64 %t23, %t27
%t29 = zext i1 %t28 to i64
%t30 = shl i64 %t29, 1
%t31 = or i64 %t30, 1
%t32 = icmp ne i64 %t31, 1
%res33 = alloca i64
br i1 %t32, label %then33, label %else33
then33:
%t34 = load i64, i64* %len.s8
%t35 = load i64, i64* %st.s12
%t36 = sub i64 %t34, %t35
%t37 = add i64 %t36, 1
store i64 %t37, i64* %res33
br label %end33
else33:
%t38 = load i64, i64* %ln0.s22
store i64 %t38, i64* %res33
br label %end33
end33:
%t39 = load i64, i64* %res33
%ln.s40 = alloca i64
store i64 %t39, i64* %ln.s40
%t41 = load i64, i64* %ln.s40
%t42 = call i64 @ax_str_alloc(i64 %t41)
%out.s43 = alloca i64
store i64 %t42, i64* %out.s43
%t44 = load i64, i64* %h.a
%t45 = ashr i64 33, 1
%t46 = inttoptr i64 %t44 to i8*
%t47 = getelementptr i8, i8* %t46, i64 %t45
%t48 = bitcast i8* %t47 to i64*
%t49 = load i64, i64* %t48
%t50 = load i64, i64* %st.s12
%t51 = load i64, i64* %out.s43
%t52 = ashr i64 33, 1
%t53 = inttoptr i64 %t51 to i8*
%t54 = getelementptr i8, i8* %t53, i64 %t52
%t55 = bitcast i8* %t54 to i64*
%t56 = load i64, i64* %t55
%t57 = load i64, i64* %ln.s40
%t58 = call i64 @ax_copy(i64 %t49, i64 %t50, i64 %t56, i64 1, i64 %t57)
%$stmt$5347.s59 = alloca i64
store i64 %t58, i64* %$stmt$5347.s59
%t60 = load i64, i64* %out.s43
ret i64 %t60
}
define i64 @ax_system(i64 %p0) {
entry:
%cmd.a = alloca i64
store i64 %p0, i64* %cmd.a
%t0 = load i64, i64* %cmd.a
%t1 = call i64 @ax_cstr(i64 %t0)
%cs.s2 = alloca i64
store i64 %t1, i64* %cs.s2
%t3 = load i64, i64* %cs.s2
%t4 = inttoptr i64 %t3 to i8*
%t5 = call i32 @system(i8* %t4)
%t6 = sext i32 %t5 to i64
%t7 = ashr i64 %t6, 8
%t8 = and i64 %t7, 255
%t9 = shl i64 %t8, 1
%t10 = or i64 %t9, 1
%r.s11 = alloca i64
store i64 %t10, i64* %r.s11
%t12 = load i64, i64* %cs.s2
%t13 = inttoptr i64 %t12 to i8*
call void @free(i8* %t13)
%$stmt$11348.s14 = alloca i64
store i64 1, i64* %$stmt$11348.s14
%t15 = load i64, i64* %r.s11
ret i64 %t15
}
define i64 @ax_to_str(i64 %p0) {
entry:
%v.a = alloca i64
store i64 %p0, i64* %v.a
%t0 = load i64, i64* %v.a
%t1 = call i64 @ax_render(i64 %t0)
ret i64 %t1
}
define i64 @ax_wcopy(i64 %p0, i64 %p1, i64 %p2) {
entry:
%src.a = alloca i64
store i64 %p0, i64* %src.a
%dst.a = alloca i64
store i64 %p1, i64* %dst.a
%n.a = alloca i64
store i64 %p2, i64* %n.a
%t0 = load i64, i64* %dst.a
%t1 = load i64, i64* %src.a
%t2 = load i64, i64* %n.a
%t3 = ashr i64 %t2, 1
%t4 = ashr i64 17, 1
%t5 = mul i64 %t3, %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = ashr i64 1, 1
%t9 = inttoptr i64 %t0 to i8*
%t10 = getelementptr i8, i8* %t9, i64 %t8
%t11 = ashr i64 1, 1
%t12 = inttoptr i64 %t1 to i8*
%t13 = getelementptr i8, i8* %t12, i64 %t11
%t14 = ashr i64 %t7, 1
%t15 = call i8* @memcpy(i8* %t10, i8* %t13, i64 %t14)
ret i64 %t0
}
define i64 @ax_wdigits(i64 %p0, i64 %p1, i64 %p2) {
entry:
%buf.a = alloca i64
store i64 %p0, i64* %buf.a
%v.a = alloca i64
store i64 %p1, i64* %v.a
%pos.a = alloca i64
store i64 %p2, i64* %pos.a
%t0 = load i64, i64* %buf.a
%t1 = load i64, i64* %pos.a
%t2 = load i64, i64* %v.a
%t3 = ashr i64 %t2, 1
%t4 = ashr i64 21, 1
%t5 = srem i64 %t3, %t4
%t6 = shl i64 %t5, 1
%t7 = or i64 %t6, 1
%t8 = add i64 97, %t7
%t9 = add i64 %t8, -1
%t10 = ashr i64 %t9, 1
%t11 = trunc i64 %t10 to i8
%t12 = ashr i64 %t1, 1
%t13 = inttoptr i64 %t0 to i8*
%t14 = getelementptr i8, i8* %t13, i64 %t12
store i8 %t11, i8* %t14
%$stmt$6049.s15 = alloca i64
store i64 %t0, i64* %$stmt$6049.s15
%t16 = load i64, i64* %v.a
%t17 = icmp slt i64 %t16, 21
%t18 = zext i1 %t17 to i64
%t19 = shl i64 %t18, 1
%t20 = or i64 %t19, 1
%t21 = icmp ne i64 %t20, 1
%res22 = alloca i64
br i1 %t21, label %then22, label %else22
then22:
store i64 1, i64* %res22
br label %end22
else22:
%t23 = load i64, i64* %buf.a
%t24 = load i64, i64* %v.a
%t25 = ashr i64 %t24, 1
%t26 = ashr i64 21, 1
%t27 = sdiv i64 %t25, %t26
%t28 = shl i64 %t27, 1
%t29 = or i64 %t28, 1
%t30 = load i64, i64* %pos.a
%t31 = sub i64 %t30, 3
%t32 = add i64 %t31, 1
%t33 = call i64 @ax_wdigits(i64 %t23, i64 %t29, i64 %t32)
store i64 %t33, i64* %res22
br label %end22
end22:
%t34 = load i64, i64* %res22
ret i64 %t34
}
define i64 @ax_write_file(i64 %p0, i64 %p1) {
entry:
%path.a = alloca i64
store i64 %p0, i64* %path.a
%contents.a = alloca i64
store i64 %p1, i64* %contents.a
%t0 = load i64, i64* %path.a
%t1 = call i64 @ax_cstr(i64 %t0)
%pcs.s2 = alloca i64
store i64 %t1, i64* %pcs.s2
%t3 = load i64, i64* %pcs.s2
%t4 = inttoptr i64 %t3 to i8*
%t5 = call i32 (i8*, i32, ...) @open(i8* %t4, i32 577, i32 420)
%t6 = sext i32 %t5 to i64
%fd.s7 = alloca i64
store i64 %t6, i64* %fd.s7
%t8 = load i64, i64* %pcs.s2
%t9 = inttoptr i64 %t8 to i8*
call void @free(i8* %t9)
%$stmt$11472.s10 = alloca i64
store i64 1, i64* %$stmt$11472.s10
%t11 = load i64, i64* %fd.s7
%t12 = icmp slt i64 %t11, 1
%t13 = zext i1 %t12 to i64
%t14 = shl i64 %t13, 1
%t15 = or i64 %t14, 1
%t16 = icmp ne i64 %t15, 1
%res17 = alloca i64
br i1 %t16, label %then17, label %else17
then17:
store i64 1, i64* %res17
br label %end17
else17:
%t18 = load i64, i64* %fd.s7
%t19 = load i64, i64* %contents.a
%t20 = ashr i64 33, 1
%t21 = inttoptr i64 %t19 to i8*
%t22 = getelementptr i8, i8* %t21, i64 %t20
%t23 = bitcast i8* %t22 to i64*
%t24 = load i64, i64* %t23
%t25 = load i64, i64* %contents.a
%t26 = ashr i64 17, 1
%t27 = inttoptr i64 %t25 to i8*
%t28 = getelementptr i8, i8* %t27, i64 %t26
%t29 = bitcast i8* %t28 to i64*
%t30 = load i64, i64* %t29
%t31 = shl i64 %t30, 1
%t32 = or i64 %t31, 1
%t33 = trunc i64 %t18 to i32
%t34 = inttoptr i64 %t24 to i8*
%t35 = ashr i64 %t32, 1
%t36 = call i64 @write(i32 %t33, i8* %t34, i64 %t35)
%t37 = shl i64 %t36, 1
%t38 = or i64 %t37, 1
%w.s39 = alloca i64
store i64 %t38, i64* %w.s39
%t40 = load i64, i64* %fd.s7
%t41 = trunc i64 %t40 to i32
%t42 = call i32 @close(i32 %t41)
%$stmt$11509.s43 = alloca i64
store i64 1, i64* %$stmt$11509.s43
%t44 = load i64, i64* %w.s39
store i64 %t44, i64* %res17
br label %end17
end17:
%t45 = load i64, i64* %res17
ret i64 %t45
}
define i64 @ax_strtod_bits(i64 %cs) {
%p = inttoptr i64 %cs to i8*
%d = call double @strtod(i8* %p, i8* null)
%b = bitcast double %d to i64
ret i64 %b
}
define weak i64 @ax_eq_ovr(i64 %name) {
ret i64 1
}
@g_gcs_floor = global i64 0
define weak i64 @ax_gcs() {
%v = load i64, i64* @g_gcs_floor
ret i64 %v
}
define weak i64 @ax_gcs_set(i64 %st) {
store i64 %st, i64* @g_gcs_floor
ret i64 1
}
define weak i64 @ax_raw_alloc(i64 %n) {
%r = ashr i64 %n, 1
%p = call i8* @calloc(i64 %r, i64 1)
%v = ptrtoint i8* %p to i64
ret i64 %v
}
define weak i64 @ax_raw_realloc(i64 %p, i64 %n) {
%r = ashr i64 %n, 1
%pp = inttoptr i64 %p to i8*
%q = call i8* @realloc(i8* %pp, i64 %r)
%v = ptrtoint i8* %q to i64
ret i64 %v
}
define weak i64 @ax_raw_free(i64 %p) {
%pp = inttoptr i64 %p to i8*
call void @free(i8* %pp)
ret i64 1
}
define weak i64 @ax_hdr_set(i64 %p, i64 %ti) {
%i = ashr i64 %ti, 1
%a = add i64 %p, -8
%ap = inttoptr i64 %a to i64*
store i64 %i, i64* %ap
ret i64 1
}
define weak i64 @ax_hdr_free(i64 %p) {
%b = add i64 %p, -16
%bp = inttoptr i64 %b to i8*
call void @free(i8* %bp)
ret i64 1
}
define weak i64 @ax_gc_snapb() {
ret i64 1
}
define weak i64 @ax_gc_snapfind(i64 %p) {
ret i64 -1
}
define weak i64 @ax_gc_region_mark() {
ret i64 1
}
