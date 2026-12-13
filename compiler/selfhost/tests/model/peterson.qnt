// peterson — Peterson's mutual exclusion for two processes. Twin: peterson.ax.
// pc: 0 idle, 1 flag raised, 2 turn given away (waiting), 3 critical.
module peterson {
  var pc0: int
  var pc1: int
  var flag0: bool
  var flag1: bool
  var turn: int

  action init = all { pc0' = 0, pc1' = 0, flag0' = false, flag1' = false, turn' = 0 }

  action raise0 = all { pc0 == 0, pc0' = 1, flag0' = true, pc1' = pc1, flag1' = flag1, turn' = turn }
  action yield0 = all { pc0 == 1, pc0' = 2, turn' = 1, pc1' = pc1, flag0' = flag0, flag1' = flag1 }
  action enter0 = all { pc0 == 2, not(flag1) or turn == 0, pc0' = 3, pc1' = pc1, flag0' = flag0, flag1' = flag1, turn' = turn }
  action exit0 = all { pc0 == 3, pc0' = 0, flag0' = false, pc1' = pc1, flag1' = flag1, turn' = turn }
  action raise1 = all { pc1 == 0, pc1' = 1, flag1' = true, pc0' = pc0, flag0' = flag0, turn' = turn }
  action yield1 = all { pc1 == 1, pc1' = 2, turn' = 0, pc0' = pc0, flag0' = flag0, flag1' = flag1 }
  action enter1 = all { pc1 == 2, not(flag0) or turn == 1, pc1' = 3, pc0' = pc0, flag0' = flag0, flag1' = flag1, turn' = turn }
  action exit1 = all { pc1 == 3, pc1' = 0, flag1' = false, pc0' = pc0, flag0' = flag0, turn' = turn }

  action step = any { raise0, yield0, enter0, exit0, raise1, yield1, enter1, exit1 }

  val mutex = not(pc0 == 3 and pc1 == 3)
  // the native deadlock check, stated as an invariant: some action is enabled
  val deadlock_free = pc0 != 2 or pc1 != 2 or not(flag1) or turn == 0 or not(flag0) or turn == 1
}
