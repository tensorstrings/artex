// buffer_bug — producer/consumer over a capacity-2 buffer with an off-by-one producer guard.
// Twin: buffer_bug.ax.
module buffer_bug {
  var buf: List[int]
  var p: int

  action init = all { buf' = [], p' = 0 }

  // the bug: should be buf.length() < 2
  action produce = all { buf.length() <= 2, buf' = buf.append(p), p' = (p + 1) % 3 }
  action consume = all { buf.length() > 0, buf' = buf.tail(), p' = p }

  action step = any { produce, consume }

  val no_overflow = buf.length() <= 2
  val fifo = buf.indices().forall(i => i + 1 >= buf.length() or buf[i + 1] == (buf[i] + 1) % 3)
  // the native deadlock check, stated as an invariant: some action is enabled
  val deadlock_free = buf.length() <= 2 or buf.length() > 0
}
