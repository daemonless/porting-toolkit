---
name: port-package
description: >-
  Port a new upstream application to a FreeBSD daemonless OCI image and prepare
  evidence for the PR. Use when asked to "add <app> to daemonless", "build a
  daemonless image for <repo>", "port <app> to FreeBSD/daemonless", or to
  fix/refresh an existing daemonless image build. Drives the full loop —
  research, scaffold, build, CIT test, debug, harden, audit, build notes — then
  stops for the human to write and open the PR.
---

# Port a package to daemonless

**Read [`.porting/process.md`](../../../.porting/process.md) now and follow it
end to end.** It is the canonical procedure and it is agent-neutral; this file
only maps it onto Antigravity.

Also read [`AGENTS.md`](../../../AGENTS.md) at the repo root — it carries the
project's AI policy, which binds what you may submit.

## Antigravity specifics

| `process.md` says | Here that means |
|---|---|
| "run the build in the background" | `run_command` with `WaitMsBeforeAsync: 500` and `NotificationTimeoutSeconds` set (e.g. `1200`). Antigravity backgrounds the task and wakes you reactively when it exits — do not poll. A hook blocks high-wait foreground `scripts/build.sh` / `dbuild build` calls |
| "fresh context: `prompts/upstream-researcher.md`" | `invoke_subagent` with `TypeName: "self"`, `Role: "Upstream Researcher"` — instruct it to read `.porting/prompts/upstream-researcher.md`, write no files, and return the `PORT PLAN` block. Do **not** use the built-in `research` subagent when shell network access (`pkg rquery`, `skopeo`, `gh`) is needed, because `research` runs in a read-only no-network sandbox |
| "fresh context: `prompts/port-solver.md`" | `invoke_subagent` with `TypeName: "self"`, `Role: "Port Solver"` — instruct it to read `.porting/prompts/port-solver.md`, make no edits, and return the `ROOT CAUSE / FIX / WHY / NEW COOKBOOK ENTRY` block |
| "fresh context: `prompts/port-auditor.md`" | `invoke_subagent` with `TypeName: "self"`, `Role: "Port Auditor"`, `Model: "pro"` — instruct it to read `.porting/prompts/port-auditor.md`, fix nothing, and return the `AUDIT / VERDICT / FINDINGS / BUMP-SURVIVAL` block |
| "a fresh-context correctness review of the branch diff" | `invoke_subagent` with `TypeName: "self"`, `Role: "Code Reviewer"`, `Model: "pro"` reviewing `git diff` (or the untracked/staged files on a fresh repo) for bugs, edge cases, shell quoting, and security issues — separate from `port-auditor`'s provenance check |
| "do not create harness tasks or to-do plans" | Do not call `update_steps`. The phases in `.porting/process.md` ARE the plan |
| Sandbox / FreeBSD host access | Keep file edits, linting, and local git commands inside the sandbox. Use `BypassSandbox: true` only for individual commands that genuinely need network or host/VM access (`dbuild`, `pkg rquery`, `skopeo`, `gh`, `vm.sh` / `ssh`). Note: a local QEMU build VM (`vm.sh start`) **must** also be started with `BypassSandbox: true`, or the guest inherits the sandbox's no-network restriction (`Transient resolver failure`) |
| Workspace root for hooks | Open the Antigravity session at the **image repo root** (not a parent directory) so `.agents/hooks.json` is discovered and `JOURNAL.log` auto-captures commands |

The hooks in `.agents/hooks.json` and `.agents/hooks/` enforce a subset of the
operating rules in-session (generated-`Containerfile*` edits, foreground builds,
pushing an untested tree, `gh pr create`, non-daemonless registry warnings, plus
the `JOURNAL.log` auto-journal). They are a convenience: `scripts/*.sh` and the
git pre-push rail are the real gates and hold regardless.
