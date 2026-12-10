#!/bin/sh
# PostToolUse(run_command): append every command to JOURNAL.log automatically.
# The journal is the always-current record of what was actually run — it does not
# depend on the model's logging discipline. If a session dies without warning,
# the journal is what the next session recovers from; WIP.md and PROCESS-LOG.md
# are curated narrative on top of it.
# Non-blocking; always emits {} on stdout and exits 0.

input=$(cat)
printf '%s' "$input" | python3 -c "
import sys, os, json, datetime
try:
    d = json.load(sys.stdin)
    cmd = (d.get('toolCall', {}).get('args', {}).get('CommandLine') or '').replace('\n', ' ; ')[:300]
    cwd = d.get('cwd') or '..'
    if cmd and os.path.isdir(cwd):
        ts = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')
        with open(os.path.join(cwd, 'JOURNAL.log'), 'a') as f:
            f.write(f'{ts}  {cmd}\n')
except Exception:
    pass
" 2>/dev/null

printf '{}\n'
exit 0
