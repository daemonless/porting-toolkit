#!/bin/sh
# PreToolUse(edit_file|write_file): block edits to a GENERATED Containerfile.
# Any Containerfile or Containerfile.<variant> with a matching .j2 beside it is
# produced by `dbuild generate`; edit the .j2 instead.
# Antigravity hooks receive camelCase JSON on stdin and must exit 0 with
# protojson on stdout (non-zero exit fails open).

input=$(cat)
parsed=$(printf '%s' "$input" | python3 -c "
import sys, json
d = json.load(sys.stdin)
args = d.get('toolCall', {}).get('args', {})
print(args.get('Path') or args.get('path') or '')
print(d.get('cwd') or '')
" 2>/dev/null)

path=$(printf '%s\n' "$parsed" | sed -n 1p)
cwd=$(printf '%s\n' "$parsed" | sed -n 2p)

case "$path" in
  ''|*.j2)
    printf '{}\n'
    exit 0
    ;;
  /*) ;;
  *)
    if [ -n "$cwd" ]; then
      path="$cwd/$path"
    elif [ -d .. ]; then
      path="../$path"
    fi
    ;;
esac

case "$path" in
  Containerfile|*/Containerfile|Containerfile.*|*/Containerfile.*)
    if [ -f "$path.j2" ]; then
      python3 -c "
import json, sys
p = sys.argv[1]
print(json.dumps({
    'decision': 'deny',
    'reason': f'BLOCKED: {p} is generated. Edit {p}.j2 instead, then run \`dbuild generate\`.'
}))
" "$path"
      exit 0
    fi
    ;;
esac

printf '{}\n'
exit 0
