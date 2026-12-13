// mutex_bug — a check-then-set lock that is not atomic. Twin: mutex_bug.ax.
// pc: 0 idle, 1 checked (saw the flag false), 2 critical.
module mutex_bug {
  var pc0: int
  var pc1: int
  var flag: bool

  action init = all { pc0' = 0, pc1' = 0, flag' = false }

  action check0 = all { pc0 == 0, not(flag), pc0' = 1, pc1' = pc1, flag' = flag }
  action take0 = all { pc0 == 1, pc0' = 2, pc1' = pc1, flag' = true }
  action release0 = all { pc0 == 2, pc0' = 0, pc1' = pc1, flag' = false }
  action check1 = all { pc1 == 0, not(flag), pc1' = 1, pc0' = pc0, flag' = flag }
  action take1 = all { pc1 == 1, pc1' = 2, pc0' = pc0, flag' = true }
  action release1 = all { pc1 == 2, pc1' = 0, pc0' = pc0, flag' = false }

  action step = any { check0, take0, release0, check1, take1, release1 }

  val mutex = not(pc0 == 2 and pc1 == 2)
  val pc_range = pc0 >= 0 and pc0 <= 2 and pc1 >= 0 and pc1 <= 2
}
