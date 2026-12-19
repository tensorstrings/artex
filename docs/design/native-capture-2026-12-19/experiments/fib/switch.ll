; The whole stack-switching floor, as textual LLVM IR (module-level asm), x86-64 SysV.
; Compiles with clang alone, exactly like gc.ll's @ax_gci_spill inline asm.
;
; ax_fib_switch(i64* save_sp, i64 to_sp, i64 msg) -> i64
;   pushes the six callee-saved registers onto the CURRENT stack, stores rsp into *save_sp,
;   loads rsp = to_sp, pops the target's six registers and returns `msg` (rax) on the target.
;   Because the registers are pushed onto the suspended stack itself, a suspended segment's
;   roots (stack words AND callee-saved registers) all lie in [saved_sp, segment_hi): the
;   collector scans one range per segment and needs no separate register area.
;
; ax_fib_boot: the first "return address" of a fresh segment. The boot frame holds the fiber
;   pointer in the r12 slot; boot calls ax_fib_main(fiber, msg) and never returns.
;
; ax_call_on_stack(fn, arg, stack_top) -> i64: run fn(arg) on another stack (used to run the
;   collector, which recurses, on the thread's big root stack while a small segment is current).
module asm ".text"
module asm ".globl ax_fib_switch"
module asm ".type ax_fib_switch,@function"
module asm "ax_fib_switch:"
module asm "  pushq %rbp"
module asm "  pushq %rbx"
module asm "  pushq %r12"
module asm "  pushq %r13"
module asm "  pushq %r14"
module asm "  pushq %r15"
module asm "  movq %rsp, (%rdi)"
module asm "  movq %rsi, %rsp"
module asm "  popq %r15"
module asm "  popq %r14"
module asm "  popq %r13"
module asm "  popq %r12"
module asm "  popq %rbx"
module asm "  popq %rbp"
module asm "  movq %rdx, %rax"
module asm "  ret"
module asm ".size ax_fib_switch, .-ax_fib_switch"
module asm ".globl ax_fib_boot"
module asm ".type ax_fib_boot,@function"
module asm "ax_fib_boot:"
module asm "  movq %r12, %rdi"
module asm "  movq %rax, %rsi"
module asm "  xorl %ebp, %ebp"
module asm "  callq ax_fib_main"
module asm "  ud2"
module asm ".size ax_fib_boot, .-ax_fib_boot"
module asm ".globl ax_call_on_stack"
module asm ".type ax_call_on_stack,@function"
module asm "ax_call_on_stack:"
module asm "  pushq %rbp"
module asm "  movq %rsp, %rbp"
module asm "  movq %rdx, %rsp"
module asm "  andq $-16, %rsp"
module asm "  movq %rdi, %rax"
module asm "  movq %rsi, %rdi"
module asm "  callq *%rax"
module asm "  movq %rbp, %rsp"
module asm "  popq %rbp"
module asm "  ret"
module asm ".size ax_call_on_stack, .-ax_call_on_stack"

; a tiny IR-level user so the module is not empty of functions (and to show IR can call it)
declare i64 @ax_fib_switch(i64*, i64, i64)
define i64 @ax_fib_switch_ir(i64* %s, i64 %t, i64 %m) {
  %r = call i64 @ax_fib_switch(i64* %s, i64 %t, i64 %m)
  ret i64 %r
}
