#!/bin/sh
# PreToolUse(run_command): builds must run asynchronously in the background.
# A cold FreeBSD image build takes minutes; run_command backgrounds automatically
# after WaitMsBeforeAsync, so require 0 < WaitMsBeforeAsync <= 1000 (e.g. 500)
# to ensure builds are explicitly launched as background tasks.
# Antigravity PreToolUse hooks block by exiting 0 with {"decision": "deny"}.

input=$(cat)
parsed=$(printf '%s' "$input" | python3 -c "
import sys, json
d = json.load(sys.stdin)
args = d.get('toolCall', {}).get('args', {})
cmd = (args.get('CommandLine') or '').replace('\n', ' ')
wait = args.get('WaitMsBeforeAsync')
ok = 'yes' if (type(wait) in (int, float) and 0 < wait <= 1000) else 'no'
print(cmd)
print(ok)
" 2>/dev/null)

cmd=$(printf '%s\n' "$parsed" | sed -n 1p)
bg_ok=$(printf '%s\n' "$parsed" | sed -n 2p)

case "$cmd" in
  *dbuild*build*|*scripts/build.sh*)
    if [ "$bg_ok" != "yes" ]; then
      # Backticks inside single quotes are literal markdown in the JSON reason.
      # shellcheck disable=SC2016
      printf '%s\n' '{"decision": "deny", "reason": "BLOCKED: builds must be backgrounded. Re-run `scripts/build.sh` with WaitMsBeforeAsync: 500 (and set NotificationTimeoutSeconds); Antigravity will background it and wake you when it exits."}'
      exit 0
    fi
    ;;
esac

printf '{}\n'
exit 0
