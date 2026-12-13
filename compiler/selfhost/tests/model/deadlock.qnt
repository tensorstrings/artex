// deadlock — two processes take two locks in opposite orders. Twin: deadlock.ax.
module deadlock {
  var pc0: int
  var pc1: int
  var a: int
  var b: int

  action init = all { pc0' = 0, pc1' = 0, a' = -1, b' = -1 }

  action take_a0 = all { pc0 == 0, a == -1, pc0' = 1, a' = 0, pc1' = pc1, b' = b }
  action take_b0 = all { pc0 == 1, b == -1, pc0' = 2, b' = 0, pc1' = pc1, a' = a }
  action release0 = all { pc0 == 2, pc0' = 0, a' = -1, b' = -1, pc1' = pc1 }
  action take_b1 = all { pc1 == 0, b == -1, pc1' = 1, b' = 1, pc0' = pc0, a' = a }
  action take_a1 = all { pc1 == 1, a == -1, pc1' = 2, a' = 1, pc0' = pc0, b' = b }
  action release1 = all { pc1 == 2, pc1' = 0, a' = -1, b' = -1, pc0' = pc0 }

  action step = any { take_a0, take_b0, release0, take_b1, take_a1, release1 }

  val mutex = not(pc0 == 2 and pc1 == 2)
  // the native deadlock check, stated as an invariant: some action is enabled
  val deadlock_free = (pc0 == 0 and a == -1) or (pc0 == 1 and b == -1) or pc0 == 2
    or (pc1 == 0 and b == -1) or (pc1 == 1 and a == -1) or pc1 == 2
}
