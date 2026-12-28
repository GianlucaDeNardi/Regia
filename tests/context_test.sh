#!/usr/bin/env bash
# Runs scripts/context.sh against throwaway repositories: bash tests/context_test.sh
set -u
S=$(cd "$(dirname "$0")/.." && pwd)/scripts/context.sh
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export CLAUDE_PROJECT_DIR=$T/r; unset REGIA_CONTEXT_THRESHOLD
fail=0
ok() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: expected $2, got $3"; fail=1; fi; }
stop() { echo "{\"session_id\":\"$1\",\"stop_hook_active\":${2:-false}}" | bash "$S" stop | grep -c additionalContext; }
start() { echo '{"session_id":"x"}' | bash "$S" start | grep -c regia; }
files() { for i in $(seq "$1" "$2"); do echo "$3" > "src/file $i.txt"; done; }
commit() { git add -A && git commit -qm "$1"; }

mkdir -p "$T/r/src" && cd "$T/r" && git init -q
git config user.email t@example.com; git config user.name t; git config commit.gpgsign false
files 1 6 a
ok "silent without a context file" 0 "$(stop s0)"
mkdir .claude; echo "# Project context" > .claude/context.md
ok "new context counts as fresh" 0 "$(stop s1)"
files 7 10 a
ok "below the threshold" 0 "$(stop s1)"
files 11 11 a
ok "asks at the threshold" 1 "$(stop s1)"
ok "no loop while refreshing" 0 "$(stop s1 true)"
ok "refresh with no edit still counts" 0 "$(stop s2)"
commit one
ok "committing covered work is not a change" 0 "$(stop s2)"
files 1 5 b
ok "asks again in a later session" 1 "$(stop s2)"
ok "once per session, even if interrupted" 0 "$(stop s2)"
ok "warns at the next start" 1 "$(start)"
echo "- new line" >> .claude/context.md
ok "editing the context covers the work" 0 "$(stop s3)"
ok "quiet start after a refresh" 0 "$(start)"
commit two
git clone -q "$T/r" "$T/c"; CLAUDE_PROJECT_DIR=$T/c
ok "quiet start in a fresh clone" 0 "$(start)"
CLAUDE_PROJECT_DIR=$T/r
rm src/*1.txt src/*2.txt src/*3.txt src/*4.txt src/*5.txt
ok "deleted files count" 1 "$(stop s4)"
ok "threshold 0 turns it off" 0 "$(REGIA_CONTEXT_THRESHOLD=0 stop s5)"
ok "check passes" "ok: 2 lines" "$(bash "$S" check)"
printf -- '- `src/nope.ts`\n- api_key = abcdefgh12345\n- <Choice>\n' >> .claude/context.md
ok "check finds 3 problems" 3 "$(bash "$S" check | wc -l | tr -d ' ')"
ok "check does not print the secret" 0 "$(bash "$S" check | grep -c abcdefgh)"
bash "$S" check >/dev/null; ok "check exits 1" 1 $?
exit $fail
