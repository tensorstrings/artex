// Matrix product, Artex rule: a cell is the sum over k, in order, in f64, of the exact f64 products of
// two f32 values, narrowed once at the end. The products are exact in f64 (24 + 24 bits < 53), so a
// fused multiply-add gives the same bits as a separate multiplication and addition.
//
// One panel of 16 columns at a time: the panel of %b is copied into a contiguous buffer (packing). The
// buffer is always 16 wide (zeros on the right); only the final narrowing looks at the real width. The
// transform script then cuts the product into blocks of 12 rows whose 24 vectors of sums stay in registers; the
// rows left over go one at a time. (Masked vectors for them gave slower code.)
#A = affine_map<(k, i, j) -> (i, k)>
#B = affine_map<(k, i, j) -> (k, j)>
#C = affine_map<(k, i, j) -> (i, j)>
#d = affine_map<(i, j) -> (i, j)>
module attributes {transform.with_named_sequence} {
func.func @m_matmul(%a: memref<?x?xf32>, %b: memref<?x?xf32>, %c: memref<?x?xf32>) {
  %c0 = arith.constant 0 : index
  %c1 = arith.constant 1 : index
  %c16 = arith.constant 16 : index
  %z = arith.constant 0.0 : f64
  %zf = arith.constant 0.0 : f32
  %m = memref.dim %a, %c0 : memref<?x?xf32>
  %K = memref.dim %b, %c0 : memref<?x?xf32>
  %n = memref.dim %b, %c1 : memref<?x?xf32>
  %ta = bufferization.to_tensor %a restrict : memref<?x?xf32> to tensor<?x?xf32>
  %buf = memref.alloc(%K) {alignment = 64 : i64} : memref<?x16xf32>
  %sum = memref.alloc(%m) {alignment = 64 : i64} : memref<?x16xf64>
  scf.for %j = %c0 to %n step %c16 {
    %w = affine.min affine_map<(j)[n] -> (n - j, 16)>(%j)[%n]
    linalg.fill ins(%zf : f32) outs(%buf : memref<?x16xf32>)
    %bs = memref.subview %b[0, %j] [%K, %w] [1, 1] : memref<?x?xf32> to memref<?x?xf32, strided<[?, 1], offset: ?>>
    %ps = memref.subview %buf[0, 0] [%K, %w] [1, 1] : memref<?x16xf32> to memref<?x?xf32, strided<[16, 1]>>
    linalg.copy ins(%bs : memref<?x?xf32, strided<[?, 1], offset: ?>>) outs(%ps : memref<?x?xf32, strided<[16, 1]>>)
    %tp = bufferization.to_tensor %buf restrict : memref<?x16xf32> to tensor<?x16xf32>
    %ts = bufferization.to_tensor %sum restrict writable : memref<?x16xf64> to tensor<?x16xf64>
    %f = linalg.fill ins(%z : f64) outs(%ts : tensor<?x16xf64>) -> tensor<?x16xf64>
    %s = linalg.generic {indexing_maps = [#A, #B, #C], iterator_types = ["reduction", "parallel", "parallel"]}
      ins(%ta, %tp : tensor<?x?xf32>, tensor<?x16xf32>) outs(%f : tensor<?x16xf64>) attrs = {product} {
    ^bb0(%x: f32, %y: f32, %acc: f64):
      %xd = arith.extf %x : f32 to f64
      %yd = arith.extf %y : f32 to f64
      %p = arith.mulf %xd, %yd fastmath<contract> : f64
      %r = arith.addf %acc, %p fastmath<contract> : f64
      linalg.yield %r : f64
    } -> tensor<?x16xf64>
    bufferization.materialize_in_destination %s in restrict writable %sum : (tensor<?x16xf64>, memref<?x16xf64>) -> ()
    %ss = memref.subview %sum[0, 0] [%m, %w] [1, 1] : memref<?x16xf64> to memref<?x?xf64, strided<[16, 1]>>
    %cs = memref.subview %c[0, %j] [%m, %w] [1, 1] : memref<?x?xf32> to memref<?x?xf32, strided<[?, 1], offset: ?>>
    linalg.generic {indexing_maps = [#d, #d], iterator_types = ["parallel", "parallel"]}
      ins(%ss : memref<?x?xf64, strided<[16, 1]>>) outs(%cs : memref<?x?xf32, strided<[?, 1], offset: ?>>) {
    ^bb0(%x: f64, %u: f32):
      %r = arith.truncf %x : f64 to f32
      linalg.yield %r : f32
    }
  }
  memref.dealloc %buf : memref<?x16xf32>
  memref.dealloc %sum : memref<?x16xf64>
  return
}
transform.named_sequence @__transform_main(%root: !transform.any_op {transform.readonly}) {
  %p = transform.structured.match attributes{product} in %root : (!transform.any_op) -> !transform.any_op
  %t, %li = transform.structured.tile_using_for %p tile_sizes [0, 12, 0] : (!transform.any_op) -> (!transform.any_op, !transform.op<"scf.for">)
  %main, %rest = transform.loop.peel %li : (!transform.op<"scf.for">) -> (!transform.op<"scf.for">, !transform.op<"scf.for">)
  %p1 = transform.structured.match attributes{product} in %rest : (!transform.op<"scf.for">) -> !transform.any_op
  %t1, %l1 = transform.structured.tile_using_for %p1 tile_sizes [0, 1, 0] : (!transform.any_op) -> (!transform.any_op, !transform.any_op)
  %fn = transform.structured.match ops{["func.func"]} attributes{sym_name = "m_matmul"} in %root : (!transform.any_op) -> !transform.any_op
  transform.apply_patterns to %fn { transform.apply_patterns.canonicalization } : !transform.any_op
  %all = transform.structured.match attributes{product} in %root : (!transform.any_op) -> !transform.any_op
  %t2, %lk = transform.structured.tile_using_for %all tile_sizes [1, 0, 0] : (!transform.any_op) -> (!transform.any_op, !transform.any_op)
  transform.structured.vectorize %t2 : !transform.any_op
  transform.apply_patterns to %fn {
    transform.apply_patterns.canonicalization
    transform.apply_patterns.vector.cast_away_vector_leading_one_dim
    transform.apply_patterns.tensor.merge_consecutive_insert_extract_slice
  } : !transform.any_op
  %loops = transform.structured.match ops{["scf.for"]} in %fn : (!transform.any_op) -> !transform.any_op
  transform.loop.hoist_loop_invariant_subsets %loops : !transform.any_op
  transform.yield
}
}
