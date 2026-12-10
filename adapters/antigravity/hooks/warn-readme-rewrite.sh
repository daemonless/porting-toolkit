#!/bin/sh
# PostToolUse(run_command): after a `dbuild generate`, warn if the generated
# files name a registry other than ghcr.io/daemonless. dbuild derives the
# registry from the git remote, so generating from a fork writes the fork's org.
# Because Antigravity PostToolUse does not surface stderr (and overwriteResult
# would replace the command's output), queue a one-shot notice that
# deliver-notice.sh injects on the next PreInvocation.

input=$(cat)
parsed=$(printf '%s' "$input" | python3 -c "
import sys, json
d = json.load(sys.stdin)
cmd = (d.get('toolCall', {}).get('args', {}).get('CommandLine') or '').replace('\n', ' ')
cwd = d.get('cwd') or ''
print(cmd)
print(cwd)
" 2>/dev/null)

cmd=$(printf '%s\n' "$parsed" | sed -n 1p)
cwd=$(printf '%s\n' "$parsed" | sed -n 2p)

if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  cd "$cwd" || { printf '{}\n'; exit 0; }
elif [ -d .. ]; then
  cd .. || { printf '{}\n'; exit 0; }
fi

case "$cmd" in
  *dbuild*generate*)
    case "$cmd" in
      *--check*) ;;
      *)
        others=$(grep -hoE 'ghcr\.io/[A-Za-z0-9.-]+/' README.md Containerfile Containerfile.* compose.yaml 2>/dev/null \
                 | sort -u | grep -vx 'ghcr.io/daemonless/')
        if [ -n "$others" ] && [ -d .porting ]; then
          printf 'NOTE: generated files reference %sinstead of ghcr.io/daemonless/. Re-run `DBUILD_REGISTRY=ghcr.io/daemonless dbuild generate` and commit the regenerated README.md.\n' "$(printf '%s' "$others" | tr '\n' ' ')" > .porting/.notice
        fi
        ;;
    esac
    ;;
esac

printf '{}\n'
exit 0
