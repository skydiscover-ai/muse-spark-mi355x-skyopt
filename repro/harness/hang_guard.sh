#!/usr/bin/env bash
# hang_guard.sh: read-only sidecar for the 1-hour points.
# It watches the running `run.sh point` (from run_point.sh) and acts only on a hang:
#   S1 = the client's cumulative out= counter in bench.log has not changed for >= 180 s, and
#   S2 = no TP0 Decode/Prefill batch line in the server log for >= 120 s.
# It is armed after the first `tot in=.. out=..` line of the run and disarmed at "Phase profiling ... sending complete".
# On a trigger: VOID line (TIMELOG + hold log) -> snapshot (docker logs, rocm-smi --showpids, py-spy if present) ->
# stop the run's `run.sh point` tree and its container. The caller (run_point.sh) then continues.
# Not covered: crashes or hangs during server start and warm-up (it arms only once the measured hour has started).
# DRY=1 only logs. One cycle per 20 s.
set -u
cd "${D:-$(cd "$(dirname "$0")" && pwd)}"   # the harness directory (run.sh, pushed/, TIMELOG.md)
S1_MAX=${S1_MAX:-180}; S2_MAX=${S2_MAX:-120}; DRY=${DRY:-0}; ONCE=${ONCE:-0}
LOG=$(pwd)/hang_guard.log
say() { echo "$(date -u +%FT%TZ) hang_guard: $*" | tee -a "$LOG"; }
tree() { local p=$1; echo "$p"; for c in $(pgrep -P "$p"); do tree "$c"; done; }
say "start pid $$ sha1 $(sha1sum "$0" | cut -c1-12) S1>=${S1_MAX}s S2>=${S2_MAX}s DRY=$DRY"
key=""; last_out=""; t_s1=0; warned=""
while :; do
  box=$(docker ps --format '{{.Names}}' | grep -E '^infx-musespark-c[0-9]+$' | head -1)
  if [ -z "$box" ]; then key=""; [ "$ONCE" = 1 ] && { say "no point container"; exit 0; }; sleep 20; continue; fi
  c=${box#infx-musespark-c}
  # the newest "run.sh point <conc>"; its PUSHED env names the build
  r3=$(pgrep -f "run.sh point ${c}\$" | sort -n | tail -1)
  if [ -z "$r3" ]; then [ "$ONCE" = 1 ] && { say "$box has no run.sh point"; exit 0; }; sleep 20; continue; fi
  name=$(tr '\0' '\n' < /proc/"$r3"/environ 2>/dev/null | sed -n 's|^PUSHED=.*/||p' | head -1)
  [ -n "$name" ] || { sleep 20; continue; }
  B=pushed/$name/points/c$c/bench.log
  if [ "$key" != "$name/c$c" ]; then key="$name/c$c"; last_out=""; t_s1=$(date +%s); warned=""; say "watching $key (run.sh point $r3, $B, $box)"; fi
  if [ ! -f "$B" ] || grep -q "Phase profiling (profiling) sending complete" "$B"; then [ "$ONCE" = 1 ] && { say "$key not armed or done"; exit 0; }; sleep 20; continue; fi
  out=$(grep -E 'INFO +tot +in=' "$B" | tail -1 | sed -n 's/.*out=\([0-9,]*\).*/\1/p')
  if [ -z "$out" ]; then [ "$ONCE" = 1 ] && { say "$key not armed yet (no tot line)"; exit 0; }; sleep 20; continue; fi
  now=$(date +%s)
  [ "$out" != "$last_out" ] && { last_out=$out; t_s1=$now; }
  s1=$((now - t_s1))
  s2n=$(docker logs --since "${S2_MAX}s" "$box" 2>&1 | grep -cE 'TP0[^]]*\] (Decode|Prefill) batch')
  [ "$ONCE" = 1 ] && { say "$key armed: out=$out unchanged ${s1}s, TP0 batch lines in last ${S2_MAX}s: $s2n"; exit 0; }
  if [ "$s1" -ge "$S1_MAX" ] && [ "$s2n" -eq 0 ]; then
    msg="HANG_GUARD VOID $name c$c at $(date -u +%FT%TZ): client out= frozen ${s1}s, server TP0 silent >= ${S2_MAX}s"
    say "$msg"
    [ "$DRY" = 1 ] && { sleep 20; continue; }
    echo "$(date -u +%FT%TZ) $msg" >> TIMELOG.md; echo "$msg" >> "pushed/$name/hold_c$c.log"; echo "$msg" > "pushed/$name/VOID"
    P=pushed/$name/points/c$c
    docker logs "$box" > "$P/server_hang.log" 2>&1
    rocm-smi --showpids > "$P/rocm_smi_hang.txt" 2>&1
    if docker exec "$box" sh -c 'command -v py-spy' >/dev/null 2>&1; then
      for sp in $(docker exec "$box" pgrep -f 'sglang::scheduler|scheduler_' 2>/dev/null); do
        timeout 30 docker exec "$box" py-spy dump --pid "$sp" > "$P/pyspy_$sp.txt" 2>&1
      done
    fi
    pids=$(tree "$r3")   # the run.sh point tree (client included), computed once
    kill -TERM $pids 2>/dev/null; sleep 5; kill -KILL $pids 2>/dev/null
    docker rm -f "$box" >/dev/null 2>&1
    say "stopped $key (run.sh point tree $r3 + $box)"
    key=""
  elif [ "$s1" -ge "$S1_MAX" ] || [ "$s2n" -eq 0 ]; then
    w="S1 ${s1}s S2 lines $s2n"; [ "$w" != "$warned" ] && { say "WARN $key $w"; warned=$w; }
  fi
  sleep 20
done
