// token_ring — three nodes pass one token around a ring. Twin: token_ring.ax.
module token_ring {
  var tok: int
  var crit: List[int]

  action init = all { tok' = 0, crit' = [0, 0, 0] }

  action enter = all { crit[tok] == 0, crit' = crit.replaceAt(tok, 1), tok' = tok }
  action leave = all { crit[tok] == 1, crit' = crit.replaceAt(tok, 0), tok' = tok }
  action pass = all { crit[tok] == 0, tok' = (tok + 1) % 3, crit' = crit }

  action step = any { enter, leave, pass }

  val mutex = crit[0] + crit[1] + crit[2] <= 1
  val crit_holds_token = crit.indices().forall(i => crit[i] == 1 implies i == tok)
  // the native deadlock check, stated as an invariant: some action is enabled
  val deadlock_free = crit[tok] == 0 or crit[tok] == 1
}
