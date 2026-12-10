#!/bin/sh
# Stop hook: remind the agent if a build has run (build.log exists) without a
# passing CIT + smoke test (.cit-passed) or an explicit handoff (WIP.md).
# Guarded on continuationActive == false AND fullyIdle == true so it fires at
# most once per turn and never interrupts waiting for a background build task.

input=$(cat)
parsed=$(printf '%s' "$input" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print('yes' if d.get('continuationActive') else 'no')
print('yes' if d.get('fullyIdle', True) else 'no')
print(d.get('terminationReason') or '')
print(d.get('cwd') or '')
" 2>/dev/null)

cont=$(printf '%s\n' "$parsed" | sed -n 1p)
idle=$(printf '%s\n' "$parsed" | sed -n 2p)
reason=$(printf '%s\n' "$parsed" | sed -n 3p)
cwd=$(printf '%s\n' "$parsed" | sed -n 4p)

if [ "$cont" = "yes" ] || [ "$idle" != "yes" ] || [ "$reason" != "NO_TOOL_CALL" ]; then
  printf '{"decision": "stop"}\n'
  exit 0
fi

if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  cd "$cwd" || { printf '{"decision": "stop"}\n'; exit 0; }
elif [ -d .. ]; then
  cd .. || { printf '{"decision": "stop"}\n'; exit 0; }
fi

if [ -f build.log ] && [ ! -f .cit-passed ] && [ ! -f WIP.md ]; then
  # Backticks inside single quotes are literal markdown in the JSON reason.
  # shellcheck disable=SC2016
  printf '%s\n' '{"decision": "continue", "reason": "Reminder: a green `dbuild build` only proves it compiles. `build.log` exists without `.cit-passed` or `WIP.md` — run `scripts/cit-with-logs.sh` (CIT + smoke test) and write BUILD-NOTES.md, or write WIP.md if stopping mid-port."}'
  exit 0
fi

printf '{"decision": "stop"}\n'
exit 0
