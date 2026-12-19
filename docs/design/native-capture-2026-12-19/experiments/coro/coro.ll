; a one-shot-per-step "body" as an LLVM switched-resume coroutine: each suspend is a `perform`,
; the driver's llvm.coro.resume is the `resume`. Textual IR, clang only.
@slot = global i64 0
@reply = global i64 0
declare ptr @malloc(i64)
declare void @free(ptr)
declare i32 @printf(ptr, ...)
declare i64 @clock_ns()
@fmt = private constant [40 x i8] c"coro resume: %.2f ns/op  (sum %ld)\0A\00\00\00\00\00"

define ptr @body(i64 %n) presplitcoroutine {
entry:
  %id = call token @llvm.coro.id(i32 0, ptr null, ptr null, ptr null)
  %size = call i64 @llvm.coro.size.i64()
  %alloc = call ptr @malloc(i64 %size)
  %hdl = call noalias ptr @llvm.coro.begin(token %id, ptr %alloc)
  br label %loop
loop:
  %i = phi i64 [0, %entry], [%inc, %resume]
  %acc = phi i64 [0, %entry], [%acc2, %resume]
  %done = icmp eq i64 %i, %n
  br i1 %done, label %fin, label %perform
perform:
  store i64 %i, ptr @slot                          ; the op's argument
  %s = call i8 @llvm.coro.suspend(token none, i1 false)
  switch i8 %s, label %suspend [i8 0, label %resume
                                i8 1, label %cleanup]
resume:
  %r = load i64, ptr @reply                        ; the resumed value
  %acc2 = add i64 %acc, %r
  %inc = add i64 %i, 1
  br label %loop
fin:
  store i64 %acc, ptr @slot
  store i64 -1, ptr @reply
  %s2 = call i8 @llvm.coro.suspend(token none, i1 true)
  switch i8 %s2, label %suspend [i8 0, label %cleanup
                                 i8 1, label %cleanup]
cleanup:
  %mem = call ptr @llvm.coro.free(token %id, ptr %hdl)
  call void @free(ptr %mem)
  br label %suspend
suspend:
  %e = call i1 @llvm.coro.end(ptr %hdl, i1 false, token none)
  ret ptr %hdl
}

define i32 @main() {
entry:
  %n = add i64 0, 100000000
  %h = call ptr @body(i64 %n)
  %t0 = call i64 @clock_ns()
  br label %drive
drive:
  %d = call i1 @llvm.coro.done(ptr %h)
  br i1 %d, label %out, label %step
step:
  %a = load i64, ptr @slot
  %v = srem i64 %a, 7
  store i64 %v, ptr @reply
  call void @llvm.coro.resume(ptr %h)
  br label %drive
out:
  %t1 = call i64 @clock_ns()
  %sum = load i64, ptr @slot
  %dt = sub i64 %t1, %t0
  %dtf = sitofp i64 %dt to double
  %nf = sitofp i64 %n to double
  %per = fdiv double %dtf, %nf
  call i32 (ptr, ...) @printf(ptr @fmt, double %per, i64 %sum)
  call void @llvm.coro.destroy(ptr %h)
  ret i32 0
}
declare token @llvm.coro.id(i32, ptr, ptr, ptr)
declare i64 @llvm.coro.size.i64()
declare ptr @llvm.coro.begin(token, ptr)
declare i8 @llvm.coro.suspend(token, i1)
declare ptr @llvm.coro.free(token, ptr)
declare i1 @llvm.coro.end(ptr, i1, token)
declare i1 @llvm.coro.done(ptr)
declare void @llvm.coro.resume(ptr)
declare void @llvm.coro.destroy(ptr)
