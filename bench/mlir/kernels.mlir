// Hand-written kernels in the linalg dialect (stage 1 of docs/research/mlir-arrays.md).
// Arithmetic follows Artex: storage is f32; a single + - * / on f32 equals the f64 operation
// followed by a narrowing; sums and matrix cells accumulate in f64, in index order.
#v = affine_map<(i) -> (i)>
#s = affine_map<(i) -> ()>

func.func @m_add(%a: memref<?xf32>, %b: memref<?xf32>, %d: memref<?xf32>) {
  linalg.generic {indexing_maps = [#v, #v, #v], iterator_types = ["parallel"]}
    ins(%a, %b : memref<?xf32>, memref<?xf32>) outs(%d : memref<?xf32>) {
  ^bb0(%x: f32, %y: f32, %o: f32):
    %r = arith.addf %x, %y : f32
    linalg.yield %r : f32
  }
  return
}

// (((a + b) * c) - a) / b, written as four separate tensor operations; the fusion pass makes one loop.
func.func @m_chain(%a: memref<?xf32>, %b: memref<?xf32>, %c: memref<?xf32>, %d: memref<?xf32>) {
  %c0 = arith.constant 0 : index
  %n = memref.dim %a, %c0 : memref<?xf32>
  %ta = bufferization.to_tensor %a restrict : memref<?xf32> to tensor<?xf32>
  %tb = bufferization.to_tensor %b restrict : memref<?xf32> to tensor<?xf32>
  %tc = bufferization.to_tensor %c restrict : memref<?xf32> to tensor<?xf32>
  %e = tensor.empty(%n) : tensor<?xf32>
  %1 = linalg.add ins(%ta, %tb : tensor<?xf32>, tensor<?xf32>) outs(%e : tensor<?xf32>) -> tensor<?xf32>
  %2 = linalg.mul ins(%1, %tc : tensor<?xf32>, tensor<?xf32>) outs(%e : tensor<?xf32>) -> tensor<?xf32>
  %3 = linalg.sub ins(%2, %ta : tensor<?xf32>, tensor<?xf32>) outs(%e : tensor<?xf32>) -> tensor<?xf32>
  %4 = linalg.div ins(%3, %tb : tensor<?xf32>, tensor<?xf32>) outs(%e : tensor<?xf32>) -> tensor<?xf32>
  bufferization.materialize_in_destination %4 in restrict writable %d : (tensor<?xf32>, memref<?xf32>) -> ()
  return
}

func.func @m_dot(%a: memref<?xf32>, %b: memref<?xf32>, %o: memref<f64>) {
  linalg.generic {indexing_maps = [#v, #v, #s], iterator_types = ["reduction"]}
    ins(%a, %b : memref<?xf32>, memref<?xf32>) outs(%o : memref<f64>) {
  ^bb0(%x: f32, %y: f32, %acc: f64):
    %xd = arith.extf %x : f32 to f64
    %yd = arith.extf %y : f32 to f64
    %p = arith.mulf %xd, %yd : f64
    %r = arith.addf %acc, %p : f64
    linalg.yield %r : f64
  }
  return
}
