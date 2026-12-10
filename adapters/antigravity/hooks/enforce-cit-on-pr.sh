#!/bin/sh
# PreToolUse(run_command):
#   - gh pr create: always blocked. The project's AI policy forbids AI-written PR
#     descriptions, so the human opens the PR.
#   - git push: blocked unless .cit-passed records the tree of HEAD, i.e. CIT and
#     the smoke test passed on exactly what is being pushed. The git pre-push
#     rail enforces the same rule for every ref; this just fails earlier.
# Antigravity PreToolUse hooks block by exiting 0 with {"decision": "deny"}.

input=$(cat)
parsed=$(printf '%s' "$input" | python3 -c "
import sys, json, re
d = json.load(sys.stdin)
cmd = (d.get('toolCall', {}).get('args', {}).get('CommandLine') or '').replace('\n', ' ')
cwd = d.get('cwd') or ''
kind = 'none'
if re.search(r'(^|[;&|(\s])gh\s+pr\s+create(\s|$)', cmd):
    kind = 'gh_pr'
elif re.search(r'(^|[;&|(\s])git(\s+-[A-Za-z]+(\s+\S+)?|\s+--\S+)*\s+push(\s|$)', cmd):
    kind = 'git_push'
print(kind)
print(cwd)
" 2>/dev/null)

kind=$(printf '%s\n' "$parsed" | sed -n 1p)
cwd=$(printf '%s\n' "$parsed" | sed -n 2p)

if [ -n "$cwd" ] && [ -d "$cwd" ]; then
  cd "$cwd" || { printf '{}\n'; exit 0; }
elif [ -d .. ]; then
  cd .. || { printf '{}\n'; exit 0; }
fi

case "$kind" in
  gh_pr)
    printf '%s\n' '{"decision": "deny", "reason": "BLOCKED: the agent does not open the PR. Per the Daemonless AI policy the human opens it and writes the description in their own words. Stop and hand over the branch and evidence (see .porting/templates/PR-BODY.md)."}'
    exit 0
    ;;
  git_push)
    repo_root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
    marker="$repo_root/.cit-passed"
    if [ ! -f "$marker" ]; then
      # Backticks inside single quotes are literal markdown in the JSON reason.
      # shellcheck disable=SC2016
      printf '%s\n' '{"decision": "deny", "reason": "BLOCKED: CIT has not passed. Run `scripts/cit-with-logs.sh` first; it writes .cit-passed when CIT and the smoke test both pass."}'
      exit 0
    fi
    tested=$(sed -n 's/^tree //p' "$marker")
    head_tree=$(git rev-parse 'HEAD^{tree}' 2>/dev/null)
    if [ -z "$tested" ] || [ "$tested" != "$head_tree" ]; then
      python3 -c "
import json, sys
tested, head_tree = sys.argv[1], sys.argv[2]
print(json.dumps({
    'decision': 'deny',
    'reason': f'BLOCKED: HEAD differs from the tree that passed CIT (tested {tested or \"unknown\"}, HEAD {head_tree}). Commit exactly the tested state, or re-run \`scripts/cit-with-logs.sh\`.'
}))
" "$tested" "$head_tree"
      exit 0
    fi
    ;;
esac

printf '{}\n'
exit 0
