#!/bin/sh
# PreInvocation: deliver and clear any one-shot notice queued by a PostToolUse
# hook (such as warn-readme-rewrite.sh). Fast-paths to {} when no notice exists.

input=$(cat)
cwd=$(printf '%s' "$input" | python3 -c "
import sys, json
print(json.load(sys.stdin).get('cwd') or '')
" 2>/dev/null)

if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  notice="$cwd/.porting/.notice"
else
  notice="../.porting/.notice"
fi

if [ -f "$notice" ]; then
  msg=$(cat "$notice")
  rm -f "$notice"
  if [ -n "$msg" ]; then
    python3 -c "
import json, sys
print(json.dumps({
    'injectSteps': [{'systemMessage': {'systemMessage': sys.argv[1]}}],
    'terminationBehavior': ''
}))
" "$msg"
    exit 0
  fi
fi

printf '{}\n'
exit 0
