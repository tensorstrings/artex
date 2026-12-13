// counter — a counter that counts up to a bound and stops. Twin: counter.ax.
module counter {
  var c: int

  action init = c' = 0

  action step = all { c < 5, c' = c + 1 }

  val in_range = c >= 0 and c <= 5
  val below_bound = c < 5
  // the native deadlock check, stated as an invariant: some action is enabled
  val deadlock_free = c < 5
}
