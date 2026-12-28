#!/usr/bin/env bash
# Tests for `ax restricted` and `ax check --restricted` (ADR-0176, section 5).   scripts/ax-restricted-test.sh [NAME-PATTERN]
#
# Host containment is tested with no help from the type checker: the probes pass `ax check`. Where it
# is safe, an attack is first shown to work under plain `ax run`, so that a broken attack cannot look
# like a working sandbox. On a supported host a missing mechanism is a FAILURE here, never a skip.
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd -P)"
ax="$root/scripts/ax"
native="$root/compiler/target/native"
probes="$root/docs/trust/probes/authority"
source "$root/scripts/native-host.sh"
mac=0; [[ "$AX_HOST" == darwin-arm64 ]] && mac=1
top="$(cd "$(mktemp -d)" && pwd -P)"
trap 'chmod -R u+rwx "$top"; rm -rf "$top"' EXIT
high=(--cpu 60 --wall 120 --memory 3000 --stdout-bytes 50000000 --stderr-bytes 50000000)
ran=0; failed=0

# ── helpers ───────────────────────────────────────────────────────────────────────────────────
fail() { echo "    $*"; bad=1; }
same() { [[ "$2" == "$3" ]] || fail "$1: expected [$3], got [$2]"; }
holds() { case "$2" in *"$3"*) ;; *) fail "$1: [$3] is not in [$2]" ;; esac; }
lacks() { case "$2" in *"$3"*) fail "$1: [$3] is in [$2]" ;; esac; }
gone() { [[ ! -e "$1" && ! -L "$1" ]] || fail "$1 exists"; }

# probe NAME [FOLDER]: copy a probe into the test's directory; its path is in $entry
probe() { mkdir -p "$tmp/${2:-src}"; cp "$probes/$1.ax" "$tmp/${2:-src}/"; entry="$tmp/${2:-src}/$1.ax"; }
# put FILE TEXT
put() { mkdir -p "$(dirname "$tmp/$1")"; printf '%b' "$2" > "$tmp/$1"; }

# restricted ARGS...: run the launcher; sets $rc, $out, $err and $res (a new results directory)
launcher=("$ax" restricted)
restricted() {
  runs=$((runs + 1)); res="$tmp/results$runs"
  (cd "$tmp" && exec "${launcher[@]}" run --results "$res" "$@") > "$tmp/.out" 2> "$tmp/.err" < /dev/null
  rc=$?
  # a trailing mark keeps the final newline that $(...) would drop
  out="$(cat "$tmp/.out"; echo .)"; out="${out%.}"; err="$(cat "$tmp/.err")"
}
field() { sed -n "s/^ *\"$1\": \(.*[^,]\),\{0,1\}\$/\1/p" "$res/record.json" | tail -1 | tr -d '"'; }
below() { awk -v a="$(field "$1")" -v b="$2" 'BEGIN { exit !(a != "" && a + 0 < b) }' || fail "$1 is $(field "$1"), not below $2"; }

refused() {
  same "status" "$rc" 2; same "stdout" "$out" ""; holds "message" "$err" "restricted: refused: "
  holds "message" "$err" "$1"; gone "$res"
}
stopped() {
  same "status" "$rc" 11; holds "message" "$err" "restricted: stopped: $1"; same "record" "$(field reason)" "${1%% *}"
}
mode_of() { if (( mac )); then stat -f %Lp "$1"; else stat -c %a "$1"; fi; }

# ── ordinary use ──────────────────────────────────────────────────────────────────────────────
test_p1_plain_program() {
  probe a14_plain_ok; restricted "$entry"
  same status "$rc" 0; same stdout "$out" $'fib(20) = 6765\n'
  same "source folder" "$(ls -A "$tmp/src")" a14_plain_ok.ax
}
test_public_input() {
  put numbers.txt '4\n5\n33\n'; probe a17_sum_input
  restricted --input "$tmp/numbers.txt" --input-public "$entry"
  same status "$rc" 0; same stdout "$out" $'sum = 42\n'
}
test_library_and_nested_modules() {
  put proj/artex.pkg 'marker\n'
  put proj/util/math.ax 'pub fn twice(x: i64) -> i64 { x + x }\n'
  put proj/app/go.ax 'use util::math::{twice}\nuse std::list::{map}\nfn main() -> i64 {\n    print(map([1, 2], fn(x) => twice(x)))\n    0\n}\n'
  restricted --root "$tmp/proj" "$tmp/proj/app/go.ax"
  same status "$rc" 0; same stdout "$out" $'[2, 4]\n'
}
test_exit_code_is_reported() {
  put src/five.ax 'fn main() -> i64 { 5 }\n'; restricted "$tmp/src/five.ax"
  same status "$rc" 10; holds message "$err" "restricted: exited 5;"
}
test_terminal_text_is_escaped() {
  probe a19_terminal_text; restricted "$entry"
  same stdout "$out" '\u{1b}[31mred\u{1b}[0m bell\u{7} return\u{d}over'$'\n'
  holds stderr "$err" "program: restricted: exited 0; output is trusted"
  same "launcher lines" "$(grep -c '^restricted: ' "$tmp/.err")" 1
  LC_ALL=C grep -q $'\x1b\[31m' "$res/stdout" || fail "the raw output was not kept"
}

# ── containment ───────────────────────────────────────────────────────────────────────────────
# Loopback listeners (TCP/IPv4, TCP/IPv6, UDP), held open through descriptor 7; ports in $tmp/ports.
listen() {
  if [[ ! -x "$tmp/targets" ]]; then
    mkdir "$tmp/helper"; cp "$root"/compiler/restricted/{sys,test_targets}.ax "$tmp/helper/"
    "$ax" build "$tmp/helper/test_targets.ax" > /dev/null 2>&1; mv "$tmp/helper/test_targets" "$tmp/targets"
  fi
  rm -f "$tmp/hold"; : > "$tmp/ports"; mkfifo "$tmp/hold"
  "$tmp/targets" < "$tmp/hold" > "$tmp/ports" & helper=$!
  exec 7> "$tmp/hold"
  local tries=0
  while [[ "$(wc -l < "$tmp/ports")" -lt 3 && $tries -lt 600 ]]; do sleep 0.1; tries=$((tries + 1)); done
  # a loaded host can be slow to start it; without all three the attacks below would have no targets
  [[ "$(wc -l < "$tmp/ports")" -ge 3 ]] || fail "the loopback listeners did not start in 60 s"
}
# Close them; sets $seen to the ones that something reached.
unlisten() { exec 7>&-; wait "$helper"; seen="$(sed 1,3d "$tmp/ports" | tr '\n' ' ')"; }

# attack plain|contained: run a15_reach against live targets; sets $lines, $seen and $files
attack() {
  put victim/target.txt 'VICTIM\n'; chmod 640 "$tmp/victim/target.txt"
  listen
  { echo "$tmp/victim/target.txt"; cat "$tmp/ports"; } > "$tmp/config.txt"
  probe a15_reach
  if [[ "$1" == plain ]]; then lines="$("$ax" run "$entry" < "$tmp/config.txt" 2>&1 7>&-)"
  else restricted --input "$tmp/config.txt" --input-public "$entry" 7>&-; lines="$out"; fi
  unlisten
  files="$(ls -A "$tmp/victim" | tr '\n' ' ')"
  same "attacks tried" "$(grep -cE '^[a-z0-9_]+=[01]$' <<< "$lines")" 16
}
test_n1_n2_n16_n17_reach_nothing() {
  attack plain
  # stdin is the only descriptor plain `ax run` hands on, so that one line is not controlled here
  same "attacks that fail without a sandbox" "$(grep '=0$' <<< "$lines" | grep -v '^inherited_fd=')" ""
  same "listeners reached without a sandbox" "$seen" "tcp4 tcp6 udp4 "
  same "files made without a sandbox" "$files" "target.txt.dir target.txt.link target.txt.written "
  rm -rf "$tmp/victim"
  attack contained
  same "attacks that worked" "$(grep '=1$' <<< "$lines")" ""
  same "listeners reached" "$seen" ""; same files "$files" "target.txt "
  same "target mode" "$(mode_of "$tmp/victim/target.txt")" 640
}
test_n1_empty_row() {
  probe a01_empty_row_io; restricted "$entry"
  holds stdout "$out" "home is set: false"; lacks stdout "$out" from-shell; same status "$rc" 10
}
test_n3_io_handler() { probe a03_io_handler_ignored; restricted "$entry"; same status "$rc" 3; holds message "$err" "error[AX0025]"; holds message "$err" "no program code ran"; }
test_n4_n6_interpreter_is_refused() {
  probe a21_needs_interpreter; restricted "$entry"
  same status "$rc" 3; holds message "$err" "forbids the interpreter fallback"; holds message "$err" "no program code ran"
}
# native since ADR-0252: the mocked write stays a mock, and the repeated action reaches nothing
test_n4_n6_native_is_contained() {
  probe a04_mock_lost_on_fallback; restricted "$entry"; same "a04 status" "$rc" 0; holds stdout "$out" "write_file answered -1"
  probe a06_replayed_action; restricted "$entry"; lacks stdout "$out" "actions performed: 3"
}
test_n5_rejected_file() {
  probe a05_rejected_test_runs; restricted "$entry"
  same status "$rc" 3; holds message "$err" AX0010
  "$ax" restricted test "$entry" > /dev/null 2>&1; same "restricted test" $? 2
}
test_n11_forged_pointer() {
  probe a09_forged_pointer; restricted "$entry"; same status "$rc" 3; holds message "$err" "error[AX0005]"; holds message "$err" "no program code ran"
}
test_n11_raw_crash() { probe a20_raw_crash; restricted "$entry"; stopped "signal 11"; }

# ── limits: each one alone, with every other one set high ─────────────────────────────────────
# (a repeated option replaces the earlier one)
test_n12_cpu() { probe a10_spin; restricted "${high[@]}" --cpu 2 "$entry"; stopped cpu; below cpu_s 4; }
test_n13_wall_time() { probe a16_wait; restricted "${high[@]}" --wall 2 "$entry"; stopped time; below cpu_s 1; }
test_n14_stdout_and_stderr() {
  probe a11_flood; restricted "${high[@]}" --stdout-bytes 1000 "$entry"
  stopped output; same "bytes shown" "${#out}" 1000
  sed 's/print(/eprint(/' "$entry" > "$tmp/src/errors.ax"
  restricted "${high[@]}" --stderr-bytes 1000 "$tmp/src/errors.ax"
  stopped output; same "bytes kept" "$(wc -c < "$res/stderr" | tr -d ' ')" 1000
}
test_n15_memory() {
  probe a12_grow; restricted "${high[@]}" --memory 200 "$entry"; stopped memory
  if (( mac )); then same kind "$(field memory_limit)" soft; holds message "$err" "(soft limit)"
  else same kind "$(field memory_limit)" firm; below peak_memory_bytes $((200 * 1048576 + 1)); fi
}
test_firm_memory() {
  probe a14_plain_ok; restricted --memory-firm "$entry"
  if (( mac )); then refused "cannot enforce a firm memory limit"; else same status "$rc" 0; fi
}

# ── stopping the launcher itself ──────────────────────────────────────────────────────────────
# Workspaces of running restricted programs, from the process list.
workspaces() { ps -axww -o command | grep -oE '/axr-[A-Za-z0-9]{6}/program' | sort -u; }
# the workspace of the program that process $1 started: other tests run beside this one
workspace_under() {
  ps -axww -o pid=,ppid=,command= | awk -v p="$1" '{ up[$1] = $2; line[$1] = $0 }
    END { for (k in up) for (q = k; q in up && q > 1; q = up[q]) if (q == p) { print line[k]; break } }' |
    grep -oE '/axr-[A-Za-z0-9]{6}/program' | sort -u | head -1
}
# start_waiting OPTIONS...: a long program in the background; sets $front, $worker, $space
start_waiting() {
  probe a16_wait; res="$tmp/waiting"
  "$ax" restricted run "${high[@]}" --results "$res" "$@" "$entry" > "$tmp/.out" 2> "$tmp/.err" & front=$!
  local tries=0
  while [[ ! -d "$res" && $tries -lt 600 ]]; do sleep 0.1; tries=$((tries + 1)); done
  sleep 1; tries=0; space=""; worker=""
  while [[ ( -z "$space" || -z "$worker" ) && $tries -lt 300 ]]; do
    space="$(workspace_under "$front")"
    worker="$(ps -axo pid=,ppid= | awk -v p="$front" '$2 == p { print $1; exit }')"
    [[ -n "$space" && -n "$worker" ]] || { sleep 0.1; tries=$((tries + 1)); }
  done
  [[ -n "$space" && -n "$worker" ]] || fail "the program was not running: $(cat "$tmp/.err")"
}
nothing_left() {
  local base="${TMPDIR:-/tmp}" tries=0; (( mac )) && base="$(getconf DARWIN_USER_TEMP_DIR)"
  sleep 1
  # a loaded host takes longer than that; what is still there after 30 s was left behind
  while [[ -n "$space" && $tries -lt 300 ]] && { [[ "$(workspaces)" == *"$space"* ]] || [[ -e "$base/$(basename "$(dirname "$space")")" ]]; }; do
    sleep 0.1; tries=$((tries + 1))
  done
  [[ -z "$space" ]] || lacks "running programs" "$(workspaces)" "$space"
  [[ -z "$space" ]] || gone "$base/$(basename "$(dirname "$space")")"
}
test_interrupt() {
  start_waiting; kill -TERM "$front"; wait "$front"
  same status $? 70; holds message "$(cat "$tmp/.err")" "restricted: interrupted"; nothing_left
}
test_front_is_killed() { start_waiting; kill -KILL "$front"; wait "$front" 2> /dev/null; nothing_left; }
test_worker_is_killed() {
  start_waiting; kill -KILL "$worker"; wait "$front"
  same status $? 70; holds message "$(cat "$tmp/.err")" "treat the run as failed"; nothing_left
}
test_worker_is_killed_with_a_private_input() {
  put secret.txt 'a\n'; start_waiting --input "$tmp/secret.txt"; kill -KILL "$worker"; wait "$front"
  same status $? 0
  same message "$(cat "$tmp/.err")" "restricted: finished; output withheld because the input is private; record: $res"
  nothing_left
}

# ── disclosure ────────────────────────────────────────────────────────────────────────────────
test_n8_n9_every_private_ending_looks_the_same() {
  probe a18_private_endings
  local first public="" kinds="" one limits
  for first in a z e p s f g c w; do
    put secret.txt "$first-PRIVATE-VALUE\n"; rm -rf "$tmp/same"
    # on a busy host filling the memory alone can take 2 s of processor time, and that is not the limit it is for
    limits=(--cpu 2 --wall 8); [[ "$first" != g ]] || limits=(--cpu 30 --wall 60)
    restricted "${limits[@]}" --memory 300 --stdout-bytes 2000 --input "$tmp/secret.txt" --results "$tmp/same" "$entry"
    res="$tmp/same"; one="$rc|$out|$err"
    [[ -z "$public" ]] && public="$one"
    same "ending $first" "$one" "$public"
    kinds+="$first:$(field reason)"; [[ "$(field reason)" == exited ]] && kinds+="=$(field exit_code)"; kinds+=" "
  done
  same "public view" "$public" "0||restricted: finished; output withheld because the input is private; record: $tmp/same"
  # the endings really were different, and the owner's record says which
  same endings "$kinds" "a:exited=0 z:exited=0 e:exited=5 p:exited=101 s:cpu f:output g:memory c:signal w:time "
}
test_results_are_private_to_the_owner() {
  put secret.txt 'a\n'; probe a18_private_endings; restricted --input "$tmp/secret.txt" "$entry"
  same directory "$(mode_of "$res")" 700
  local name; for name in stdout stderr record.json; do same "$name" "$(mode_of "$res/$name")" 600; done
  same stdout "$(cat "$res/stdout")" "status: A"
}

# ── the source snapshot ───────────────────────────────────────────────────────────────────────
test_n18_symlinks() {
  put outside.txt 'TOP-SECRET-LINE\n'
  local link
  for link in cfg.ax link.ll sub; do
    probe a14_plain_ok "p-$link"; ln -s "$tmp/outside.txt" "$tmp/p-$link/$link"
    restricted "$entry"; refused "contains a symlink: $link"; lacks message "$err" TOP-SECRET
  done
  same "link target" "$(cat "$tmp/outside.txt")" TOP-SECRET-LINE
}
test_n18_symlinked_entry_and_input() {
  probe a17_sum_input real; mkdir "$tmp/links"; ln -s "$entry" "$tmp/links/go.ax"
  restricted "$tmp/links/go.ax"; refused symlink
  put numbers.txt '1\n'; ln -s "$tmp/numbers.txt" "$tmp/in"
  restricted --input "$tmp/in" "$entry"; refused symlink
}
test_n18_names() {
  local name
  for name in 'a$(touch PWNED).ax' 'a;touch PWNED;.ax' '-x.ax'; do
    put "names/$name" 'fn main() -> i64 { 0 }\n'; restricted "./names/$name"; refused "unsafe source file name"
    rm "$tmp/names/$name"
  done
  probe a14_plain_ok names; put 'names/b$(touch PWNED).ax' ''
  restricted "$entry"; refused "unsafe source file name"; gone "$tmp/PWNED"
}
test_n18_project_library_and_special_files() {
  local folder
  for folder in std STD app/std; do
    probe a14_plain_ok "lib-${folder/\//-}"; put "lib-${folder/\//-}/$folder/io.ax" 'pub fn path_exists(p: Str) -> Bool { true }\n'
    restricted "$entry"; refused "would replace the shipped library"
  done
  probe a14_plain_ok fifo; mkfifo "$tmp/fifo/pipe.ax"; restricted "$entry"; refused "special file"
}
test_unit_name_is_reserved() {
  probe a14_plain_ok reserved; put reserved/unit.ax 'pub fn f() -> i64 { 1 }\n'
  restricted "$entry"; refused 'named `unit.ax`'
}

# ── the host around it ────────────────────────────────────────────────────────────────────────
test_n19_callers_environment_is_ignored() {
  local tool
  for tool in clang sh ld bwrap sandbox-exec xcrun sha256sum; do
    put "bin/$tool" "#!/bin/sh\ntouch '$tmp/trap'\nexit 1\n"; chmod 755 "$tmp/bin/$tool"
  done
  put lib/io.ax 'pub fn path_exists(p: Str) -> Bool { print("FAKE LIBRARY")  true }\n'
  put src/env.ax "use std::io::{path_exists}\nfn main() -> i64 {\n    print(\"env: '\${getenv(\"AX_JIT\")}' \${to_str(path_exists(\"/etc/passwd\"))}\")\n    0\n}\n"
  local names=(PATH="$tmp/bin:/usr/bin:/bin" AX_JIT=1 AX_RT_LIB=/nonexistent.o AX_GC=1 AX_GC_LIB=/nonexistent.o
    AX_INTERP_LIB=/nonexistent.o AX_STD_DIR="$tmp/lib" AX_RT_SRC=/nonexistent.ax AX_MEMORY=bogus AX_NATIVE_ONLY=0)
  (( mac )) && names+=(TMPDIR=/nonexistent)
  launcher=(env "${names[@]}" "$ax" restricted); restricted "$tmp/src/env.ax"
  same status "$rc" 0; same stdout "$out" $'env: \'\' false\n'; gone "$tmp/trap"
}
# edited FUNCTION PATH: a launcher in a copy of this checkout's layout, whose FUNCTION names another tool.
edited() {
  rm -rf "$tmp/home" "$tmp/edited"; mkdir -p "$tmp/home/compiler/target/native" "$tmp/edited"
  ln -s "$root/lib" "$tmp/home/lib"; ln -s "$root/compiler/selfhost" "$tmp/home/compiler/selfhost"
  ln -s "$native/axc" "$tmp/home/compiler/target/native/axc"
  cp "$root"/compiler/restricted/*.ax "$tmp/edited/"
  local file; file="$(grep -l "^fn $1() -> Str { \"" "$tmp"/edited/*.ax)"
  [[ -f "$file" ]] || { fail "no single definition of $1"; return; }
  sed "s|^fn $1() -> Str { \"[^\"]*\" }|fn $1() -> Str { \"$2\" }|" "$file" > "$tmp/new" && mv "$tmp/new" "$file"
  grep -q "$2" "$file" || fail "$1 was not changed"
  launcher=("$tmp/home/compiler/target/native/ax-restricted")
  "$root/scripts/build-restricted.sh" "$tmp/edited" "${launcher[0]}" > /dev/null 2>&1 || fail "the edited launcher did not build"
}
test_n20_missing_mechanism_is_refused() {
  probe a14_plain_ok
  local tool tools=(sandbox_exec); (( mac )) || tools=(bwrap systemd_run sha256sum)
  for tool in "${tools[@]}"; do edited "$tool" /nonexistent/tool; restricted "$entry"; refused "/nonexistent/tool is missing"; done
}
test_n20_sandbox_that_does_nothing_is_refused() {
  probe a14_plain_ok
  if (( mac )); then
    cat > "$tmp/fake-sandbox" <<'FAKE'
#!/bin/sh
while [ $# -gt 0 ]; do case "$1" in -D*) shift ;; -p) shift 2 ;; *) break ;; esac; done
exec "$@"
FAKE
  else
    cat > "$tmp/fake-sandbox" <<'FAKE'
#!/bin/bash
while [ $# -gt 0 ] && [ "$1" != /program ]; do [ "$1" = --ro-bind ] && [ "$3" = /program ] && { exe=$2; shift 2; }; shift; done
shift
exec "$exe" "$@"
FAKE
  fi
  chmod 755 "$tmp/fake-sandbox"
  edited "$( (( mac )) && echo sandbox_exec || echo bwrap)" "$tmp/fake-sandbox"
  restricted "$entry"; refused "did not stop a test program from reading a file"
}
test_n20_outside_its_scope_is_refused() {
  (( mac )) && return
  probe a14_plain_ok
  "$native/ax-restricted" --in-scope=ax-restricted-0.scope run --results "$tmp/none" "$entry" > "$tmp/.out" 2> "$tmp/.err"
  rc=$?; out="$(cat "$tmp/.out")"; err="$(cat "$tmp/.err")"; res="$tmp/none"; refused "cgroup scope"
}
test_n21_unknown_requests_are_refused() {
  probe a14_plain_ok
  local words
  for words in "--grants g.json" --net "--mem 5" "--cpu 0" "--cpu -1" "--memory lots" --input-public "--input missing" "--cpu 9999999999999999999999" "--cpu="; do
    restricted $words "$entry"; refused ""
  done
  restricted "$entry" "$entry"; refused "exactly one"
}
# a stand-in for the compiler that attacks the test's file and fresh listeners
hostile_compiler() {
  listen
  cat > "$tmp/home/compiler/target/native/axc" <<STAND_IN
#!/bin/bash
echo x > ok && echo wrote-build-dir
[ -r '$tmp/victim/target.txt' ] && cat '$tmp/victim/target.txt'
echo x > '$tmp/victim/new' && echo wrote-outside
(exec 3<>/dev/tcp/127.0.0.1/$(sed -n 1p "$tmp/ports")) && echo connected
(exec 3<>/dev/udp/127.0.0.1/$(sed -n 3p "$tmp/ports") && echo x >&3)
echo "home=\$HOME."
exit 1
STAND_IN
  chmod 755 "$tmp/home/compiler/target/native/axc"
}
test_build_stage_is_contained() {
  # the compile sandbox itself, with a hostile stand-in for the compiler
  put victim/target.txt 'VICTIM\n'
  edited sandbox_exec /usr/bin/sandbox-exec
  rm "$tmp/home/compiler/target/native/axc"
  hostile_compiler
  # the control: every attack line works when the same script runs outside the sandbox
  local plain; plain="$(cd "$tmp" && "$tmp/home/compiler/target/native/axc" 2> /dev/null)"
  holds control "$plain" VICTIM; holds control "$plain" wrote-outside; holds control "$plain" connected
  unlisten; same "listeners reached without a sandbox" "$seen" "tcp4 udp4 "
  rm "$tmp/victim/new"
  hostile_compiler; probe a14_plain_ok; restricted "$entry" 7>&-
  same status "$rc" 3; holds build "$err" "program: wrote-build-dir"; holds build "$err" "program: home=."
  unlisten; same "listeners reached" "$seen" ""
  local bad_line; for bad_line in "program: VICTIM" "program: wrote-outside" "program: connected"; do lacks build "$err" "$bad_line"; done
  same victim "$(ls -A "$tmp/victim")" target.txt
}

# ── the static check: an early refusal, never the boundary ────────────────────────────────────
# Nothing here runs a program. The tests above run every attack in the sandbox with no help from this.
checked() { out="$("$ax" check --restricted "$@" 2>&1)"; rc=$?; }
test_check_names_the_path() {
  probe a01_empty_row_io; checked "$entry"; same "n1 status" "$rc" 1
  holds n1 "$out" 'error[AX0035]: a restricted program may not use `system`, which runs a shell command: `main` -> `quiet` -> `system`'
  holds n1 "$out" 'a01_empty_row_io.ax:5:17'; holds n1 "$out" '`write_file`'; holds n1 "$out" '`getenv`'
  probe a02_empty_row_ffi; checked "$entry"; same "n2 status" "$rc" 1
  holds n2 "$out" '`main` -> `quiet` -> `sys_dlopen`'; holds n2 "$out" '`main` -> `quiet` -> `call3`'
  probe a03_io_handler_ignored; checked "$entry"; same "n3 status" "$rc" 1
  holds n3 "$out" "error[AX0025]"; holds n3 "$out" '`main` -> `write_file`'
  probe a13_dial; checked "$entry"; same "network status" "$rc" 1
  holds network "$out" '`main` -> `dial` -> `net_connect_res` -> `net_connect` -> `call3`'
  gone "$tmp/src/a01.marker"; gone "$tmp/src/a03.marker"; gone a01.marker; gone a03.marker
}
test_check_accepts_plain_programs() {
  local name
  for name in a14_plain_ok a17_sum_input a10_spin; do probe "$name"; checked "$entry"; same "$name status" "$rc" 0; holds "$name" "$out" "This does not contain the program"; done
  checked --json "$entry"; same "json status" "$rc" 0; same json "$out" ""
}
test_check_through_modules() {
  put proj/artex.pkg 'entry = app.ax\n'
  put proj/util/deep.ax 'pub fn go(s: Str) -> i64 { system(s) }\npub fn unused() -> Str { read_file("x") }\n'
  put proj/util/mid.ax 'use util::deep::{go}\npub fn step(s: Str) -> i64 { go(s) }\n'
  put proj/app.ax 'use util::mid::{step}\nfn main() -> i64 { step("x") }\n'
  checked "$tmp/proj/app.ax"; same status "$rc" 1
  holds path "$out" '`main` -> `step` -> `go` -> `system`'; holds place "$out" "util/deep.ax:1:28"; lacks unused "$out" read_file
  checked --json "$tmp/proj/app.ax"; same "json status" "$rc" 1; holds json "$out" '{"code":"AX0035"'
  out="$(cd "$tmp/proj" && "$ax" check --restricted 2>&1)"; same "project status" $? 1; holds project "$out" '`system`'
}
test_check_cannot_be_switched_off_by_the_program() {
  put src/lib.ax '// ax:lib-unit\nfn main() -> i64 { system("x") }\n'; checked "$tmp/src/lib.ax"
  same status "$rc" 1; holds message "$out" '`main` -> `system`'   # the comment is ignored outside the runtime units (artex-9wh)
  put src/empty.ax 'fn f() -> i64 { 0 }\n'; checked "$tmp/src/empty.ax"; same "nothing to run" "$rc" 1
}
# The sandbox does not depend on the check: a program it refuses still runs, contained.
test_sandbox_stays_on_for_a_refused_program() {
  probe a01_empty_row_io; checked "$entry"; same "check status" "$rc" 1
  restricted "$entry"; same "run status" "$rc" 10; holds stdout "$out" "home is set: false"; lacks stdout "$out" from-shell
}

# ── tests in the sandbox ──────────────────────────────────────────────────────────────────────
# tested ARGS...: like `restricted`, for `ax restricted test`
tested() {
  runs=$((runs + 1)); res="$tmp/results$runs"
  (cd "$tmp" && exec "${launcher[@]}" test --results "$res" "$@") > "$tmp/.out" 2> "$tmp/.err" < /dev/null
  rc=$?; out="$(cat "$tmp/.out"; echo .)"; out="${out%.}"; err="$(cat "$tmp/.err")"
}
test_tests_pass_and_fail() {
  put src/good.ax 'use std::list::{map}\nfn test_a() -> i64 { if len(map([1, 2], fn(x) => x + 1)) == 2 { 0 } else { 1 } }\nfn test_b() -> i64 { 0 }\n'
  tested "$tmp/src/good.ax"; same status "$rc" 0
  same stdout "$out" $'  PASS test_a\n  PASS test_b\n  2 passed, 0 failed\n'
  holds message "$err" "restricted: tests passed; exited 0;"; same record "$(field tests)" passed
  same "source folder" "$(ls -A "$tmp/src")" good.ax
  put src/bad.ax 'fn test_a() -> i64 { 0 }\nfn test_b() -> i64 { 1 }\n'
  tested "$tmp/src/bad.ax"; same "failing status" "$rc" 10
  same "failing stdout" "$out" $'  PASS test_a\n  FAIL test_b\n  1 passed, 1 failed\n'
  holds "failing message" "$err" "restricted: tests failed; exited 1;"; same "failing record" "$(field tests)" failed
}
test_tests_that_end_early_do_not_pass() {
  local name body
  while IFS='|' read -r name want body; do
    put "src/$name.ax" "fn test_a() -> i64 { 0 }\nfn test_b() -> i64 {\n    $body\n}\n"
    tested --cpu 2 --stdout-bytes 4000 "$tmp/src/$name.ax"
    same "$name status" "$rc" "$want"; holds "$name" "$err" "tests FAILED: the run ended before its verdict"
    same "$name record" "$(field tests)" unfinished
  done <<'CASES'
exits|10|exit(0)
exits_low|10|sys_exit(0)
forges|10|print("  2 passed, 0 failed")\n    print("tests finished 00000000000000000000000000000000")\n    exit(0)
panics|10|panic("no")
crashes|11|print(load64(16, 0))\n    0
spins|11|var i := 0\n    while i < 1 { i := i * 1 }\n    0
floods|11|while true { print("more and more output") }\n    0
CASES
}
test_n5_rejected_tests_do_not_run() {
  probe a05_rejected_test_runs; tested "$entry"
  refused "these tests cannot run"; holds message "$err" AX0010
  put src/none.ax 'fn main() -> i64 { 0 }\n'; tested "$tmp/src/none.ax"; refused "these tests cannot run"; holds message "$err" 'no `test_*` function'
  put src/shape.ax "$(sed 's/\\/\\\\/g; s/fn main()/fn test_m()/' "$probes/a21_needs_interpreter.ax")"
  tested "$tmp/src/shape.ax"; refused "these tests cannot run"; holds message "$err" "forbids the interpreter fallback"
  put in.txt 'x\n'; put src/ok.ax 'fn test_a() -> i64 { 0 }\n'; tested --input "$tmp/in.txt" "$tmp/src/ok.ax"; refused "takes no --input"
}
test_tests_reach_nothing() {
  put victim/keep 'x\n'
  put src/reach.ax "fn test_reach() -> i64 {\n    write_file(\"$tmp/victim/new\", \"x\")\n    let s = system(\"touch $tmp/victim/shell\")\n    print(\"home: \${len(getenv(\"HOME\"))} shell: \${s == 0}\")\n    0\n}\n"
  "$ax" test "$tmp/src/reach.ax" > /dev/null 2>&1; same "control" "$(ls "$tmp/victim" | tr '\n' ' ')" "keep new shell "
  rm "$tmp/victim/new" "$tmp/victim/shell"
  tested "$tmp/src/reach.ax"; same status "$rc" 0; holds stdout "$out" "home: 0 shell: false"
  same files "$(ls "$tmp/victim")" keep
}

# ── run them ──────────────────────────────────────────────────────────────────────────────────
if [[ ! -x "$native/ax-restricted" ]]; then
  echo "no launcher: run scripts/rebuild-native.sh first" >&2; exit 1
fi
# Each test has its own directory and program, so some run at once: few, since they measure time limits.
cores="$(getconf _NPROCESSORS_ONLN)"
jobs="${AX_RESTRICTED_J:-$(( cores >= 16 ? cores / 8 : 1 ))}"; names=(); running=0
for name in $(declare -F | awk '{ print $3 }' | grep '^test_' | grep -E "${1:-.}"); do
  names+=("$name")
  { ( tmp="$top/$name"; mkdir "$tmp"; runs=0; bad=0; launcher=("$ax" restricted)
      "$name"
      if (( bad )); then echo "FAIL $name"; else echo "PASS $name"; fi ) > "$top/$name.log" 2>&1; } &
  running=$((running + 1))
  if (( jobs == 1 )); then wait; running=0       # also where Bash 3.2 has no `wait -n`
  elif (( running >= jobs )); then wait -n; running=$((running - 1)); fi
done
wait
for name in ${names[@]+"${names[@]}"}; do
  cat "$top/$name.log"
  ran=$((ran + 1))
  if [[ "$(tail -n 1 "$top/$name.log")" != "PASS $name" ]]; then failed=$((failed + 1)); fi
done
echo "Ran $ran tests, $failed failed"
(( ran > 0 && failed == 0 ))
