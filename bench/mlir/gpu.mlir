// The same kernels for the GPU, written in the gpu dialect: one thread per element.
#v = affine_map<(i) -> (i)>
#A = affine_map<(i, j, k) -> (i, k)>
#B = affine_map<(i, j, k) -> (k, j)>
module attributes {gpu.container_module} {
gpu.module @k [#nvvm.target<chip = "sm_86", O = 3>] {
  gpu.func @g_add(%a: !llvm.ptr<1>, %b: !llvm.ptr<1>, %d: !llvm.ptr<1>, %n: i64) kernel {
    %i, %in = func.call @index(%n) : (i64) -> (i64, i1)
    scf.if %in {
      %pa = llvm.getelementptr %a[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %pb = llvm.getelementptr %b[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %pd = llvm.getelementptr %d[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %x = llvm.load %pa : !llvm.ptr<1> -> f32
      %y = llvm.load %pb : !llvm.ptr<1> -> f32
      %r = arith.addf %x, %y : f32
      llvm.store %r, %pd : f32, !llvm.ptr<1>
    }
    gpu.return
  }
  gpu.func @g_chain(%a: !llvm.ptr<1>, %b: !llvm.ptr<1>, %c: !llvm.ptr<1>, %d: !llvm.ptr<1>, %n: i64) kernel {
    %i, %in = func.call @index(%n) : (i64) -> (i64, i1)
    scf.if %in {
      %pa = llvm.getelementptr %a[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %pb = llvm.getelementptr %b[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %pc = llvm.getelementptr %c[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %pd = llvm.getelementptr %d[%i] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      %x = llvm.load %pa : !llvm.ptr<1> -> f32
      %y = llvm.load %pb : !llvm.ptr<1> -> f32
      %z = llvm.load %pc : !llvm.ptr<1> -> f32
      %1 = arith.addf %x, %y : f32
      %2 = arith.mulf %1, %z : f32
      %3 = arith.subf %2, %x : f32
      %4 = arith.divf %3, %y : f32
      llvm.store %4, %pd : f32, !llvm.ptr<1>
    }
    gpu.return
  }
  // c[i, j] = sum over k in f64; one thread per cell, neighbouring threads take neighbouring columns
  gpu.func @g_matmul(%a: !llvm.ptr<1>, %b: !llvm.ptr<1>, %d: !llvm.ptr<1>, %m: i64, %K: i64, %n: i64) kernel {
    %mn = arith.muli %m, %n : i64
    %ij, %in = func.call @index(%mn) : (i64) -> (i64, i1)
    scf.if %in {
      %i = arith.divui %ij, %n : i64
      %j = arith.remui %ij, %n : i64
      %c0 = arith.constant 0 : i64
      %c1 = arith.constant 1 : i64
      %z = arith.constant 0.0 : f64
      %row = arith.muli %i, %K : i64
      %s = scf.for %k = %c0 to %K step %c1 iter_args(%acc = %z) -> (f64) : i64 {
        %ia = arith.addi %row, %k : i64
        %kb = arith.muli %k, %n : i64
        %ib = arith.addi %kb, %j : i64
        %pa = llvm.getelementptr %a[%ia] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
        %pb = llvm.getelementptr %b[%ib] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
        %x = llvm.load %pa : !llvm.ptr<1> -> f32
        %y = llvm.load %pb : !llvm.ptr<1> -> f32
        %xd = arith.extf %x : f32 to f64
        %yd = arith.extf %y : f32 to f64
        %r = llvm.intr.fma(%xd, %yd, %acc) : (f64, f64, f64) -> f64
        scf.yield %r : f64
      }
      %f = arith.truncf %s : f64 to f32
      %pd = llvm.getelementptr %d[%ij] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      llvm.store %f, %pd : f32, !llvm.ptr<1>
    }
    gpu.return
  }
  // the same in f32: NOT Artex's result, only the price of the f64 sums on this card
  gpu.func @g_matmul32(%a: !llvm.ptr<1>, %b: !llvm.ptr<1>, %d: !llvm.ptr<1>, %m: i64, %K: i64, %n: i64) kernel {
    %mn = arith.muli %m, %n : i64
    %ij, %in = func.call @index(%mn) : (i64) -> (i64, i1)
    scf.if %in {
      %i = arith.divui %ij, %n : i64
      %j = arith.remui %ij, %n : i64
      %c0 = arith.constant 0 : i64
      %c1 = arith.constant 1 : i64
      %z = arith.constant 0.0 : f32
      %row = arith.muli %i, %K : i64
      %s = scf.for %k = %c0 to %K step %c1 iter_args(%acc = %z) -> (f32) : i64 {
        %ia = arith.addi %row, %k : i64
        %kb = arith.muli %k, %n : i64
        %ib = arith.addi %kb, %j : i64
        %pa = llvm.getelementptr %a[%ia] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
        %pb = llvm.getelementptr %b[%ib] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
        %x = llvm.load %pa : !llvm.ptr<1> -> f32
        %y = llvm.load %pb : !llvm.ptr<1> -> f32
        %r = llvm.intr.fma(%x, %y, %acc) : (f32, f32, f32) -> f32
        scf.yield %r : f32
      }
      %pd = llvm.getelementptr %d[%ij] : (!llvm.ptr<1>, i64) -> !llvm.ptr<1>, f32
      llvm.store %s, %pd : f32, !llvm.ptr<1>
    }
    gpu.return
  }
  // the linear thread number, and whether it is below n
  func.func private @index(%n: i64) -> (i64, i1) {
    %t = gpu.thread_id x
    %b = gpu.block_id x
    %s = gpu.block_dim x
    %o = arith.muli %b, %s : index
    %l = arith.addi %o, %t : index
    %i = arith.index_cast %l : index to i64
    %in = arith.cmpi ult, %i, %n : i64
    return %i, %in : i64, i1
  }
}
}
