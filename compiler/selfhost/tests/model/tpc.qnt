// tpc — two-phase commit, shared-memory form (TLA+ TCommit/TwoPhase without messages).
// Twin: tpc.ax.
module tpc {
  var rm: List[str]
  var tm: str

  action init = all { rm' = ["working", "working"], tm' = "init" }

  action prepare(i) = all { rm[i] == "working", rm' = rm.replaceAt(i, "prepared"), tm' = tm }
  action chooseAbort(i) = all { rm[i] == "working", rm' = rm.replaceAt(i, "aborted"), tm' = tm }
  action rcvCommit(i) = all { tm == "committed", rm[i] == "prepared", rm' = rm.replaceAt(i, "committed"), tm' = tm }
  action rcvAbort(i) = all { tm == "aborted", rm[i] == "working" or rm[i] == "prepared", rm' = rm.replaceAt(i, "aborted"), tm' = tm }
  action tmCommit = all { tm == "init", rm[0] == "prepared", rm[1] == "prepared", tm' = "committed", rm' = rm }
  action tmAbort = all { tm == "init", tm' = "aborted", rm' = rm }

  action step = any {
    nondet i = oneOf(Set(0, 1))
    any { prepare(i), chooseAbort(i), rcvCommit(i), rcvAbort(i) },
    tmCommit,
    tmAbort,
  }

  val consistent = not((rm[0] == "committed" and rm[1] == "aborted") or (rm[0] == "aborted" and rm[1] == "committed"))
}
